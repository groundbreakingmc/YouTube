import SwiftUI

struct FeedItemView: View {
    let item: FeedItem
    @Environment(PlayerModel.self) private var player

    var body: some View {
        switch item {
        case .video(let video):
            Button {
                player.open(video)
            } label: {
                VideoCard(video: video)
            }
            .buttonStyle(.plain)
        case .channel(let channel):
            NavigationLink(value: Route.channel(channel)) {
                ChannelRow(channel: channel)
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 16)
        case .playlist(let playlist):
            NavigationLink(value: Route.playlist(id: playlist.id, title: playlist.title)) {
                PlaylistRow(playlist: playlist)
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 16)
        }
    }
}

/// Video in the feed: a 16:9 preview from edge to edge, then avatar, title and details.
struct VideoCard: View {
    let video: VideoSummary

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Thumbnail(url: video.thumbnailURL, cornerRadius: 0)
                .overlay(alignment: .bottomTrailing) {
                    if let duration = video.duration {
                        Text(duration)
                            .font(.caption.weight(.semibold).monospacedDigit())
                            .foregroundStyle(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(.black.opacity(0.7), in: .capsule)
                            .padding(10)
                    }
                }
            HStack(alignment: .top, spacing: 10) {
                Avatar(url: video.channelAvatarURL, size: 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text(video.title)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(2)
                    if let subtitle = joined(video.channelName, video.details) {
                        Text(subtitle)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
            }
            .padding(.horizontal, 16)
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

struct ChannelRow: View {
    let channel: ChannelSummary

    var body: some View {
        HStack(spacing: 14) {
            Avatar(url: channel.avatarURL, size: 64)
            VStack(alignment: .leading, spacing: 2) {
                Text(channel.title)
                    .font(.headline)
                if let details = channel.details {
                    Text(details)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct PlaylistRow: View {
    let playlist: PlaylistSummary

    var body: some View {
        HStack(spacing: 12) {
            Thumbnail(url: playlist.thumbnailURL, cornerRadius: 12)
                .frame(width: 160)
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: "list.bullet")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(6)
                        .background(.black.opacity(0.7), in: .circle)
                        .padding(6)
                }
            VStack(alignment: .leading, spacing: 2) {
                Text(playlist.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(2)
                if let details = playlist.details {
                    Text(details)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// 16:9 image that fills its frame; a tinted placeholder while loading.
struct Thumbnail: View {
    let url: URL?
    let cornerRadius: CGFloat

    var body: some View {
        Color.secondary.opacity(0.15)
            .aspectRatio(16 / 9, contentMode: .fit)
            .overlay {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFill()
                } placeholder: {
                    EmptyView()
                }
            }
            .clipShape(.rect(cornerRadius: cornerRadius))
    }
}

struct Avatar: View {
    let url: URL?
    let size: CGFloat

    var body: some View {
        AsyncImage(url: url) { image in
            image.resizable().scaledToFill()
        } placeholder: {
            Color.secondary.opacity(0.2)
        }
        .frame(width: size, height: size)
        .clipShape(.circle)
    }
}

private func joined(_ parts: String?...) -> String? {
    let text = parts.compactMap { $0 }.joined(separator: " · ")
    return text.isEmpty ? nil : text
}
