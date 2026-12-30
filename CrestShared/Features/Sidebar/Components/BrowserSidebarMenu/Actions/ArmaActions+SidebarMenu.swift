import Foundation

// Arma's rows: a window of a tab's own, carrying a card, and a folder back in
// its Space's colors.

extension OpenTabInOwnWindow {
    @MainActor func perform(on turn: BrowserSidebarMenuTurn) { turn.context.openInNewWindow?(tabID) }
}

extension BeginCardCarry {
    /// The card rides the pointer until a click puts it down, as a
    /// Shift-Command drag carries it; the content area that shows the card
    /// takes the request up.
    @MainActor func perform(on turn: BrowserSidebarMenuTurn) { turn.host.sidebarInteraction?.requestCardCarry(tabID) }
}

extension UseSpaceFolderColors {
    /// Drops the folder's path from the Space's shown look and any color the
    /// folder holds itself, so it wears the Space's folder colors again.
    @MainActor func perform(on turn: BrowserSidebarMenuTurn) {
        let space = turn.context.space
        let browser = turn.browser
        guard let folder = space.folders.model(folderID) else { return }
        if space.settings.shownLook.folderOverride(of: folder, in: space) != nil {
            let path = space.folderPath(of: folder)
            let look = space.settings.shownLook.withFolderOverride(path) {
                $0 = FolderColorOverride(path: path, color: nil, backColor: nil, outlineColor: nil)
            }
            if BrowserDeviceAppearanceStore.shared.shownColorScheme == .dark, space.settings.darkBranding != nil {
                browser.updateSpaceDarkBranding(look.normalized(), in: space.id)
            } else {
                browser.updateSpaceBranding(look.normalized(), in: space.id)
            }
        }
        if folder.color.map({ $0 != .folderDefault }) ?? false {
            browser.clearFolderColor(folder.id, matching: turn.host.assignment)
        }
    }
}
