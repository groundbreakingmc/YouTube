import AVFoundation
import AVKit
import Combine
import Observation

/// The video being watched. One for the whole app: the player screen, picture in picture
/// and background audio all show the same AVPlayer.
@Observable
final class PlayerModel {
    /// The open video; nil when the player is closed.
    private(set) var video: VideoSummary?
    private(set) var stream: StreamInfo?
    /// The page under the video; loaded alongside the stream.
    private(set) var watch: WatchInfo?
    private(set) var dislikes: Int?
    private(set) var isSubscribed = false
    private(set) var errorMessage: String?
    private(set) var isPlaying = false

    let player = AVPlayer()
    @ObservationIgnored private var pictureInPicture: AVPictureInPictureController?
    @ObservationIgnored private var loadTasks: [Task<Void, Never>] = []

    func open(_ video: VideoSummary) {
        close()
        self.video = video
        loadTasks = [
            Task { await loadStream(videoID: video.id) },
            Task { await loadWatch(videoID: video.id) },
            Task { await loadDislikes(videoID: video.id) },
        ]
    }

    /// Opens a video known only by its id, such as a song from YouTube Music.
    func open(videoID: String, title: String, channelName: String?) {
        open(VideoSummary(
            id: videoID, title: title, channelName: channelName,
            details: nil, duration: nil, thumbnailURL: nil, channelAvatarURL: nil
        ))
    }

    func close() {
        loadTasks.forEach { $0.cancel() }
        player.pause()
        player.replaceCurrentItem(with: nil)
        video = nil
        stream = nil
        watch = nil
        dislikes = nil
        errorMessage = nil
        isPlaying = false
    }

    func togglePlayback() {
        if isPlaying {
            player.pause()
            isPlaying = false
        } else {
            play()
        }
    }

    func toggleSubscription() {
        guard let channelID = watch?.channel?.id else { return }
        let subscribe = !isSubscribed
        isSubscribed = subscribe
        Task {
            do {
                try await InnerTubeClient.shared.setSubscribed(subscribe, channelID: channelID)
            } catch {
                isSubscribed = !subscribe
            }
        }
    }

    /// Lets iOS move the video into picture in picture when the app goes to the background.
    func attachPictureInPicture(to layer: AVPlayerLayer) {
        guard AVPictureInPictureController.isPictureInPictureSupported() else { return }
        let controller = AVPictureInPictureController(playerLayer: layer)
        controller?.canStartPictureInPictureAutomaticallyFromInline =
            UserDefaults.standard.object(forKey: SettingsKey.pictureInPicture) as? Bool ?? true
        pictureInPicture = controller
    }

    // MARK: Loading

    private func loadStream(videoID: String) async {
        do {
            let stream = try await InnerTubeClient.shared.stream(videoID: videoID)
            let asset = AVURLAsset(url: stream.hlsURL, options: [
                AVURLAssetHTTPUserAgentKey: InnerTubeClient.userAgent,
                AVURLAssetHTTPCookiesKey: InnerTubeAuth.cookies(),
            ])
            // Loading the playlist up front turns a refused stream into a visible error
            // instead of a silent black frame.
            guard try await asset.load(.isPlayable) else {
                throw InnerTubeError.unplayable(reason: "Поток не воспроизводится")
            }
            guard !Task.isCancelled else { return }
            self.stream = stream
            let item = AVPlayerItem(asset: asset)
            player.replaceCurrentItem(with: item)
            play()
            await watchFailures(of: item)
        } catch is CancellationError {
            return
        } catch {
            guard !Task.isCancelled else { return }
            errorMessage = Self.describe(error)
        }
    }

    /// Shows playback errors that happen after the start, such as refused segments.
    private func watchFailures(of item: AVPlayerItem) async {
        for await status in item.publisher(for: \.status).values where status == .failed {
            var message = item.error.map(Self.describe) ?? "Воспроизведение прервалось"
            if let event = item.errorLog()?.events.last {
                message += "\nHTTP \(event.errorStatusCode): \(event.errorComment ?? "")"
            }
            errorMessage = message
            return
        }
    }

    private func loadWatch(videoID: String) async {
        guard let watch = try? await InnerTubeClient.shared.watch(videoID: videoID), !Task.isCancelled else { return }
        self.watch = watch
        isSubscribed = watch.isSubscribed
    }

    private func loadDislikes(videoID: String) async {
        guard UserDefaults.standard.object(forKey: SettingsKey.returnDislike) as? Bool ?? true,
              let dislikes = try? await ReturnDislikeClient.dislikes(videoID: videoID),
              !Task.isCancelled
        else { return }
        self.dislikes = dislikes
    }

    private func play() {
        player.play()
        isPlaying = true
    }

    /// The underlying error usually tells more than the top one ("Cannot open").
    private static func describe(_ error: any Error) -> String {
        let nsError = error as NSError
        if let underlying = nsError.userInfo[NSUnderlyingErrorKey] as? NSError {
            return "\(nsError.localizedDescription)\n\(underlying.localizedDescription) (\(underlying.domain) \(underlying.code))"
        }
        return nsError.localizedDescription
    }
}
