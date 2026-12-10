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
                        // Name and avatar come with the InnerTube client.
                        Label("Аккаунт Google подключён", systemImage: "person.crop.circle.badge.checkmark")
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
