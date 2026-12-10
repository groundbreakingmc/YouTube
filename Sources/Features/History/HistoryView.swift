import SwiftUI

struct HistoryView: View {
    @Binding var isProfilePresented: Bool

    var body: some View {
        TabScreen(title: "История", isProfilePresented: $isProfilePresented) {
            ContentUnavailableView("Здесь будут просмотренные видео", systemImage: "clock.arrow.circlepath")
        }
    }
}
