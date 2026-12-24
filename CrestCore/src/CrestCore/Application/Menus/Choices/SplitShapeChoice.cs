using CrestCore.Application;

namespace CrestCore.Contracts;

/// Lays the split `GroupId`'s cards out in the arrangement named `Arrangement`,
/// keeping their order, from the split menu's Arrange submenu.
public sealed record SplitShapeChoice(Guid WorkspaceId, Guid SpaceId, Guid GroupId, string Arrangement) : MenuChoice {
    #region Actions - Menus

    /// The row that arranges `subject`'s split as `arrangement` says, checked
    /// while the split shows that shape.
    internal static MenuRow Row(SplitGroupMenuSubject subject, SplitArrangement arrangement) {
        var choice = new SplitShapeChoice(subject.WorkspaceId, subject.SpaceId, subject.GroupId, arrangement.Name);
        var kept = subject.Scope.Space.SplitGroups.FirstOrDefault(group => group.Id == subject.GroupId)?.Shape;
        return new MenuToggleRow(arrangement.Label.Plain(), new SymbolMenuIcon(arrangement.Symbol), choice,
            IsChecked: SplitArrangement.Shown(kept, subject.Members.Count) == arrangement.Shape,
            IsEnabled: subject.Scope.Allows(choice.Arranging(arrangement)));
    }

    #endregion

    #region Actions - Choosing

    internal override void Perform(CommandTurn turn) {
        if (SplitArrangement.Named(Arrangement) is not { } arrangement
            || SplitGroupMenuSubject.Of(turn.App, WorkspaceId, turn.WindowId, SpaceId, GroupId) is not { } subject
            || arrangement.Shape.LeafCount != subject.Members.Count) {
            return;
        }
        turn.TryCommit(Arranging(arrangement), announces: false);
    }

    private ArrangeSplit Arranging(SplitArrangement arrangement) =>
        new(WorkspaceId, SpaceId, GroupId, arrangement.Shape, TabId: null, MemberIndex: null);

    #endregion
}
