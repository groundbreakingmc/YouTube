import SwiftUI

struct MusicView: View {
    @Binding var isProfilePresented: Bool

    var body: some View {
        TabScreen(title: "Music", isProfilePresented: $isProfilePresented) {
            ContentUnavailableView("Музыка появится позже", systemImage: "music.note")
        }
    }
}
