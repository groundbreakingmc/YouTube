import Foundation
import Synchronization

/// Client of InnerTube, the internal API of youtube.com and music.youtube.com.
///
/// It poses as the WEB client with a Safari user agent (`web_safari` in yt-dlp): for signed-in
/// sessions YouTube returns HLS streams to it, which AVPlayer plays natively and which need no
/// PO token. Music pages come from the WEB_REMIX client of music.youtube.com.
/// The session cookies are sent by URLSession from `HTTPCookieStorage.shared`.
/// Requests run off the main actor: responses are large and parsing them would stall the UI.
nonisolated final class InnerTubeClient: Sendable {
    static let shared = InnerTubeClient()

    /// Also sent by the player for HLS: the stream URLs belong to this client session.
    static let userAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/15.5 Safari/605.1.15,gzip(gfe)"

    /// Values from yt-dlp's INNERTUBE_CLIENTS; YouTube rejects clients that are too old.
    private struct Client: Sendable {
        let name: String
        let nameID: String
        let version: String
        let origin: String
    }

    private static let web = Client(
        name: "WEB", nameID: "1", version: "2.20260708.00.00", origin: "https://www.youtube.com"
    )
    private static let music = Client(
        name: "WEB_REMIX", nameID: "67", version: "1.20260707.12.00", origin: "https://music.youtube.com"
    )

    private static let suggestionsURL = URL(string: "https://suggestqueries-clients6.youtube.com/complete/search")!

    /// Signature timestamp of the current web player, read once from its script.
    private let signatureTimestamp = Mutex<Int?>(nil)

    // MARK: Feeds

    /// Recommendations for the signed-in user; a generic feed without sign-in.
    @concurrent
    func home(continuation: String?) async throws -> FeedPage {
        try await browse("FEwhat_to_watch", continuation: continuation)
    }

    /// Watch history; requires sign-in.
    @concurrent
    func history(continuation: String?) async throws -> FeedPage {
        try await browse("FEhistory", continuation: continuation)
    }

    /// The user's playlists; requires sign-in.
    @concurrent
    func playlists(continuation: String?) async throws -> FeedPage {
        try await browse("FEplaylist_aggregation", continuation: continuation)
    }

    /// Channels the user is subscribed to; requires sign-in.
    @concurrent
    func subscriptions(continuation: String?) async throws -> FeedPage {
        try await browse("FEchannels", continuation: continuation)
    }

    /// Videos of a playlist. "WL" is Watch later, "LL" is Liked videos.
    @concurrent
    func playlist(id: String, continuation: String?) async throws -> FeedPage {
        try await browse("VL" + id, continuation: continuation)
    }

    /// Videos tab of a channel.
    @concurrent
    func channelVideos(id: String, continuation: String?) async throws -> FeedPage {
        // `params` selects the Videos tab, as youtube.com sends it.
        try await browse(id, params: "EgZ2aWRlb3PyBgQKAjoA", continuation: continuation)
    }

    @concurrent
    func search(_ query: String, filter: SearchFilter, continuation: String?) async throws -> FeedPage {
        var body: [String: Any] = ["query": query]
        if let continuation {
            body = ["continuation": continuation]
        } else if let params = filter.params {
            body["params"] = params
        }
        return InnerTubeParser.feedPage(from: try await post("search", body))
    }

    /// Search suggestions as youtube.com shows them while typing.
    @concurrent
    func suggestions(for query: String) async throws -> [String] {
        let url = Self.suggestionsURL.appending(queryItems: [
            URLQueryItem(name: "client", value: "firefox"),
            URLQueryItem(name: "ds", value: "yt"),
            URLQueryItem(name: "hl", value: Self.language),
            URLQueryItem(name: "q", value: query),
        ])
        let (data, response) = try await URLSession.shared.data(from: url)
        try Self.check(response)
        // Response: ["query", ["suggestion 1", "suggestion 2", ...]]
        return try JSONDecoder().decode(JSONValue.self, from: data)[1].array.compactMap(\.string)
    }

    @concurrent
    func musicHome() async throws -> [MusicShelf] {
        InnerTubeParser.musicShelves(from: try await post("browse", ["browseId": "FEmusic_home"], client: Self.music))
    }

    // MARK: Account

    /// Name and avatar of the signed-in account; nil without a session.
    @concurrent
    func account() async throws -> AccountInfo? {
        InnerTubeParser.account(from: try await post("account/account_menu", [:]))
    }

    @concurrent
    func setSubscribed(_ isSubscribed: Bool, channelID: String) async throws {
        let endpoint = isSubscribed ? "subscription/subscribe" : "subscription/unsubscribe"
        _ = try await post(endpoint, ["channelIds": [channelID]])
    }

    // MARK: Video

    /// The page under the video: details, channel, likes, related videos.
    @concurrent
    func watch(videoID: String) async throws -> WatchInfo {
        InnerTubeParser.watch(from: try await post("next", ["videoId": videoID]))
    }

    @concurrent
    func comments(continuation: String) async throws -> CommentPage {
        InnerTubeParser.comments(from: try await post("next", ["continuation": continuation]))
    }

    @concurrent
    func stream(videoID: String) async throws -> StreamInfo {
        var body: [String: Any] = ["videoId": videoID, "contentCheckOk": true, "racyCheckOk": true]
        // youtube.com always tells the player version; without it stream URLs may be refused.
        if let timestamp = try? await currentSignatureTimestamp() {
            body["playbackContext"] = [
                "contentPlaybackContext": [
                    "html5Preference": "HTML5_PREF_WANTS",
                    "signatureTimestamp": timestamp,
                ],
            ]
        }
        return try InnerTubeParser.stream(from: try await post("player", body))
    }

    // MARK: Requests

    private func browse(_ browseID: String, params: String? = nil, continuation: String?) async throws -> FeedPage {
        var body: [String: Any] = ["browseId": browseID]
        if let continuation {
            body = ["continuation": continuation]
        } else if let params {
            body["params"] = params
        }
        return InnerTubeParser.feedPage(from: try await post("browse", body))
    }

    private func post(_ endpoint: String, _ body: [String: Any], client: Client = InnerTubeClient.web) async throws -> JSONValue {
        var payload = body
        var context: [String: Any] = [
            "clientName": client.name,
            "clientVersion": client.version,
            "hl": Self.language,
        ]
        if let region = Locale.current.region?.identifier {
            context["gl"] = region
        }
        payload["context"] = ["client": context]

        let url = URL(string: "\(client.origin)/youtubei/v1/\(endpoint)")!
            .appending(queryItems: [URLQueryItem(name: "prettyPrint", value: "false")])
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue(client.nameID, forHTTPHeaderField: "X-YouTube-Client-Name")
        request.setValue(client.version, forHTTPHeaderField: "X-YouTube-Client-Version")
        request.setValue(client.origin, forHTTPHeaderField: "Origin")
        let headers = InnerTubeAuth.headers(cookies: InnerTubeAuth.cookies(), origin: client.origin)
        for (field, value) in headers {
            request.setValue(value, forHTTPHeaderField: field)
        }

        let (data, response) = try await URLSession.shared.data(for: request)
        try Self.check(response)
        return try JSONDecoder().decode(JSONValue.self, from: data)
    }

    /// Reads `signatureTimestamp` from the web player script, as yt-dlp does.
    private func currentSignatureTimestamp() async throws -> Int? {
        if let cached = signatureTimestamp.withLock({ $0 }) { return cached }

        let (apiData, _) = try await URLSession.shared.data(from: URL(string: "https://www.youtube.com/iframe_api")!)
        let api = String(decoding: apiData, as: UTF8.self)
        // The script URL is written with escaped slashes: "\/s\/player\/<id>\/".
        guard let playerID = try Regex(#"s\\?/player\\?/([a-fA-F0-9]{8,})\\?/"#).firstMatch(in: api)?[1].substring
        else { return nil }

        let scriptURL = URL(string: "https://www.youtube.com/s/player/\(playerID)/player_ias.vflset/en_US/base.js")!
        let (scriptData, _) = try await URLSession.shared.data(from: scriptURL)
        let script = String(decoding: scriptData, as: UTF8.self)
        guard let value = try Regex(#"(?:signatureTimestamp|sts)\s*:\s*([0-9]{5,8})"#).firstMatch(in: script)?[1].substring,
              let timestamp = Int(value)
        else { return nil }

        signatureTimestamp.withLock { $0 = timestamp }
        return timestamp
    }

    private static var language: String {
        Locale.current.language.languageCode?.identifier ?? "en"
    }

    private static func check(_ response: URLResponse) throws {
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else { throw InnerTubeError.badStatus(status) }
    }
}
