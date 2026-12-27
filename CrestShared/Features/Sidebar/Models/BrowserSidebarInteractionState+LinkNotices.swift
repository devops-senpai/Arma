import Foundation

extension BrowserSidebarInteractionState {
    // MARK: - Actions - Link Feedback

    /// Confirms a tab that a link, a page or an extension opened behind the
    /// page the person is using, in the window that opened it.
    func browserDidOpenBackgroundTab() {
        guard let windowID else { return }
        BrowserNoticeCenter.shared.post(.openedInBackgroundTab, for: windowID)
    }

    /// Confirms a tab that a link, a page or an extension opened behind the
    /// page the person is using, in the window that opened it, offering to
    /// show it.
    func browserDidOpenBackgroundTab(show: @escaping @MainActor () -> Void) {
        guard let windowID else { return }
        BrowserNoticeCenter.shared.post(.openedInBackgroundTab(show: show), for: windowID)
    }

    /// Asks the window's sidebar to bring a tab this window opened into view.
    func browserDidOpenTab(_ tabID: UUID, in spaceID: UUID) {
        revealRequest = BrowserSidebarRevealRequest(tabID: tabID, spaceID: spaceID)
    }
}
