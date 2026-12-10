import SwiftUI

struct HomeView: View {
    @Binding var isProfilePresented: Bool
    @Environment(AccountStore.self) private var account
    @State private var loader = FeedLoader { continuation in
        try await InnerTubeClient.shared.home(continuation: continuation)
    }

    var body: some View {
        TabScreen {
            // Without sign-in and watch history YouTube may return an empty feed.
            FeedList(loader: loader, emptyTitle: "Войдите в аккаунт или найдите что-нибудь в поиске") {
                TabHeader(title: "YouTube", isProfilePresented: $isProfilePresented)
            }
        }
        // Recommendations depend on the account.
        .onChange(of: account.isSignedIn) {
            Task { await loader.reload() }
        }
    }
}
