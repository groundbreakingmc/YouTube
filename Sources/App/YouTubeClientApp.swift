import SwiftUI

@main
struct YouTubeClientApp: App {
    @State private var account = AccountStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(account)
                .tint(.brand)
        }
    }
}
