import SwiftUI

// MARK: - Types

/// An engine's mark: its own artwork, or a symbol for one without any.
enum BrowserEngineArtwork {
    case asset(String)
    case symbol(String)

    /// The artwork's name in the app's assets; a symbol has none.
    var assetName: String? {
        if case .asset(let name) = self { return name }
        return nil
    }
}
/// Describes a selectable engine with its own artwork and capabilities.
struct BrowserEngineOption: Identifiable {
    // MARK: - Static Variables

    static let all: [BrowserEngineOption] = [
        BrowserEngineOption(
            engine: .chromium, logo: .asset("EngineChromium"),
            benefits: [
                "Smooth webpage performance",
                "Chrome Web Store extensions",
                "Protected video, with WebKit fallback",
            ]),
        BrowserEngineOption(
            engine: .webKit, logo: .asset("EngineWebKit"),
            benefits: [
                "Native macOS handling",
                "FairPlay protected video",
                "Reader Mode",
            ]),
        BrowserEngineOption(
            engine: .servo, logo: .symbol("gearshape.2.fill"),
            benefits: ["Independent Rust engine", "Firefox add-on page scripts", "Experimental"]),
    ]

    // MARK: - Variables

    let engine: EngineKind
    let logo: BrowserEngineArtwork
    let benefits: [LocalizedStringResource]
    var id: EngineKind { engine }

    // MARK: - Actions - Lookup

    /// The name of `engine`'s logo in the app's assets, or nil for an engine
    /// this list does not show or marks with a symbol.
    static func logo(of engine: EngineKind) -> String? {
        all.first { $0.engine == engine }?.logo.assetName
    }
}
