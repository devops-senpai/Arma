import Foundation
import Observation

@Observable
@MainActor
final class MobileBrowserWindowSceneModel {
    // MARK: - Static Variables

    /// A link from another app opened on another Space because the one it
    /// routes to is locked.
    private static let linkOpenedBesideLockedSpace = BrowserNotice(
        message: String(localized: "This link’s Space is locked, so it opened here"),
        systemImage: "lock.fill"
    )

    /// A link from another app opened nowhere because every Space is locked.
    private static let linkRefusedByLockedSpaces = BrowserNotice(
        message: String(localized: "Couldn’t open this link because every Space is locked"),
        systemImage: "lock.fill"
    )

    // MARK: - Types

    /// A window's private browsing: a private workspace of its own and what
    /// shows it. It closes with the window.
    struct PrivateBrowsingRuntime {
        let browser: BrowserStore
        let pages: MobileBrowserPageStore
        let navigation: MobileBrowserNavigationState
        let transientBrowsing: BrowserTransientBrowsingCoordinator
    }

    // MARK: - Variables

    let browser: BrowserStore
    let pages: MobileBrowserPageStore
    let navigation: MobileBrowserNavigationState
    let transientBrowsing: BrowserTransientBrowsingCoordinator
    /// This window's private browsing. A window shown again after it closed
    /// browses in a new private workspace, never in the one that closed.
    private(set) var privateRuntime: PrivateBrowsingRuntime
    let windowState: BrowserWindowStateStore
    let pageStoreRegistry: MobileBrowserPageStoreRegistry
    let spaceAccess: BrowserSpaceAccessController
    let startupBehavior: StartupBehavior
    /// The window this scene is shown in, which its pages' dialogs show over.
    let windowAnchor: MobileWindowAnchor
    /// Whether the window's palettes leave the keyboard down while Crest
    /// opens.
    let openingKeyboard: MobileOpeningKeyboard

    @ObservationIgnored private let privateDownloads: MobileBrowserDownloads?
    @ObservationIgnored private let cloudSyncLifecycle: MobileCloudSyncLifecycle
    /// The pictures of tabs kept as files, which this window's private
    /// browsing never has.
    @ObservationIgnored private let tabPictureArchive: MobileTabPictureArchive?
    /// Whether the window closed, taking its private workspace with it.
    @ObservationIgnored private var isClosed = false
    /// Whether the resident pages were archived since the scene was last
    /// active. A scene passes through `.inactive` on its way to `.background`,
    /// and the archive it wrote there still holds when it arrives.
    @ObservationIgnored private var archivedResidentPagesSinceActive = false

    var privateBrowser: BrowserStore { privateRuntime.browser }
    var privatePages: MobileBrowserPageStore { privateRuntime.pages }
    var privateNavigation: MobileBrowserNavigationState { privateRuntime.navigation }
    var privateTransientBrowsing: BrowserTransientBrowsingCoordinator { privateRuntime.transientBrowsing }

    /// Whether Crest starts on a new tab, as the person has it set now.
    private var startsOnNewTab: Bool {
        (browser.workspaceModel?.appPreferences?.startup ?? startupBehavior).opensNewTab
    }

    // MARK: - Initializers

    init(
        id: UUID,
        rootBrowser: BrowserStore,
        permissionCenter: BrowserSitePermissionCenter,
        pageStoreRegistry: MobileBrowserPageStoreRegistry,
        spaceAccess: BrowserSpaceAccessController,
        cloudSyncLifecycle: MobileCloudSyncLifecycle,
        tabStateArchive: (any BrowserTabStateArchiving)?,
        tabPictureArchive: MobileTabPictureArchive? = nil,
        windowLayouts: BrowserWindowLayouts,
        startupBehavior: StartupBehavior,
        usesEphemeralWebsiteDataStores: Bool = false,
        mediaSessionStore: BrowserMediaSessionStore? = nil,
        downloads: MobileBrowserDownloads? = nil,
        privateDownloads: MobileBrowserDownloads? = nil
    ) {
        // A scene restores the Space it showed, and the tab it was on when the
        // launch returns to it.
        let browser = rootBrowser.makeWindowStore(
            BrowserWindowOpening(id: id, saved: true, restoresTabs: startupBehavior.activatesRestoredTab))
        let windowState = BrowserWindowStateStore(id: id, browser: browser, layouts: windowLayouts)
        let sidebarIsPresented = windowState.sidebarIsPresented ?? true
        let navigation = MobileBrowserNavigationState(
            regularSidebarIsPresented: sidebarIsPresented,
            initiallyShowsCompactPage: !sidebarIsPresented || browser.shownTab != nil,
            allowsCompactFloatingSidebar: BrowserDeviceAppearanceStore.shared.allowsFloatingSidebar
        )
        let transientBrowsing = BrowserTransientBrowsingCoordinator()
        let windowAnchor = MobileWindowAnchor()
        let pages = MobileBrowserPageStore(
            window: browser, usesEphemeralWebsiteDataStores: usesEphemeralWebsiteDataStores,
            permissionCenter: permissionCenter,
            mediaSessionStore: mediaSessionStore, downloads: downloads, tabStateArchive: tabStateArchive,
            tabPictureArchive: tabPictureArchive, spaceAccess: spaceAccess, transientBrowsing: transientBrowsing,
            windowAnchor: windowAnchor)
        browser.tabCopying = pages
        self.browser = browser
        self.navigation = navigation
        self.pages = pages
        self.transientBrowsing = transientBrowsing
        self.windowAnchor = windowAnchor
        openingKeyboard = MobileOpeningKeyboard(anchor: windowAnchor)
        privateRuntime = Self.openPrivateBrowsing(
            core: rootBrowser.core, sidebarIsPresented: sidebarIsPresented, spaceAccess: spaceAccess,
            downloads: privateDownloads, windowAnchor: windowAnchor)
        self.privateDownloads = privateDownloads
        self.windowState = windowState
        self.pageStoreRegistry = pageStoreRegistry
        self.spaceAccess = spaceAccess
        self.cloudSyncLifecycle = cloudSyncLifecycle
        self.tabPictureArchive = tabPictureArchive
        self.startupBehavior = startupBehavior
    }

    // MARK: - Actions - Window

    @discardableResult
    func presentGettingStartedAfterSetup(matching assignment: BrowserTabRuntimeAssignment) -> Bool {
        guard
            let space = browser.selectedUnlockedSpace(
                matching: BrowserSpaceRuntimeAssignment(spaceID: assignment.spaceID, profileID: assignment.profileID),
                accessController: spaceAccess),
            browser.spaceModels.first?.id == space.id,
            browser.selectedTabID(in: space.id) == assignment.tabID,
            space.shownTab(assignment.tabID)?.nativeTabContent == .gettingStarted
        else { return false }
        pages.select()
        navigation.presentSelectedTabAfterSetup()
        return true
    }

    func activateWindow() {
        reopenIfClosed()
        archivedResidentPagesSinceActive = false
        pageStoreRegistry.register(pages)
        pageStoreRegistry.registerPrivateBrowsing(privatePages)
    }

    func cleanupDeferredWebsiteDataStores() async {
        await BrowserDeferredWebsiteDataStoreCleanup.cleanupPendingStores()
    }

    func sweepExpiredTabsWhileActive() async {
        await browser.sweepExpiredBrowsingDataWhileSceneIsActive()
    }

    /// The scene stopped receiving input but still shows. A force quit from
    /// the app switcher ends the app from here, with no `.background` pass
    /// promised first, so the resident pages archive now.
    func prepareForInactiveScene() {
        // The system may end the app from here on, which is no fault of a page.
        _ = try? browser.core.send(FinishReopeningPages())
        spaceAccess.lockAllForInactiveScene()
        flushPendingPersistence(archivingResidentPages: true)
    }

    /// The scene left the foreground, always by way of `.inactive`. The
    /// archive written there still holds: no input reaches a page between
    /// the two phases, and a load that commits in that window is caught by
    /// the next archive. Only a scene that never passed through `.inactive`
    /// since it was last active archives here.
    func prepareForBackgroundScene() {
        openingKeyboard.sceneEntersBackground(startsOnNewTab: startsOnNewTab)
        spaceAccess.lockAll()
        flushPendingPersistence(archivingResidentPages: !archivedResidentPagesSinceActive, sendingPendingChanges: true)
        // A page built ahead would only hold a process in the background.
        pages.dropReadyPage()
    }

    /// The window closed. Other windows still present the standard
    /// confirmations they share; this window's private workspace closes with
    /// it, and so do its private downloads and their records in the shared
    /// private center. Its standard pages go too, once their state is written
    /// out, so the core stops hosting them for a window that is gone. Closing
    /// it again does nothing.
    func closeWindowRuntime() {
        guard !isClosed else { return }
        isClosed = true
        closePrivateWorkspace()
        pageStoreRegistry.unregister(pages)
        pageStoreRegistry.unregister(privatePages)
        flushPendingPersistence(archivingResidentPages: true)
        pages.closeWindowSession()
    }

    func togglePrivateBrowsing(from mode: WorkspaceKind) -> WorkspaceKind {
        if mode.isPrivate {
            cancelPrivateDownloadConfirmations()
            synchronizeSidebarPresentation(navigation)
            return .persistent
        }

        synchronizeSidebarPresentation(privateNavigation)
        privateNavigation.selectTab()
        return .private
    }

    /// Opens `url` as a new tab in private browsing, switching to it.
    func openInPrivateBrowsing(_ url: URL, from mode: WorkspaceKind) -> WorkspaceKind {
        let destination = mode.isPrivate ? mode : togglePrivateBrowsing(from: mode)
        if let space = privateBrowser.shownSpace ?? privateBrowser.spaceModels.first,
            privateBrowser.openNewTab(url: url, matching: BrowserSpaceRuntimeAssignment(space: space)) != nil
        {
            privatePages.selectAndNavigate(to: url.absoluteString)
            privateNavigation.selectTab()
        }
        return destination
    }

    func closePrivateBrowsing() -> WorkspaceKind {
        let closingSpaces = privateBrowser.spaceModels.map(BrowserSpaceRuntimeAssignment.init(space:))
        cancelPrivateDownloadConfirmations()
        privatePages.closePrivateBrowsingSession(closingSpaces)
        privateBrowser.resetPrivateBrowsingSession()
        privateNavigation.showTabViewer()
        privateTransientBrowsing.dismissPeek()
        synchronizeSidebarPresentation(navigation)
        return .persistent
    }

    /// Opens a link another app handed this window where the core routes it,
    /// which is never a locked Space. The window's notice says so when a
    /// locked Space sent the link elsewhere or kept it from opening at all;
    /// no Space is unlocked for it. The link never brings the keyboard up,
    /// nor leaves it up over what it opens.
    @discardableResult
    func routeExternalURL(_ url: URL) async -> Bool {
        guard ExternalWebLink.accepts(url),
            let placement = try? browser.core.query(
                RouteExternalLink(windowIDs: [browser.windowID], url: url.absoluteString))
        else { return false }
        openingKeyboard.linkArrives()
        defer { openingKeyboard.linkOpened() }
        guard let spaceID = placement.spaceID else {
            if browser.spaceModels.contains(where: { spaceAccess.isLocked($0) }) {
                pages.notices.show(Self.linkRefusedByLockedSpaces)
            }
            return false
        }
        guard let space = browser.spaceModel(spaceID), await spaceAccess.unlock(space) else { return false }
        let assignment = BrowserSpaceRuntimeAssignment(space: space)
        guard browser.spaceModel(matching: assignment) != nil else { return false }
        if placement.opensQuickWindow {
            transientBrowsing.presentQuickWindow(BrowserQuickWindowRequest(url: url, spaceAssignment: assignment))
        } else {
            guard browser.openLink(url, matching: assignment) != nil else { return false }
            pages.selectAndNavigate(to: url.absoluteString)
            navigation.selectTab()
        }
        navigation.showOutsideLink()
        if placement.substitutesForLockedSpace {
            pages.notices.show(Self.linkOpenedBesideLockedSpace)
        }
        return true
    }

    // MARK: - Actions - Private browsing

    /// A new private workspace in `core` and what shows it in this window.
    private static func openPrivateBrowsing(
        core: CrestCore, sidebarIsPresented: Bool, spaceAccess: BrowserSpaceAccessController,
        downloads: MobileBrowserDownloads?, windowAnchor: MobileWindowAnchor
    ) -> PrivateBrowsingRuntime {
        let privateBrowser = BrowserStore.privateBrowsing(core: core)
        let privateNavigation = MobileBrowserNavigationState(
            regularSidebarIsPresented: sidebarIsPresented,
            allowsCompactFloatingSidebar: BrowserDeviceAppearanceStore.shared.allowsFloatingSidebar
        )
        let privateTransientBrowsing = BrowserTransientBrowsingCoordinator()
        let privatePages = MobileBrowserPageStore(
            browser: privateBrowser,
            workspaceKind: .private,
            permissionCenter: downloads?.center.permissionCenter ?? BrowserSitePermissionCenter(),
            downloads: downloads,
            linkDestinationHost: BrowserLinkDestinationHost(browser: privateBrowser, spaceAccess: spaceAccess),
            openModifiedLink: { url, spaceID, selecting in
                privateBrowser.openModifiedLink(url, in: spaceID, selecting: selecting)
            },
            transientBrowsing: privateTransientBrowsing,
            windowAnchor: windowAnchor
        )

        privateBrowser.tabCopying = privatePages
        return PrivateBrowsingRuntime(
            browser: privateBrowser, pages: privatePages, navigation: privateNavigation,
            transientBrowsing: privateTransientBrowsing)
    }

    /// Closes this window's private workspace, once: its pages, downloads and
    /// their records go with it.
    private func closePrivateWorkspace() {
        cancelPrivateDownloadConfirmations()
        for space in privateBrowser.spaceModels {
            privatePages.downloadCenter.deleteRecords(profileID: space.profileID, spaceID: space.id)
        }
        privateBrowser.close()
        privateBrowser.family.close()
    }

    /// A window shown again after it closed browses privately in a new
    /// workspace.
    private func reopenIfClosed() {
        guard isClosed else { return }
        isClosed = false
        privateRuntime = Self.openPrivateBrowsing(
            core: browser.core, sidebarIsPresented: windowState.sidebarIsPresented ?? true, spaceAccess: spaceAccess,
            downloads: privateDownloads, windowAnchor: windowAnchor)
    }

    /// Private downloads share one confirmation across windows; this window
    /// cancels only its own private profile's requests.
    private func cancelPrivateDownloadConfirmations() {
        privatePages.downloadRiskConfirmation.cancelAll(
            profileIDs: Set(privateBrowser.spaceModels.map(\.profileID)))
    }

    /// Writes the core's pending edits, and with `archivingResidentPages` each
    /// resident page's engine state first. Reading that state is a synchronous
    /// round trip to every page's web content process, so a scene asks for it
    /// once per excursion from `.active`, not on each phase it passes through.
    /// With `sendingPendingChanges` it then sends what is left to upload to iCloud.
    private func flushPendingPersistence(archivingResidentPages: Bool, sendingPendingChanges: Bool = false) {
        // Reading resident WebKit session state must happen while pages remain
        // resident, before the asynchronous persistence flush begins.
        if archivingResidentPages {
            pages.archiveResidentTabStates()
            archivedResidentPagesSinceActive = true
        }
        // iOS may suspend the app once the scene leaves the foreground and end
        // it while suspended, so the flush, and the send after it, keep it
        // running until they are done.
        let backgroundTask = MobileBackgroundTask(named: "Save pending edits")
        Task { [browser, pages, cloudSyncLifecycle, tabPictureArchive] in
            await BrowserPersistenceFlush().run {
                await browser.flushPendingSyncPersistenceUntilSettled()
                await pages.flushPendingTabStateWrites()
                await tabPictureArchive?.settle()
            }
            if sendingPendingChanges { await cloudSyncLifecycle.sendPendingChanges() }
            backgroundTask.end()
        }
    }

    private func synchronizeSidebarPresentation(
        _ navigation: MobileBrowserNavigationState
    ) {
        if windowState.sidebarIsPresented ?? true {
            navigation.dockRegularSidebar()
            return
        }
        navigation.hideRegularSidebar()
    }
}
