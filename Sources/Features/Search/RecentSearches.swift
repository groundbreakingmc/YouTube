import SwiftUI

/// Last search queries, newest first, kept on the device.
@Observable
final class RecentSearches {
    private(set) var queries: [String]

    private static let key = "search.recent"
    private static let limit = 20

    init() {
        queries = UserDefaults.standard.stringArray(forKey: Self.key) ?? []
    }

    func add(_ query: String) {
        queries.removeAll { $0.caseInsensitiveCompare(query) == .orderedSame }
        queries.insert(query, at: 0)
        queries = Array(queries.prefix(Self.limit))
        save()
    }

    func remove(atOffsets offsets: IndexSet) {
        queries.remove(atOffsets: offsets)
        save()
    }

    func clear() {
        queries = []
        save()
    }

    private func save() {
        UserDefaults.standard.set(queries, forKey: Self.key)
    }
}
