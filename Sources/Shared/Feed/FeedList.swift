import SwiftUI

/// Scrolling feed with loading, error and empty states, pull to refresh and endless loading.
struct FeedList: View {
    let loader: FeedLoader
    let emptyTitle: String

    var body: some View {
        Group {
            if !loader.items.isEmpty {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 24) {
                        ForEach(loader.items) { item in
                            FeedItemView(item: item)
                                .task { await loader.loadMoreIfNeeded(after: item) }
                        }
                    }
                }
            } else if !loader.hasLoaded {
                ProgressView()
            } else if let errorMessage = loader.errorMessage {
                ContentUnavailableView {
                    Label("Не удалось загрузить", systemImage: "wifi.exclamationmark")
                } description: {
                    Text(errorMessage)
                } actions: {
                    Button("Повторить") {
                        Task { await loader.reload() }
                    }
                }
            } else {
                ContentUnavailableView(emptyTitle, systemImage: "play.rectangle")
            }
        }
        // Fill the space while loading, so views above the list stay in place.
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task {
            if !loader.hasLoaded { await loader.reload() }
        }
        .refreshable {
            await loader.reload()
        }
    }
}
