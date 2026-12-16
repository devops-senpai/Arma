import Foundation

extension BrowserCommandPaletteModel {
    /// Shows the choices a choice just stepped into, from an empty field.
    func steppedIntoChoice() {
        narrowed(keeping: "")
    }

    /// Puts a saved theme on the shown Space and closes.
    func paletteThemeMove(_ value: PaletteThemeMove) {
        guard isCurrent, let commands else { return }
        commands.applyTheme(value.themeID)
        dismiss()
    }

    /// Runs a tool scope's choice: one that steps into more choices keeps the
    /// palette open on them, any other closes it.
    func paletteChoiceMove(_ value: PaletteChoiceMove) {
        guard isCurrent, let scope = activeScope, commands?.runChoice(value.choiceID, in: scope) == true else { return }
        if value.stepsInto { steppedIntoChoice() } else { dismiss() }
    }

    /// Asks again for what a tool scope offers, once something it waited on
    /// arrives, such as a Space's saved logins read in the background, as
    /// `Notification.Name.browserPaletteChoicesChanged` says.
    func choicesChanged() {
        guard activeScope != nil else { return }
        requestAnswer()
    }
}

extension Notification.Name {
    /// What a tool scope offers changed after the palette asked, such as a
    /// Space's saved logins arriving from the Keychain, so an open palette
    /// asks again.
    static let browserPaletteChoicesChanged = Notification.Name("BrowserPaletteChoicesChanged")
}
