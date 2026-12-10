import SwiftUI

struct LibraryView: View {
    @Binding var isProfilePresented: Bool

    var body: some View {
        TabScreen(title: "Мои папки", isProfilePresented: $isProfilePresented) {
            ContentUnavailableView("Папок пока нет", systemImage: "folder")
        }
    }
}
