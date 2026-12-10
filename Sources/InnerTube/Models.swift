import Foundation

nonisolated struct VideoSummary: Hashable, Sendable, Identifiable {
    let id: String
    let title: String
    let channelName: String?
    /// "1,2 млн просмотров · 3 дня назад", as YouTube formats it.
    let details: String?
    /// Nil for live streams.
    let duration: String?
    let thumbnailURL: URL?
    let channelAvatarURL: URL?
}

nonisolated struct ChannelSummary: Hashable, Sendable, Identifiable {
    let id: String
    let title: String
    let details: String?
    let avatarURL: URL?
}

nonisolated struct PlaylistSummary: Hashable, Sendable, Identifiable {
    let id: String
    let title: String
    let details: String?
    let thumbnailURL: URL?
}

nonisolated enum FeedItem: Hashable, Sendable, Identifiable {
    case video(VideoSummary)
    case channel(ChannelSummary)
    case playlist(PlaylistSummary)

    var id: String {
        switch self {
        case .video(let video): "video:\(video.id)"
        case .channel(let channel): "channel:\(channel.id)"
        case .playlist(let playlist): "playlist:\(playlist.id)"
        }
    }
}

/// One page of a feed or search; `continuation` loads the next one.
nonisolated struct FeedPage: Sendable {
    let items: [FeedItem]
    let continuation: String?
}

nonisolated struct AccountInfo: Hashable, Sendable {
    let name: String
    let handle: String?
    let avatarURL: URL?
}

nonisolated struct StreamInfo: Sendable {
    let title: String
    let channelName: String
    /// HLS master playlist: AVPlayer picks the quality itself.
    let hlsURL: URL
}

nonisolated enum SearchFilter: String, CaseIterable, Identifiable, Sendable {
    case all, videos, channels, playlists

    var id: Self { self }

    var title: String {
        switch self {
        case .all: "Всё"
        case .videos: "Видео"
        case .channels: "Каналы"
        case .playlists: "Плейлисты"
        }
    }

    /// `params` of the search request: a protobuf with the result type, as youtube.com sends it.
    var params: String? {
        switch self {
        case .all: nil
        case .videos: "EgIQAQ=="
        case .channels: "EgIQAg=="
        case .playlists: "EgIQAw=="
        }
    }
}

nonisolated enum InnerTubeError: LocalizedError {
    case badStatus(Int)
    case unplayable(reason: String?)

    var errorDescription: String? {
        switch self {
        case .badStatus(let code): "YouTube ответил ошибкой \(code)"
        case .unplayable(let reason): reason ?? "Видео недоступно"
        }
    }
}
