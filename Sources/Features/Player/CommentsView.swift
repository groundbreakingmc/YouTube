import SwiftUI

/// Comments of the open video, page by page.
struct CommentsView: View {
    let firstContinuation: String

    @State private var comments: [Comment] = []
    @State private var continuation: String?
    @State private var isLoading = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            List {
                ForEach(comments) { comment in
                    CommentRow(comment: comment)
                        .task {
                            if comment.id == comments.last?.id { await loadMore() }
                        }
                }
                if let errorMessage {
                    Text(errorMessage)
                        .foregroundStyle(.secondary)
                }
                if isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                }
            }
            .listStyle(.plain)
            .navigationTitle("Комментарии")
            .navigationBarTitleDisplayMode(.inline)
        }
        .task {
            continuation = firstContinuation
            await loadMore()
        }
    }

    private func loadMore() async {
        guard let token = continuation, !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let page = try await InnerTubeClient.shared.comments(continuation: token)
            comments += page.comments
            continuation = page.continuation
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

private struct CommentRow: View {
    let comment: Comment

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Avatar(url: comment.avatarURL, size: 32)
            VStack(alignment: .leading, spacing: 4) {
                Text([comment.author, comment.published].compactMap { $0 }.joined(separator: " · "))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Text(comment.text)
                    .font(.subheadline)
                if let likes = comment.likes, !likes.isEmpty {
                    Label(likes, systemImage: "hand.thumbsup")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}
