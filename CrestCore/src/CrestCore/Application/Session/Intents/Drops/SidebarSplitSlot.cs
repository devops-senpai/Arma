using CrestCore.Application;

namespace CrestCore.Contracts;

/// A measured slot `Index` among the cards the window shows for `TargetTabId`,
/// laid out as `Shape` when Arma's tiling gives the split one.
/// Refused with `SelectionChanged` when the window no longer shows `TargetTabId`
/// in the lift's Space.
public sealed record SidebarSplitSlot(Guid TargetTabId, int Index, SplitShape? Shape = null) : SidebarLandingPlace {
    #region Actions - Dropping

    internal override SidebarDrop Drop(PlaceSidebarLift placement, NativeSessionAuthority workspace, SessionTurn turn) {
        if (workspace.IssuingWindow(placement.WindowId) is not { } window
            || window.ShownSpaceId != placement.SpaceId
            || window.Tab(placement.SpaceId) != TargetTabId)
            throw new Rejected(new SelectionChanged());
        return new DropIntoSplit(placement.WorkspaceId, placement.WindowId, placement.SpaceId,
            placement.Selection, TargetTabId, Index, Shape);
    }

    #endregion
}
