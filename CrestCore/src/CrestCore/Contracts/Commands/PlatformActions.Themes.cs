namespace CrestCore.Contracts;

// Arma's theme actions. Only the Mac performs them: it shows the save and
// open panels and writes the theme files.

/// Saves the looks of the Space the window shows as a theme named for it,
/// which the Space wears from then on.
public sealed record SaveShownSpaceTheme() : PlatformAction;

/// Asks for theme files and saves each in the theme library.
public sealed record ImportThemeFiles() : PlatformAction;

/// Writes the looks of the Space the window shows to a theme file the person
/// names.
public sealed record ExportShownSpaceTheme() : PlatformAction;
