import SwiftUI

/// Videos of one playlist.
struct PlaylistView: View {
    let title: String
    @State private var loader: FeedLoader

    init(id: String, title: String) {
        self.title = title
        _loader = State(initialValue: FeedLoader { continuation in
            try await InnerTubeClient.shared.playlist(id: id, continuation: continuation)
        })
    }

    var body: some View {
        FeedList(loader: loader, emptyTitle: "В плейлисте нет видео")
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.visible, for: .navigationBar)
    }
}

/// Videos of a channel.
struct ChannelView: View {
    let channel: ChannelSummary
    @State private var loader: FeedLoader

    init(channel: ChannelSummary) {
        self.channel = channel
        _loader = State(initialValue: FeedLoader { continuation in
            try await InnerTubeClient.shared.channelVideos(id: channel.id, continuation: continuation)
        })
    }

    var body: some View {
        FeedList(loader: loader, emptyTitle: "На канале нет видео") {
            ChannelRow(channel: channel)
                .padding(.horizontal, 16)
        }
        .navigationTitle(channel.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.visible, for: .navigationBar)
    }
}

/// Channels the account is subscribed to.
struct SubscriptionsView: View {
    @State private var loader = FeedLoader { continuation in
        try await InnerTubeClient.shared.subscriptions(continuation: continuation)
    }

    var body: some View {
        FeedList(loader: loader, emptyTitle: "Подписок нет")
            .navigationTitle("Подписки")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.visible, for: .navigationBar)
    }
}
