import SwiftUI

/// Taps on the tab that is already selected.
@Observable
final class TabReselection {
    private(set) var tab: AppTab?
    /// Grows with every tap, so the same tab tapped twice is still a change.
    private(set) var count = 0

    func reselect(_ tab: AppTab) {
        self.tab = tab
        count += 1
    }
}

extension EnvironmentValues {
    /// The tab a view belongs to; nil outside tabs, for example in the player.
    @Entry var appTab: AppTab? = nil
}

extension View {
    /// Tapping the current tab scrolls this scroll view to the top, or refreshes it when it is
    /// already at the top.
    func scrollsToTopOnReselect(refresh: @escaping () async -> Void) -> some View {
        modifier(ReselectScroll(refresh: refresh))
    }
}

private struct ReselectScroll: ViewModifier {
    let refresh: () async -> Void
    @Environment(\.appTab) private var appTab
    @Environment(TabReselection.self) private var reselection
    @State private var position = ScrollPosition(edge: .top)
    @State private var isAtTop = true

    func body(content: Content) -> some View {
        content
            .scrollPosition($position)
            .onScrollGeometryChange(for: Bool.self) { geometry in
                geometry.contentOffset.y <= -geometry.contentInsets.top + 1
            } action: { _, isAtTop in
                self.isAtTop = isAtTop
            }
            .onChange(of: reselection.count) {
                guard let appTab, reselection.tab == appTab else { return }
                if isAtTop {
                    Task { await refresh() }
                } else {
                    withAnimation { position.scrollTo(edge: .top) }
                }
            }
    }
}
