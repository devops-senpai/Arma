import SwiftUI

/// A Space's crest and icon colors kept apart from its sidebar's, so a theme
/// laid over the Space changes only the sidebar.
extension SpaceBranding {
    // MARK: - Actions - Identity

    /// Gives the crest and the icon colors of their own, the ones they wear
    /// now, so a theme's colors never change them: the icon its color rather
    /// than the accent, and the crest a palette entry for each layer. The
    /// core gives the crest that palette the first time a layer is painted,
    /// copied from what each layer wears, so painting one layer with the
    /// fill it wears does that and changes nothing else.
    mutating func keepIdentityColors() {
        if symbolColor == nil { symbolColor = primaryColor }
        let field = BrowserCrestForgeLayer.field
        setForgeFill(forgeFill(of: field).picked, of: field)
    }

    /// This look wearing `house`'s crest in the house's own colors, with the
    /// sidebar left as it is. Upstream a house starts the whole look over,
    /// colors included; here the Space's theme colors the sidebar, so a
    /// house gives the Space only its crest.
    func wearingCrest(of house: SpaceHouse) -> SpaceBranding {
        var started = house.applying(to: self)
        started.keepIdentityColors()
        return wearing(started.crest)
    }

    /// This look wearing `crest` as its icon, with the sidebar left as it is.
    func wearing(_ crest: SpaceCrest) -> SpaceBranding {
        var updated = self
        updated.iconStyle = .layeredCrest
        updated.crest = crest
        updated.hasCustomAppearance = true
        return updated.normalized()
    }

    /// Whether this look wears `house`'s crest as `wearingCrest(of:)` gives it.
    func wearsCrest(of house: SpaceHouse) -> Bool {
        iconStyle == .layeredCrest && crest == wearingCrest(of: house).crest
    }

    /// This look wearing a new crest shuffled from the Forge's parts, with
    /// the sidebar left as it is.
    func shuffledCrest() -> SpaceBranding {
        var shuffled = BrowserCrestForge.shuffled(self)
        shuffled.keepIdentityColors()
        var updated = self
        updated.crest = shuffled.crest
        updated.hasCustomAppearance = true
        return updated.normalized()
    }
}
