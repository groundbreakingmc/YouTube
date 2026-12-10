import SwiftUI

/// YouTube Music home: shelves of songs, albums and playlists. Songs play in the shared player.
struct MusicView: View {
    @Binding var isProfilePresented: Bool
    @Environment(AccountStore.self) private var account
    @Environment(PlayerModel.self) private var player
    @State private var shelves: [MusicShelf] = []
    @State private var hasLoaded = false
    @State private var errorMessage: String?

    var body: some View {
        TabScreen {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 28) {
                    TabHeader(title: "Music", isProfilePresented: $isProfilePresented)
                    if shelves.isEmpty {
                        state.frame(maxWidth: .infinity, minHeight: 360)
                    }
                    ForEach(shelves) { shelf in
                        shelfView(shelf)
                    }
                }
            }
            .scrollsToTopOnReselect { await load() }
            .refreshable { await load() }
            .task {
                if !hasLoaded { await load() }
            }
        }
        .onChange(of: account.isSignedIn) {
            Task { await load() }
        }
    }

    @ViewBuilder
    private var state: some View {
        if !hasLoaded {
            ProgressView()
        } else if let errorMessage {
            ContentUnavailableView {
                Label("Не удалось загрузить", systemImage: "wifi.exclamationmark")
            } description: {
                Text(errorMessage)
            } actions: {
                Button("Повторить") { Task { await load() } }
            }
        } else {
            ContentUnavailableView("Музыки пока нет", systemImage: "music.note")
        }
    }

    private func shelfView(_ shelf: MusicShelf) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(shelf.title)
                .font(.title3.bold())
                .padding(.horizontal, 16)
            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: 14) {
                    ForEach(shelf.items) { item in
                        itemView(item)
                    }
                }
                .padding(.horizontal, 16)
            }
            .scrollIndicators(.hidden)
        }
    }

    @ViewBuilder
    private func itemView(_ item: MusicItem) -> some View {
        let card = VStack(alignment: .leading, spacing: 6) {
            AsyncImage(url: item.thumbnailURL) { image in
                image.resizable().scaledToFill()
            } placeholder: {
                Color.secondary.opacity(0.15)
            }
            .frame(width: 150, height: 150)
            .clipShape(.rect(cornerRadius: 14))
            Text(item.title)
                .font(.subheadline.weight(.semibold))
                .lineLimit(2)
            if let subtitle = item.subtitle {
                Text(subtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .frame(width: 150, alignment: .leading)
        .contentShape(.rect)

        switch item.action {
        case .play(let videoID):
            Button {
                player.open(videoID: videoID, title: item.title, channelName: item.subtitle)
            } label: {
                card
            }
            .buttonStyle(.plain)
        case .playlist(let id):
            NavigationLink(value: Route.playlist(id: id, title: item.title)) {
                card
            }
            .buttonStyle(.plain)
        case nil:
            card
        }
    }

    private func load() async {
        do {
            shelves = try await InnerTubeClient.shared.musicHome()
            errorMessage = nil
        } catch is CancellationError {
            return
        } catch {
            errorMessage = error.localizedDescription
        }
        hasLoaded = true
    }
}
