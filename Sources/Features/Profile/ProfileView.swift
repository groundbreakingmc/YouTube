import SwiftUI

/// Profile sheet. No close button: the system sheet is dismissed by swiping down.
struct ProfileView: View {
    @Environment(AccountStore.self) private var account
    @State private var isSignInPresented = false
    @State private var isSettingsPresented = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    if account.isSignedIn {
                        AccountHeader(info: account.info)
                    } else {
                        Button {
                            isSignInPresented = true
                        } label: {
                            Label("Войти через Google", systemImage: "person.crop.circle.badge.plus")
                        }
                    }
                }
                Section {
                    Button {
                        isSettingsPresented = true
                    } label: {
                        Label("Настройки", systemImage: "gearshape")
                    }
                    Label("О приложении", systemImage: "info.circle")
                }
                if account.isSignedIn {
                    Section {
                        Button("Выйти", role: .destructive) {
                            account.signOut()
                        }
                    }
                }
            }
            .navigationTitle("Профиль")
            .navigationBarTitleDisplayMode(.inline)
        }
        .task(id: account.isSignedIn) {
            await account.loadInfo()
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
}

private struct AccountHeader: View {
    let info: AccountInfo?

    var body: some View {
        HStack(spacing: 14) {
            Avatar(url: info?.avatarURL, size: 56)
            VStack(alignment: .leading, spacing: 2) {
                Text(info?.name ?? "Аккаунт Google")
                    .font(.headline)
                if let handle = info?.handle {
                    Text(handle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}
