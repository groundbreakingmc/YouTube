import SwiftUI

/// The page under the video: title, channel, likes, description, comments and related videos.
struct WatchDetails: View {
    @Environment(PlayerModel.self) private var model
    @State private var isDescriptionExpanded = false
    @State private var isCommentsPresented = false

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                Text(model.watch?.title ?? model.video?.title ?? "")
                    .font(.title3.bold())
                if let details = model.watch?.details {
                    Text(details)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 16)

            if let channel = model.watch?.channel {
                channelRow(channel)
                    .padding(.horizontal, 16)
            }

            actions
                .padding(.horizontal, 16)

            if let description = model.watch?.description, !description.isEmpty {
                Text(description)
                    .font(.subheadline)
                    .lineLimit(isDescriptionExpanded ? nil : 3)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(.white.opacity(0.08), in: .rect(cornerRadius: 16))
                    .onTapGesture { withAnimation { isDescriptionExpanded.toggle() } }
                    .padding(.horizontal, 16)
            }

            if let continuation = model.watch?.commentsContinuation {
                Button {
                    isCommentsPresented = true
                } label: {
                    HStack {
                        Text("Комментарии").font(.headline)
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(.secondary)
                    }
                    .padding(12)
                    .background(.white.opacity(0.08), in: .rect(cornerRadius: 16))
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 16)
                .sheet(isPresented: $isCommentsPresented) {
                    CommentsView(firstContinuation: continuation)
                        .presentationDetents([.medium, .large])
                }
            }

            if let related = model.watch?.related, !related.isEmpty {
                Text("Далее")
                    .font(.headline)
                    .padding(.horizontal, 16)
                LazyVStack(spacing: 24) {
                    ForEach(related) { video in
                        Button {
                            model.open(video)
                        } label: {
                            VideoCard(video: video)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func channelRow(_ channel: ChannelSummary) -> some View {
        HStack(spacing: 10) {
            Avatar(url: channel.avatarURL, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(channel.title).font(.subheadline.weight(.semibold))
                if let details = channel.details {
                    Text(details).font(.footnote).foregroundStyle(.secondary)
                }
            }
            Spacer()
            Button(model.isSubscribed ? "Вы подписаны" : "Подписаться") {
                model.toggleSubscription()
            }
            .buttonStyle(.glass)
        }
    }

    private var actions: some View {
        HStack(spacing: 10) {
            HStack(spacing: 14) {
                Label(model.watch?.likes ?? "Нравится", systemImage: "hand.thumbsup")
                if let dislikes = model.dislikes {
                    Divider().frame(height: 18)
                    Label(dislikes.formatted(.number.notation(.compactName)), systemImage: "hand.thumbsdown")
                }
            }
            .font(.subheadline.weight(.medium))
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .glassEffect()

            if let video = model.video, let url = URL(string: "https://youtu.be/\(video.id)") {
                ShareLink(item: url) {
                    Label("Поделиться", systemImage: "square.and.arrow.up")
                        .font(.subheadline.weight(.medium))
                }
                .buttonStyle(.glass)
            }
        }
    }
}
