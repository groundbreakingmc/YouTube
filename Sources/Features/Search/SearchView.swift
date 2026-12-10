import SwiftUI

struct SearchView: View {
    @State private var query = ""

    var body: some View {
        NavigationStack {
            Group {
                if query.isEmpty {
                    ContentUnavailableView("Найдите видео или вставьте ссылку", systemImage: "magnifyingglass")
                } else {
                    // Suggestions and results come with the InnerTube client.
                    ContentUnavailableView.search(text: query)
                }
            }
            .navigationTitle("Поиск")
        }
        .searchable(text: $query, prompt: "Видео, каналы, ссылки")
    }
}
