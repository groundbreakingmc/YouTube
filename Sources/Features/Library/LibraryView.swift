import SwiftUI

/// "Мои папки": Watch later, liked videos and the account's playlists.
struct LibraryView: View {
    @Binding var isProfilePresented: Bool
    @Environment(AccountStore.self) private var account
    @State private var loader = FeedLoader { continuation in
        try await InnerTubeClient.shared.playlists(continuation: continuation)
    }

    var body: some View {
        TabScreen {
            FeedList(loader: loader, emptyTitle: emptyTitle) {
                TabHeader(title: "Мои папки", isProfilePresented: $isProfilePresented)
                if account.isSignedIn {
                    VStack(spacing: 0) {
                        shortcut("Смотреть позже", systemImage: "clock", playlistID: "WL")
                        Divider().padding(.leading, 52)
                        shortcut("Понравившиеся", systemImage: "hand.thumbsup", playlistID: "LL")
                    }
                    .background(.background.secondary, in: .rect(cornerRadius: 22))
                    .padding(.horizontal, 16)
                }
            }
        }
        .onChange(of: account.isSignedIn) {
            Task { await loader.reload() }
        }
    }

    private var emptyTitle: String {
        account.isSignedIn ? "Плейлистов пока нет" : "Войдите, чтобы видеть свои плейлисты"
    }

    private func shortcut(_ title: String, systemImage: String, playlistID: String) -> some View {
        NavigationLink(value: Route.playlist(id: playlistID, title: title)) {
            HStack(spacing: 12) {
                Image(systemName: systemImage)
                    .frame(width: 28)
                    .foregroundStyle(.secondary)
                Text(title)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 52)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
