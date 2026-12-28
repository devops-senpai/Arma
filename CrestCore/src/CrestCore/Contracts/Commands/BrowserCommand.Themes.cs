namespace CrestCore.Contracts;

/// Arma's theme commands. The Mac shell performs them (`BrowserMacCommand`);
/// no other shell offers themes, so the core has nothing to do for them.
public sealed partial class BrowserCommand {
    #region Static Variables

    public static readonly BrowserCommand SaveSpaceTheme = new(Kinds.SaveSpaceTheme, name: "saveSpaceTheme",
        CommandSection.Spaces, title: "Save Look as Theme", symbol: "paintpalette",
        searchTerms: "theme save colors look appearance", supportedOn: platform => platform.SupportsLayoutEditor,
        standsInLayout: false, agents: AgentAccess.NotOffered, perform: _ => { });
    public static readonly BrowserCommand ImportTheme = new(Kinds.ImportTheme, name: "importTheme", CommandSection.Spaces,
        title: "Import Theme", symbol: "square.and.arrow.down", menuTitle: "Import Theme…",
        searchTerms: "theme load file colors look appearance", supportedOn: platform => platform.SupportsLayoutEditor,
        standsInLayout: false, agents: AgentAccess.NotOffered, perform: _ => { });
    public static readonly BrowserCommand ExportTheme = new(Kinds.ExportTheme, name: "exportTheme", CommandSection.Spaces,
        title: "Export Theme", symbol: "square.and.arrow.up", menuTitle: "Export Theme…",
        searchTerms: "theme save file share colors look appearance", supportedOn: platform => platform.SupportsLayoutEditor,
        standsInLayout: false, agents: AgentAccess.NotOffered, perform: _ => { });

    #endregion
}
