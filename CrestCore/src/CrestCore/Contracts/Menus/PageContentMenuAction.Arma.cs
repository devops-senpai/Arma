using CrestCore.Application;

namespace CrestCore.Contracts;

/// Arma's row of a page's menu: the link in a window of its own.
public sealed partial class PageContentMenuAction {
    #region Static Variables

    /// Opens the link in a window of its own over the page's Space, the kind
    /// a tab dragged out of the window gets, on a Mac whose window isn't
    /// private. It leads Crest's link rows.
    public static readonly PageContentMenuAction NewWindow = new(name: "newWindow", symbol: "macwindow.badge.plus",
        isTrailing: false, title: _ => MenuLabel.OpenLinkInNewWindow.Plain(),
        offers: subject => subject.Link is not null && subject.HasTab && subject.Space is not null && !subject.OpensLinksInTabs
            && subject.Platform == DevicePlatform.Desktop && !subject.IsPrivate,
        perform: (subject, turn) => turn.Request(new OpenLinkInOwnWindow(subject.Space!.Space.Id, subject.Link!)));

    #endregion
}
