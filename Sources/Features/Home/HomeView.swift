import SwiftUI

struct HomeView: View {
    @Binding var isProfilePresented: Bool

    var body: some View {
        TabScreen(title: "YouTube", isProfilePresented: $isProfilePresented) {
            // Filled by the InnerTube client in the data stage.
            ContentUnavailableView("Лента пока пуста", systemImage: "play.rectangle")
        }
    }
}
