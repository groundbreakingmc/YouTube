import SwiftUI

/// Scrolling feed with a header, loading, error and empty states, pull to refresh
/// and endless loading.
struct FeedList<Header: View>: View {
    let loader: FeedLoader
    let emptyTitle: String
    let header: Header

    init(loader: FeedLoader, emptyTitle: String, @ViewBuilder header: () -> Header) {
        self.loader = loader
        self.emptyTitle = emptyTitle
        self.header = header()
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 24) {
                header
                if loader.items.isEmpty {
                    state
                        .frame(maxWidth: .infinity, minHeight: 360)
                } else {
                    ForEach(loader.items) { item in
                        FeedItemView(item: item)
                            .task { await loader.loadMoreIfNeeded(after: item) }
                    }
                }
            }
        }
        .scrollsToTopOnReselect { await loader.reload() }
        .task {
            if !loader.hasLoaded { await loader.reload() }
        }
        .refreshable {
            await loader.reload()
        }
    }

    @ViewBuilder
    private var state: some View {
        if !loader.hasLoaded {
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
}

extension FeedList where Header == EmptyView {
    init(loader: FeedLoader, emptyTitle: String) {
        self.init(loader: loader, emptyTitle: emptyTitle) { EmptyView() }
    }
}
