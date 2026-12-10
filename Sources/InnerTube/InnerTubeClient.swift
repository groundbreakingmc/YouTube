import Foundation

/// Client of InnerTube, the internal API of youtube.com.
///
/// It poses as the WEB client with a Safari user agent (`web_safari` in yt-dlp): for signed-in
/// sessions YouTube returns HLS streams to it, which AVPlayer plays natively and which need no
/// PO token. The session cookies are sent by URLSession from `HTTPCookieStorage.shared`.
/// Requests run off the main actor: responses are large and parsing them would stall the UI.
nonisolated final class InnerTubeClient: Sendable {
    static let shared = InnerTubeClient()

    // Values from yt-dlp's INNERTUBE_CLIENTS; YouTube rejects clients that are too old.
    private static let clientName = "WEB"
    private static let clientNameID = "1"
    private static let clientVersion = "2.20260708.00.00"
    /// Also sent by the player for HLS: the stream URLs belong to this client session.
    static let userAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/15.5 Safari/605.1.15,gzip(gfe)"

    private static let apiURL = URL(string: "https://www.youtube.com/youtubei/v1/")!
    private static let suggestionsURL = URL(string: "https://suggestqueries-clients6.youtube.com/complete/search")!

    /// Recommendations for the signed-in user; a generic feed without sign-in.
    @concurrent
    func home(continuation: String?) async throws -> FeedPage {
        let body: [String: Any] = if let continuation {
            ["continuation": continuation]
        } else {
            ["browseId": "FEwhat_to_watch"]
        }
        return InnerTubeParser.feedPage(from: try await post("browse", body))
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

    /// Name and avatar of the signed-in account; nil without a session.
    @concurrent
    func account() async throws -> AccountInfo? {
        InnerTubeParser.account(from: try await post("account/account_menu", [:]))
    }

    @concurrent
    func stream(videoID: String) async throws -> StreamInfo {
        let body: [String: Any] = ["videoId": videoID, "contentCheckOk": true, "racyCheckOk": true]
        return try InnerTubeParser.stream(from: try await post("player", body))
    }

    // MARK: Requests

    private func post(_ endpoint: String, _ body: [String: Any]) async throws -> JSONValue {
        var payload = body
        payload["context"] = ["client": Self.clientContext]

        let url = Self.apiURL.appending(path: endpoint).appending(queryItems: [
            URLQueryItem(name: "prettyPrint", value: "false"),
        ])
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(Self.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue(Self.clientNameID, forHTTPHeaderField: "X-YouTube-Client-Name")
        request.setValue(Self.clientVersion, forHTTPHeaderField: "X-YouTube-Client-Version")
        request.setValue(InnerTubeAuth.origin, forHTTPHeaderField: "Origin")
        for (field, value) in InnerTubeAuth.headers(cookies: InnerTubeAuth.cookies()) {
            request.setValue(value, forHTTPHeaderField: field)
        }

        let (data, response) = try await URLSession.shared.data(for: request)
        try Self.check(response)
        return try JSONDecoder().decode(JSONValue.self, from: data)
    }

    private static var clientContext: [String: Any] {
        var context: [String: Any] = [
            "clientName": clientName,
            "clientVersion": clientVersion,
            "hl": language,
        ]
        if let region = Locale.current.region?.identifier {
            context["gl"] = region
        }
        return context
    }

    private static var language: String {
        Locale.current.language.languageCode?.identifier ?? "en"
    }

    private static func check(_ response: URLResponse) throws {
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else { throw InnerTubeError.badStatus(status) }
    }
}
