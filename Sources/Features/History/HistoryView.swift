import SwiftUI

/// Watch history of the account.
struct HistoryView: View {
    @Binding var isProfilePresented: Bool
    @Environment(AccountStore.self) private var account
    @State private var loader = FeedLoader { continuation in
        try await InnerTubeClient.shared.history(continuation: continuation)
    }

    var body: some View {
        TabScreen {
            FeedList(loader: loader, emptyTitle: emptyTitle) {
                TabHeader(title: "История", isProfilePresented: $isProfilePresented)
            }
        }
        .onChange(of: account.isSignedIn) {
            Task { await loader.reload() }
        }
    }

    private var emptyTitle: String {
        account.isSignedIn ? "Вы ещё ничего не смотрели" : "Войдите, чтобы видеть историю"
    }
}
