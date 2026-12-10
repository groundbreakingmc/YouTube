import AVFoundation
import SwiftUI

@main
struct YouTubeClientApp: App {
    @State private var account = AccountStore()
    @State private var player = PlayerModel()

    init() {
        // Playback category: sound with the silent switch on, background audio and picture in picture.
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(account)
                .environment(player)
                // White in dark mode, black in light: a white accent would vanish on a light background.
                .tint(.primary)
        }
    }
}
