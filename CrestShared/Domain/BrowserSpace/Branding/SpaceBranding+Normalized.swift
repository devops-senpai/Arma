import Foundation

extension SpaceBranding {
    // MARK: - Actions - Normalizing

    /// This look with the core's branding rules applied, announcing the
    /// readability and rendering vocabulary it needs, as a Space keeps it.
    /// Arma shapes a look in Swift where it dresses a theme, colors a folder
    /// or takes one from the terminal, and asks the core to settle it before
    /// the Space wears it. A core that cannot answer keeps the look as it is.
    func normalized() -> SpaceBranding {
        (try? CrestCore.answer(NormalizeBranding(branding: self)))?.branding ?? self
    }
}
