import SwiftUI

/// Root screen of a tab: navigation stack with a large title and the profile button.
struct TabScreen<Content: View>: View {
    let title: String
    @Binding var isProfilePresented: Bool
    @ViewBuilder let content: Content

    var body: some View {
        NavigationStack {
            content
                .navigationTitle(title)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            isProfilePresented = true
                        } label: {
                            Image(systemName: "person.crop.circle")
                        }
                        .accessibilityLabel("Профиль")
                    }
                }
        }
    }
}
