import SwiftUI

/// Profile sheet. No close button: the system sheet is dismissed by swiping down.
struct ProfileView: View {
    @State private var isSettingsPresented = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    // Google sign-in comes with the data stage.
                    Label("Войти через Google", systemImage: "person.crop.circle.badge.plus")
                        .foregroundStyle(.secondary)
                }
                Section {
                    Button {
                        isSettingsPresented = true
                    } label: {
                        Label("Настройки", systemImage: "gearshape")
                    }
                    Label("О приложении", systemImage: "info.circle")
                }
            }
            .navigationTitle("Профиль")
            .navigationBarTitleDisplayMode(.inline)
        }
        .sheet(isPresented: $isSettingsPresented) {
            SettingsView()
        }
    }
}
