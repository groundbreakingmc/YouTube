import AVFoundation
import AVKit
import Observation

/// The video being watched. One for the whole app: the player screen, picture in picture
/// and background audio all show the same AVPlayer.
@Observable
final class PlayerModel {
    /// The open video; nil when the player is closed.
    private(set) var video: VideoSummary?
    private(set) var stream: StreamInfo?
    private(set) var errorMessage: String?
    private(set) var isPlaying = false

    let player = AVPlayer()
    @ObservationIgnored private var pictureInPicture: AVPictureInPictureController?
    @ObservationIgnored private var loadTask: Task<Void, Never>?

    func open(_ video: VideoSummary) {
        close()
        self.video = video
        loadTask = Task {
            do {
                let stream = try await InnerTubeClient.shared.stream(videoID: video.id)
                guard !Task.isCancelled else { return }
                self.stream = stream
                let asset = AVURLAsset(url: stream.hlsURL, options: [
                    AVURLAssetHTTPUserAgentKey: InnerTubeClient.userAgent,
                ])
                player.replaceCurrentItem(with: AVPlayerItem(asset: asset))
                play()
            } catch is CancellationError {
                return
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    func close() {
        loadTask?.cancel()
        player.pause()
        player.replaceCurrentItem(with: nil)
        video = nil
        stream = nil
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

    /// Lets iOS move the video into picture in picture when the app goes to the background.
    func attachPictureInPicture(to layer: AVPlayerLayer) {
        guard AVPictureInPictureController.isPictureInPictureSupported() else { return }
        let controller = AVPictureInPictureController(playerLayer: layer)
        controller?.canStartPictureInPictureAutomaticallyFromInline =
            UserDefaults.standard.object(forKey: SettingsKey.pictureInPicture) as? Bool ?? true
        pictureInPicture = controller
    }

    private func play() {
        player.play()
        isPlaying = true
    }
}
