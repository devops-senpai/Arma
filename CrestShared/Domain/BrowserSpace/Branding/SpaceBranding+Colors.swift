import Foundation

/// The colors a Space's look draws with, by the part each plays, for Arma's
/// theme tools and backdrops, which read a look's slots themselves: the first
/// is the sidebar behind the tabs, the second the accent.
extension SpaceBranding {
    // MARK: - Variables

    var backgroundColor: BrandColor {
        colors.indices.contains(0) ? colors[0] : Self.fallbackColor
    }

    var primaryColor: BrandColor {
        colors.indices.contains(1) ? colors[1] : backgroundColor
    }
}
