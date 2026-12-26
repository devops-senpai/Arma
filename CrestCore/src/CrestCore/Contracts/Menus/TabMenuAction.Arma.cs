using CrestCore.Application;

namespace CrestCore.Contracts;

/// Arma's rows of a tab's menu: a window of the tab's own, and carrying the
/// tab's card with the pointer.
public sealed partial class TabMenuAction {
    #region Static Variables

    /// Moves the tab into a window of its own, on a surface whose window lets
    /// tabs go.
    public static readonly TabMenuAction OpenInNewWindow = Requesting(name: "openInNewWindow", MenuLabel.OpenInNewWindow,
        symbol: "macwindow.badge.plus", subject => new OpenTabInOwnWindow(subject.SpaceId, subject.Tab.Id),
        offers: subject => subject.Surface.OpensWindows);

    /// Picks the tab's card up to carry it with the pointer, on a surface that
    /// carries cards, while the window shows the card: the tab is in a split
    /// with the tab the window shows.
    public static readonly TabMenuAction MoveCard = Requesting(name: "moveCard", MenuLabel.MoveCard,
        symbol: "arrow.up.and.down.and.arrow.left.and.right", subject => new BeginCardCarry(subject.SpaceId, subject.Tab.Id),
        offers: subject => subject.Surface.CarriesCards && subject.Scope.Space.SplitRowContaining(subject.Tab.Id) is not null,
        enables: subject => subject.Scope.ShownTabId is { } shown
            && subject.Scope.Space.SplitRowContaining(subject.Tab.Id)?.Members.Contains(shown) == true);

    #endregion
}
