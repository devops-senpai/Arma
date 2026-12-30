import Foundation

// Arma's theme actions. Only the Mac offers the theme commands, so only its
// performer answers them.
extension ApplePlatformActionPerformer {
    func saveShownSpaceTheme(_ value: SaveShownSpaceTheme) { neverAsked(value) }
    func importThemeFiles(_ value: ImportThemeFiles) { neverAsked(value) }
    func exportShownSpaceTheme(_ value: ExportShownSpaceTheme) { neverAsked(value) }
}
