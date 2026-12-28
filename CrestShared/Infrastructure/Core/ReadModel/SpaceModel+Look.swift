import Foundation

/// The Space's look with its paint, as chosen and as its windows show it.
extension SpaceModel {
    // MARK: - Variables

    /// The look as the person chose it for the windows' appearance now: the
    /// look they chose for dark windows while the windows are dark and the
    /// Space keeps one, else its look. Editors and exports read `settings`
    /// themselves; everything that draws reads this.
    var chosen: PaintedLook {
        guard BrowserDeviceAppearanceStore.shared.shownColorScheme == .dark, settings.darkBranding != nil else {
            return PaintedLook(look: settings.look, paint: settings.paint)
        }
        return settings.darkLook.painted
    }

    /// The look as the windows' appearance shows it now: as chosen in light,
    /// and in dark with its colors dimmed as far as the device asks.
    var shown: PaintedLook {
        // Light, or dark undimmed, draws the look as chosen, so only a dimmed
        // dark window follows how far the dimming goes.
        guard BrowserDeviceAppearanceStore.shared.dimsSpaceColors, let dimmed else { return chosen }
        return dimmed
    }

    /// The dimmed look, which `SpacePaints` keeps and announces, or nil for a
    /// Space no workspace holds.
    private var dimmed: PaintedLook? {
        access(keyPath: \.dimmed)
        return workspace?.paints.dimmed(id)
    }

    // MARK: - Actions - Changes

    /// `SpacePaints` stored another dimmed look for this Space.
    func dimmedLookChanged() {
        withMutation(keyPath: \.dimmed) {}
    }
}
