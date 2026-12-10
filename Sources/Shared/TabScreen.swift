import SwiftUI

/// Root screen of a tab: a navigation stack for pages opened from it (playlists, channels).
/// The tab's own header lives inside its scroll content, see `TabHeader`.
struct TabScreen<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        NavigationStack {
            content
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: Route.self) { route in
                    route.destination
                }
        }
    }
}

/// Pages reachable from feeds.
enum Route: Hashable {
    case playlist(id: String, title: String)
    case channel(ChannelSummary)
    case subscriptions

    @ViewBuilder
    var destination: some View {
        switch self {
        case .playlist(let id, let title): PlaylistView(id: id, title: title)
        case .channel(let channel): ChannelView(channel: channel)
        case .subscriptions: SubscriptionsView()
        }
    }
}

/// Title of a tab and the profile avatar on one line. Scrolls away with the page, as on the mockup.
struct TabHeader: View {
    let title: String
    @Binding var isProfilePresented: Bool

    var body: some View {
        HStack {
            Text(title)
                .font(.largeTitle.bold())
            Spacer()
            Button {
                isProfilePresented = true
            } label: {
                ProfileAvatar()
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .accessibilityLabel("Профиль")
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }
}

/// Avatar of the signed-in account, or a person icon without sign-in.
private struct ProfileAvatar: View {
    @Environment(AccountStore.self) private var account

    var body: some View {
        if let avatarURL = account.info?.avatarURL {
            Avatar(url: avatarURL, size: 34)
        } else {
            Image(systemName: "person.fill")
                .font(.system(size: 17))
                .frame(width: 34, height: 34)
        }
    }
}
