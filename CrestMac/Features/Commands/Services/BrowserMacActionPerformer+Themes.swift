import AppKit
import UniformTypeIdentifiers

/// Arma's theme actions: saving the shown Space's looks as a theme, and theme
/// files in and out through the Mac's panels.
extension BrowserMacActionPerformer {
    // MARK: - Actions - Themes

    /// The Space the window shows, while it is unlocked.
    private var themedSpace: SpaceModel? {
        guard let space = browser.spaceModel(browser.selectedSpaceID), !spaceAccess.isLocked(space) else { return nil }
        return space
    }

    func saveShownSpaceTheme(_ value: SaveShownSpaceTheme) {
        guard let space = themedSpace else { return }
        BrowserThemeLibrary.shared.saveAsTheme(space)
        chrome.showNotice(BrowserNotice(message: String(localized: "Theme Saved"), systemImage: "paintpalette"))
    }

    func importThemeFiles(_ value: ImportThemeFiles) {
        let panel = NSOpenPanel()
        panel.title = String(localized: "Import Theme")
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = true
        panel.begin { [chrome] response in
            guard response == .OK else { return }
            MainActor.assumeIsolated {
                let imported = panel.urls.filter { (try? BrowserThemeLibrary.shared.importFile(at: $0)) != nil }
                chrome.showNotice(
                    imported.isEmpty
                        ? BrowserNotice(
                            message: String(localized: "That file is not an Arma theme."),
                            systemImage: "exclamationmark.triangle.fill")
                        : BrowserNotice(message: String(localized: "Theme Imported"), systemImage: "paintpalette"))
            }
        }
    }

    func exportShownSpaceTheme(_ value: ExportShownSpaceTheme) {
        guard let space = themedSpace else { return }
        let theme = BrowserThemeLibrary.theme(of: space, named: space.settings.name)
        let panel = NSSavePanel()
        panel.title = String(localized: "Export Theme")
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "\(space.settings.name).json"
        panel.begin { response in
            guard response == .OK, let url = panel.url else { return }
            try? theme.json().write(to: url, options: .atomic)
        }
    }
}
