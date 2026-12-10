import SwiftUI

/// Search tab: suggestions while typing, results after submitting.
struct SearchView: View {
    @State private var query = ""
    @State private var submittedQuery: String?
    @State private var suggestions: [String] = []
    @State private var recent = RecentSearches()

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Поиск")
                .navigationDestination(for: Route.self) { route in
                    route.destination
                }
        }
        // Search is a regular tab, so the field stays visible at the top instead of the tab bar.
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Видео, каналы, ссылки")
        .onSubmit(of: .search) {
            submit(query)
        }
        .task(id: query) {
            await loadSuggestions()
        }
    }

    @ViewBuilder
    private var content: some View {
        if let submittedQuery, submittedQuery == query {
            SearchResultsView(query: submittedQuery)
                .id(submittedQuery)
        } else if query.isEmpty {
            if recent.queries.isEmpty {
                ContentUnavailableView("Найдите видео или вставьте ссылку", systemImage: "magnifyingglass")
            } else {
                recentList
            }
        } else {
            List(suggestions, id: \.self) { suggestion in
                SuggestionRow(suggestion: suggestion, typed: query) {
                    submit(suggestion)
                } onFill: {
                    query = suggestion + " "
                }
            }
            .listStyle(.plain)
        }
    }

    private var recentList: some View {
        List {
            Section {
                ForEach(recent.queries, id: \.self) { recentQuery in
                    Button {
                        submit(recentQuery)
                    } label: {
                        Label(recentQuery, systemImage: "clock.arrow.circlepath")
                    }
                    .buttonStyle(.plain)
                }
                .onDelete { offsets in
                    recent.remove(atOffsets: offsets)
                }
            } header: {
                HStack {
                    Text("Недавние")
                    Spacer()
                    Button("Очистить") { recent.clear() }
                        .font(.footnote)
                }
            }
        }
        .listStyle(.plain)
    }

    private func submit(_ text: String) {
        let text = text.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }
        query = text
        submittedQuery = text
        recent.add(text)
    }

    private func loadSuggestions() async {
        guard !query.isEmpty, query != submittedQuery else {
            suggestions = []
            return
        }
        // Wait for a pause in typing; a new keystroke cancels this task.
        do {
            try await Task.sleep(for: .milliseconds(200))
            suggestions = try await InnerTubeClient.shared.suggestions(for: query)
        } catch {
            // Suggestions are optional: keep the previous ones on errors.
        }
    }
}

/// Suggestion: the typed part regular, the completion bold; ↖ puts it into the field.
private struct SuggestionRow: View {
    let suggestion: String
    let typed: String
    let onSubmit: () -> Void
    let onFill: () -> Void

    var body: some View {
        HStack {
            Button(action: onSubmit) {
                Label {
                    Text(highlighted)
                } icon: {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                }
            }
            .buttonStyle(.plain)
            Spacer()
            Button(action: onFill) {
                Image(systemName: "arrow.up.left")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("Подставить в поиск")
        }
    }

    private var highlighted: AttributedString {
        guard suggestion.lowercased().hasPrefix(typed.lowercased()) else { return AttributedString(suggestion) }
        var text = AttributedString(String(suggestion.prefix(typed.count)))
        var completion = AttributedString(String(suggestion.dropFirst(typed.count)))
        completion.inlinePresentationIntent = .stronglyEmphasized
        text += completion
        return text
    }
}

private struct SearchResultsView: View {
    let query: String
    @State private var filter: SearchFilter = .all

    var body: some View {
        VStack(spacing: 12) {
            Picker("Тип", selection: $filter) {
                ForEach(SearchFilter.allCases) { filter in
                    Text(filter.title).tag(filter)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)

            SearchResultsList(query: query, filter: filter)
                .id(filter)
        }
    }
}

private struct SearchResultsList: View {
    @State private var loader: FeedLoader

    init(query: String, filter: SearchFilter) {
        _loader = State(initialValue: FeedLoader { continuation in
            try await InnerTubeClient.shared.search(query, filter: filter, continuation: continuation)
        })
    }

    var body: some View {
        FeedList(loader: loader, emptyTitle: "Ничего не найдено")
    }
}
