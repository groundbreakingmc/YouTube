import Foundation

/// Return YouTube Dislike: dislike counts YouTube no longer shows.
nonisolated enum ReturnDislikeClient {
    @concurrent
    static func dislikes(videoID: String) async throws -> Int {
        let url = URL(string: "https://returnyoutubedislikeapi.com/votes")!
            .appending(queryItems: [URLQueryItem(name: "videoId", value: videoID)])
        let (data, _) = try await URLSession.shared.data(from: url)
        let json = try JSONDecoder().decode(JSONValue.self, from: data)
        guard case .number(let dislikes) = json["dislikes"] else { throw InnerTubeError.badStatus(0) }
        return Int(dislikes)
    }
}
