import SwiftUI

/// Profile sheet, as on the mockup: avatar and name in the centre, groups of rows, "Выйти" at the bottom.
/// No close button: the system sheet is dismissed by swiping down.
struct ProfileView: View {
    @Environment(AccountStore.self) private var account
    @State private var isSignInPresented = false
    @State private var isSettingsPresented = false

    var body: some View {
        List {
            Section {
                AccountHeader(info: account.info, isSignedIn: account.isSignedIn)
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
            }
            if !account.isSignedIn {
                Section {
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
                    Label("Настройки", systemImage: "slider.horizontal.3")
                }
                Label("О приложении", systemImage: "info.circle")
            }
            if account.isSignedIn {
                Section {
                    Button(role: .destructive) {
                        account.signOut()
                    } label: {
                        Text("Выйти")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                    }
                    .foregroundStyle(.red)
                }
            }
        }
        .listSectionSpacing(20)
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
    let isSignedIn: Bool

    var body: some View {
        VStack(spacing: 4) {
            Group {
                if let avatarURL = info?.avatarURL {
                    Avatar(url: avatarURL, size: 88)
                } else {
                    Image(systemName: "person.crop.circle.fill")
                        .font(.system(size: 88))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.bottom, 8)
            Text(info?.name ?? (isSignedIn ? "Аккаунт Google" : "Вы не вошли"))
                .font(.title2.bold())
            if let handle = info?.handle {
                Text(handle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.top, 24)
        .accessibilityElement(children: .combine)
    }
}
