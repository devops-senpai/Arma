import AppKit

/// Arma's window of a link's own, which the page's menu asks for: the kind of
/// window a tab dragged out of the window gets.
extension BrowserMacActionPerformer {
    // MARK: - Actions - Windows

    /// Opens the link in a window of its own over the Space, which browses
    /// with the Space's profile and keeps its tab to itself.
    func openLinkInOwnWindow(_ value: OpenLinkInOwnWindow) {
        guard let url = URL(string: value.url), ExternalWebLink.accepts(url), let sourceWindowID else { return }
        windows?.openWindow(opening: url, in: value.spaceID, from: sourceWindowID)
    }
}
