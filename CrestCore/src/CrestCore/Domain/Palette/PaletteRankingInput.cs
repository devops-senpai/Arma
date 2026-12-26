using CrestCore.Contracts;

namespace CrestCore.Domain;

/// The captured inputs to palette ranking, after applying its surface and narrowing.
internal sealed record PaletteRankingInput(string Text, IReadOnlyList<SearchedCommand> Commands,
    IReadOnlyList<PaletteSettingsPage> SettingsPages, IReadOnlyList<string> Remote, SearchProvider? Provider,
    PaletteScope? Scope, bool AllowsCompletion, string? Pasteboard, string? ExternalApplicationName = null) {
    /// Arma's saved themes, which the palette offers to put on the Space.
    public IReadOnlyList<PaletteTheme>? Themes { get; init; }
    /// What the platform can do from Arma's tool scopes, offered only inside them.
    public IReadOnlyList<PaletteToolChoice>? Choices { get; init; }
}

/// Settings text authorized by the core's catalog.
internal sealed record PaletteSettingsPage(string Name, string Title, string Terms);
