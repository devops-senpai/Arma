import AppKit

/// The palette's theme rows: putting a saved theme on the Space the window
/// shows. The theme commands themselves are platform actions the window's
/// performer does (`BrowserMacActionPerformer+Themes`).
extension BrowserCommandActions {
    // MARK: - Actions - Themes

    /// The Space the window shows, while it is unlocked.
    private var themedSpace: SpaceModel? {
        guard let space = browser.spaceModel(browser.selectedSpaceID), !spaceAccess.isLocked(space) else { return nil }
        return space
    }

    /// Puts the saved theme `id` on the Space the window shows, which wears
    /// it from then on.
    func applySavedTheme(_ id: UUID) {
        guard let space = themedSpace else { return }
        let library = BrowserThemeLibrary.shared
        if let problem = library.choose(id, for: space.id, in: browser) {
            chrome.showNotice(BrowserNotice(message: problem, systemImage: "exclamationmark.triangle.fill"))
        } else if let name = library.entry(id)?.name {
            chrome.showNotice(
                BrowserNotice(message: String(localized: "Theme “\(name)” Applied"), systemImage: "paintpalette"))
        }
    }
}
