import SwiftUI

/// Root screen of a tab: the title and the profile avatar on one line, as on the mockup.
///
/// The header is a safe area bar instead of the navigation bar: the large title of the navigation
/// bar puts toolbar buttons on a separate row above it.
struct TabScreen<Content: View>: View {
    let title: String
    @Binding var isProfilePresented: Bool
    @ViewBuilder let content: Content

    var body: some View {
        NavigationStack {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .safeAreaBar(edge: .top) {
                    HStack {
                        Text(title)
                            .font(.largeTitle.bold())
                        Spacer()
                        Button {
                            isProfilePresented = true
                        } label: {
                            ProfileAvatar()
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Профиль")
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 6)
                }
                .toolbar(.hidden, for: .navigationBar)
        }
    }
}

/// Avatar of the signed-in account, or a person icon without sign-in.
private struct ProfileAvatar: View {
    @Environment(AccountStore.self) private var account

    var body: some View {
        Group {
            if let avatarURL = account.info?.avatarURL {
                Avatar(url: avatarURL, size: 40)
            } else {
                Image(systemName: "person.crop.circle")
                    .font(.system(size: 30))
                    .frame(width: 40, height: 40)
            }
        }
        .frame(width: 44, height: 44)
        .contentShape(.circle)
    }
}
