using CrestCore.Application;

namespace CrestCore.Contracts;

/// The middle of the card that shows `TabId`, another member of the lift's
/// split, which Arma's tiling swaps the lift with.
public sealed record SidebarSplitCard(Guid TabId) : SidebarLandingPlace {
    #region Actions - Dropping

    internal override SidebarDrop Drop(PlaceSidebarLift placement, NativeSessionAuthority workspace, SessionTurn turn) =>
        new DropOntoSplitCard(placement.WorkspaceId, placement.WindowId, placement.SpaceId, placement.Selection, TabId);

    #endregion
}
