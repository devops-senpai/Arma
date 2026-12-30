import Foundation

// Arma's sidebar rows that open a window, carry a card or take a folder's
// own colors off. The sidebar menu's turn performs them where the row is
// (`PlatformAction+SidebarMenu`), so the window's performer has nothing to
// do with them.
extension ApplePlatformActionPerformer {
    func beginCardCarry(_ value: BeginCardCarry) {}
    func openTabInOwnWindow(_ value: OpenTabInOwnWindow) {}
    func useSpaceFolderColors(_ value: UseSpaceFolderColors) {}
}
