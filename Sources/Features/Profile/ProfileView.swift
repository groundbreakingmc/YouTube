import SwiftUI

/// Profile sheet, as on the mockup: avatar with a white ring and the name in the centre,
/// white cards of rows with chevrons, "Выйти" as a separate card.
/// No close button: the system sheet is dismissed by swiping down.
struct ProfileView: View {
    @Environment(AccountStore.self) private var account
    @State private var isSignInPresented = false
    @State private var isSettingsPresented = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    AccountHeader(info: account.info, isSignedIn: account.isSignedIn)
                        .padding(.top, 32)
                        .padding(.bottom, 12)

                    if account.isSignedIn {
                        card {
                            NavigationLink(value: Route.subscriptions) {
                                ProfileRow(title: "Подписки", systemImage: "play.square.stack")
                            }
                            divider
                            if let channel = account.info?.channel {
                                NavigationLink(value: Route.channel(channel)) {
                                    ProfileRow(title: "Мой канал", systemImage: "person")
                                }
                                divider
                            }
                            Button {
                                account.signOut()
                                isSignInPresented = true
                            } label: {
                                ProfileRow(title: "Сменить аккаунт", systemImage: "arrow.left.arrow.right")
                            }
                        }
                    } else {
                        card {
                            Button {
                                isSignInPresented = true
                            } label: {
                                ProfileRow(title: "Войти через Google", systemImage: "person.crop.circle.badge.plus")
                            }
                        }
                    }

                    card {
                        Button {
                            isSettingsPresented = true
                        } label: {
                            ProfileRow(title: "Настройки", systemImage: "slider.horizontal.3")
                        }
                        divider
                        ProfileRow(title: "О приложении", systemImage: "info.circle")
                    }

                    if account.isSignedIn {
                        Button {
                            account.signOut()
                        } label: {
                            Text("Выйти")
                                .fontWeight(.semibold)
                                .foregroundStyle(.red)
                                .frame(maxWidth: .infinity, minHeight: 52)
                                .background(.background, in: .rect(cornerRadius: 22))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Route.self) { route in
                route.destination
            }
        }
        .sheet(isPresented: $isSettingsPresented) {
            SettingsView()
        }
        .sheet(isPresented: $isSignInPresented) {
            GoogleSignInView { cookies in
                account.completeSignIn(with: cookies)
                isSignInPresented = false
            }
            .ignoresSafeArea(edges: .bottom)
        }
    }

    private var divider: some View {
        Divider().padding(.leading, 48)
    }

    /// White card with rounded corners 22, as on the mockup.
    private func card<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        VStack(spacing: 0, content: content)
            .background(.background, in: .rect(cornerRadius: 22))
    }
}

/// Row of the profile: grey icon, title and a chevron.
private struct ProfileRow: View {
    let title: String
    let systemImage: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: systemImage)
                .font(.system(size: 18))
                .foregroundStyle(.secondary)
                .frame(width: 24)
            Text(title)
                .foregroundStyle(.primary)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 52)
        .contentShape(.rect)
    }
}

private struct AccountHeader: View {
    let info: AccountInfo?
    let isSignedIn: Bool

    var body: some View {
        VStack(spacing: 4) {
            Group {
                if let avatarURL = info?.avatarURL {
                    Avatar(url: avatarURL, size: 88)
                } else {
                    Image(systemName: "person.fill")
                        .font(.system(size: 40))
                        .foregroundStyle(.secondary)
                        .frame(width: 88, height: 88)
                        .background(Color(.systemGray5), in: .circle)
                }
            }
            .overlay(Circle().stroke(.white, lineWidth: 3))
            .shadow(color: .black.opacity(0.12), radius: 4, y: 2)
            .padding(.bottom, 8)

            Text(info?.name ?? (isSignedIn ? "Аккаунт Google" : "Вы не вошли"))
                .font(.title2.bold())
            if let handle = info?.handle {
                Text(handle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
