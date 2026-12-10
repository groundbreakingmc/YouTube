import Foundation
import Observation

/// Pages of one feed: the first page, then the next ones as the user scrolls.
@Observable
final class FeedLoader {
    private(set) var items: [FeedItem] = []
    private(set) var hasLoaded = false
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    private var continuation: String?
    private var loadedIDs: Set<String> = []
    private let fetch: @Sendable (_ continuation: String?) async throws -> FeedPage

    /// Nonisolated so that views can create the loader in a property initializer:
    /// it only stores the closure.
    nonisolated init(fetch: @escaping @Sendable (_ continuation: String?) async throws -> FeedPage) {
        self.fetch = fetch
    }

    /// Loads the first page again; the old items stay on screen until it arrives.
    func reload() async {
        await load(reset: true)
    }

    /// Loads the next page when `item` is the last one shown.
    func loadMoreIfNeeded(after item: FeedItem) async {
        guard item.id == items.last?.id, continuation != nil else { return }
        await load(reset: false)
    }

    private func load(reset: Bool) async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let page = try await fetch(reset ? nil : continuation)
            if reset {
                items = []
                loadedIDs = []
            }
            // Continuations sometimes repeat a video of the previous page.
            items += page.items.filter { loadedIDs.insert($0.id).inserted }
            continuation = page.continuation
            errorMessage = nil
        } catch is CancellationError {
            return
        } catch let error as URLError where error.code == .cancelled {
            return
        } catch {
            errorMessage = error.localizedDescription
        }
        hasLoaded = true
    }
}
