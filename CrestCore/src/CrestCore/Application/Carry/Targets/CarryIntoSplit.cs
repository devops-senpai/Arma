namespace CrestCore.Contracts;

#region Types

/// Two cards of a split a drop trades: the member lifted from the sidebar,
/// and the card it is let go over the middle of.
public sealed record CarryCardSwap(Guid Lifted, Guid Other);

#endregion

/// A landing among the cards the page shows for the Space `SpaceId`, as the
/// `Index`th card, tiling them in `Tiling` where Arma's tiling gives the
/// split one; or, for a card of the split lifted alone and let go over the
/// middle of another, `Swap`, which trades the two.
public sealed record CarryIntoSplit(Guid SpaceId, int Index, SplitShape? Tiling = null, CarryCardSwap? Swap = null) : CarryTarget {
    #region Variables

    internal override CarryIntoSplit? SplitInsertion => this;

    #endregion

    #region Actions - Landing

    /// A swap trades two cards on show, which the session checks as it
    /// commits; a join is offered as the lift's drop targets say.
    internal override bool IsOffered(CarryLift lift) => Swap is not null || lift.Targets.Split is not null;

    internal override Rejection? Refusal(CarryLift lift, Func<SidebarLandingPlace, Rejection?> check) =>
        Swap is null ? lift.Targets.Split?.Refusal : null;

    internal override CarryShape? Shape(CarryShape? resting) => CarryShape.Card;

    /// As the card beside the tab the page shows, which the cards on show
    /// belong to, while they show the lift's own Space; or the card the lift
    /// trades places with.
    internal override SidebarLandingPlace? Place(CarryLift lift) {
        if (SpaceId != lift.SpaceId) return null;
        if (Swap is { } swap) return new SidebarSplitCard(swap.Other);
        return lift.Targets.Split is { } split ? new SidebarSplitSlot(split.TabId, Index, Tiling) : null;
    }

    #endregion
}
