import SwiftUI

@main
struct YouTubeClientApp: App {
    @State private var account = AccountStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(account)
                // White in dark mode, black in light: a white accent would vanish on a light background.
                .tint(.primary)
        }
    }
}
