import Foundation

extension BrandColor {
    // MARK: - Variables

    /// The tone this color reads in as text: light for a light color. The
    /// core says which tone of text reads over the color, and the color
    /// itself reads in the other.
    var textTone: SpaceTextTone { readableTone.readsLight ? .dark : .light }
}
