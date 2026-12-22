import CryptoKit
import Foundation

// MARK: - Types

/// Something the shell can do from one of the palette's tool scopes, such as
/// @engine: the scope, what its row says and wears, and what it does. Its
/// identity comes from the scope and `key`, so the row the core ranked finds
/// the same choice when it is picked.
struct BrowserPaletteChoice {
    let scope: PaletteScope
    let key: String
    let name: String
    let detail: String
    let symbol: String
    let run: @MainActor () -> Void
    /// Whether running it leads to more choices, which the palette shows in
    /// its place, rather than closing the palette.
    var stepsInto = false

    var id: UUID {
        let digest = Array(SHA256.hash(data: Data("\(scope.name)/\(key)".utf8)))
        return UUID(
            uuid: (
                digest[0], digest[1], digest[2], digest[3], digest[4], digest[5], digest[6], digest[7],
                digest[8], digest[9], digest[10], digest[11], digest[12], digest[13], digest[14], digest[15]
            ))
    }

    /// The choice as the core ranks it.
    var paletteChoice: PaletteToolChoice {
        PaletteToolChoice(id: id, scope: scope, name: name, detail: detail, symbol: symbol, stepsInto: stepsInto)
    }
}

/// The host operations and shortcut labels that the core cannot present itself.
@MainActor
struct BrowserCommandPaletteCommandRegistry {
    // MARK: - Static Variables

    private static var aliasesByLocale: [Locale: PaletteTextAliases] = [:]

    // MARK: - Variables

    var shortcut: (ShortcutCommand) -> BrowserShortcut? = { _ in nil }
    var perform: (ShortcutCommand) -> Bool
    var openSettings: (BrowserSettingsDestination) -> Bool = { _ in false }
    var switchSpace: (UUID) -> Bool = { _ in false }
    var reopenArchivedTab: (UUID) -> Bool = { _ in false }
    var copy: (String) -> Void = { _ in }
    var externalApplicationName: (String) -> String? = { _ in nil }
    var openExternalApplication: @MainActor (BrowserCopiedLink, @escaping @MainActor () -> Bool) async throws -> Bool =
        { _, _ in false }
    /// Arma's saved themes the palette may put on the Space, read when asked.
    var themes: () -> [PaletteTheme] = { [] }
    var applyTheme: (UUID) -> Void = { _ in }
    /// What the shell can do from one of Arma's tool scopes.
    var choiceProvider: (PaletteScope) -> [BrowserPaletteChoice] = { _ in [] }
    /// Steps back out of a choice a tool scope stepped into, answering whether there was one.
    var stepBack: (PaletteScope) -> Bool = { _ in false }

    // MARK: - Actions - Choices

    /// What the shell can do from tool scope `scope`, as the core ranks it.
    func choices(in scope: PaletteScope) -> [PaletteToolChoice] {
        choiceProvider(scope).map(\.paletteChoice)
    }

    /// Does the choice `id` of tool scope `scope`, answering whether it was there.
    func runChoice(_ id: UUID, in scope: PaletteScope) -> Bool {
        guard let choice = choiceProvider(scope).first(where: { $0.id == id }) else { return false }
        choice.run()
        return true
    }

    // MARK: - Actions - Localization

    /// Supplies localized spellings for catalog identities. Ranking and availability belong to the core.
    static func aliases(for locale: Locale) -> PaletteTextAliases {
        if let cached = aliasesByLocale[locale] { return cached }

        let commands = ShortcutCommand.all.filter(\.offersInPalette).map { command in
            PaletteCommandAlias(
                command: command, title: command.title(locale: locale),
                sectionTitle: command.section.title(locale: locale))
        }
        let destinations = Dictionary(uniqueKeysWithValues: BrowserSettingsDestination.all.map { ($0.name, $0) })
        let settings = SettingsDestination.all.compactMap { identity -> PaletteSettingsAlias? in
            guard let destination = destinations[identity.name] else { return nil }
            return PaletteSettingsAlias(
                destination: identity, title: localized(destination.title, in: locale),
                terms: [destination.subtitle, destination.searchTerms].map { localized($0, in: locale) }
                    .joined(separator: " "))
        }
        let aliases = PaletteTextAliases(commands: commands, settings: settings)
        aliasesByLocale[locale] = aliases
        return aliases
    }

    private static func localized(_ resource: LocalizedStringResource, in locale: Locale) -> String {
        var resource = resource
        resource.locale = locale
        return String(localized: resource)
    }
}
