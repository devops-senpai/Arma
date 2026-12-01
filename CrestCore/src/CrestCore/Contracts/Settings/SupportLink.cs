namespace CrestCore.Contracts;

/// A community or support page outside Crest that About links to, as the Mac's
/// `BrowserAboutLinks` names them, each carrying its address so no interface
/// keeps a copy of its own. A link travels as its index in `All`, so `All` is
/// append-only.
public sealed class SupportLink {
    #region Static Variables

    /// Where people share feedback on Arma, which has no forum: its GitHub Issues.
    public static readonly SupportLink Feedback = new(name: "feedback", url: "https://github.com/devops-senpai/Arma/issues");

    /// The issue tracker where people report problems with Crest.
    public static readonly SupportLink Issues = new(name: "issues",
        url: "https://github.com/devops-senpai/Arma/issues/new/choose");

    /// Arma has no roadmap board: its open issues stand in.
    public static readonly SupportLink Roadmap = new(name: "roadmap",
        url: "https://github.com/devops-senpai/Arma/issues");

    public static IReadOnlyList<SupportLink> All { get; } = [Feedback, Issues, Roadmap];

    #endregion

    #region Variables

    public string Name { get; }

    /// The page's address.
    public string Url { get; }

    #endregion

    #region Constructors

    private SupportLink(string name, string url) {
        Name = name;
        Url = url;
    }

    #endregion

    #region Actions - Lookup

    public static SupportLink? Named(string? name) => All.FirstOrDefault(link => link.Name == name);

    #endregion
}
