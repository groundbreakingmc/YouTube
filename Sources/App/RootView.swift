import SwiftUI

/// Tabs in the order of the bottom bar.
enum AppTab: Hashable {
    case home, music, history, library, search
}

struct RootView: View {
    @Environment(AccountStore.self) private var account
    @Environment(PlayerModel.self) private var player
    @State private var selectedTab: AppTab = .home
    @State private var reselection = TabReselection()
    @State private var isProfilePresented = false
    @AppStorage(SettingsKey.onboardingCompleted) private var isOnboardingCompleted = false

    var body: some View {
        TabView(selection: tabSelection) {
            Tab(value: AppTab.home) {
                HomeView(isProfilePresented: $isProfilePresented)
                    .environment(\.appTab, .home)
            } label: {
                Image("TabHome")
                    .accessibilityLabel("YouTube")
            }
            Tab(value: AppTab.music) {
                MusicView(isProfilePresented: $isProfilePresented)
                    .environment(\.appTab, .music)
            } label: {
                tabIcon("Music", systemImage: "music.note")
            }
            Tab(value: AppTab.history) {
                HistoryView(isProfilePresented: $isProfilePresented)
                    .environment(\.appTab, .history)
            } label: {
                tabIcon("История", systemImage: "clock.arrow.circlepath")
            }
            Tab(value: AppTab.library) {
                LibraryView(isProfilePresented: $isProfilePresented)
                    .environment(\.appTab, .library)
            } label: {
                tabIcon("Мои папки", systemImage: "folder")
            }
            // A regular tab, not `role: .search`: iOS 26 draws the search role as a separate circle
            // next to the bar, and the search should stay inside the same capsule.
            Tab(value: AppTab.search) {
                SearchView()
                    .environment(\.appTab, .search)
            } label: {
                tabIcon("Поиск", systemImage: "magnifyingglass")
            }
        }
        .task(id: account.isSignedIn) {
            await account.loadInfo()
        }
        .sheet(isPresented: $isProfilePresented) {
            ProfileView()
        }
        .sheet(isPresented: onboardingPresented) {
            OnboardingView { isOnboardingCompleted = true }
                .interactiveDismissDisabled()
        }
        .fullScreenCover(isPresented: playerPresented) {
            PlayerView()
        }
        // Outermost, so that sheets get it too.
        .environment(reselection)
    }

    /// Reports taps on the already selected tab: scroll to top or refresh.
    private var tabSelection: Binding<AppTab> {
        Binding(
            get: { selectedTab },
            set: { tab in
                if tab == selectedTab { reselection.reselect(tab) }
                selectedTab = tab
            }
        )
    }

    private var onboardingPresented: Binding<Bool> {
        Binding(
            get: { !isOnboardingCompleted },
            set: { isPresented in if !isPresented { isOnboardingCompleted = true } }
        )
    }

    private var playerPresented: Binding<Bool> {
        Binding(
            get: { player.video != nil },
            set: { isPresented in if !isPresented { player.close() } }
        )
    }

    /// The bar shows icons only; the title stays for VoiceOver.
    private func tabIcon(_ title: String, systemImage: String) -> some View {
        Image(systemName: systemImage)
            .accessibilityLabel(title)
    }
}
