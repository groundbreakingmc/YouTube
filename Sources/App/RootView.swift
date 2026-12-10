import SwiftUI

/// Tabs in the order of the bottom bar.
enum AppTab: Hashable {
    case home, music, history, library, search
}

struct RootView: View {
    @State private var selectedTab: AppTab = .home
    @State private var isProfilePresented = false
    @AppStorage(SettingsKey.onboardingCompleted) private var isOnboardingCompleted = false

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab(value: AppTab.home) {
                HomeView(isProfilePresented: $isProfilePresented)
            } label: {
                tabIcon("YouTube", systemImage: "play.rectangle")
            }
            Tab(value: AppTab.music) {
                MusicView(isProfilePresented: $isProfilePresented)
            } label: {
                tabIcon("Music", systemImage: "music.note")
            }
            Tab(value: AppTab.history) {
                HistoryView(isProfilePresented: $isProfilePresented)
            } label: {
                tabIcon("История", systemImage: "clock.arrow.circlepath")
            }
            Tab(value: AppTab.library) {
                LibraryView(isProfilePresented: $isProfilePresented)
            } label: {
                tabIcon("Мои папки", systemImage: "folder")
            }
            // The search role joins the search field to the tab bar, as in App Store and Books.
            Tab(value: AppTab.search, role: .search) {
                SearchView()
            }
        }
        .sheet(isPresented: $isProfilePresented) {
            ProfileView()
        }
        .sheet(isPresented: onboardingPresented) {
            OnboardingView { isOnboardingCompleted = true }
                .interactiveDismissDisabled()
        }
    }

    private var onboardingPresented: Binding<Bool> {
        Binding(
            get: { !isOnboardingCompleted },
            set: { isPresented in if !isPresented { isOnboardingCompleted = true } }
        )
    }

    /// The bar shows icons only; the title stays for VoiceOver.
    private func tabIcon(_ title: String, systemImage: String) -> some View {
        Image(systemName: systemImage)
            .accessibilityLabel(title)
    }
}
