using CrestCore.Application;
using CrestCore.Domain;

namespace CrestCore.Contracts;

/// What a person chose for a split: its name, icon, tint, whether the sidebar
/// collapses it under its header, whether a sidebar that can show splits in one
/// row shows this one so, or as the device's Compact Splits says while no one
/// chose, and whether a bar collapses it to its tabs' icons,
/// each with the time it last changed so devices merge the fields independently,
/// and the <see cref="Shape"/> its cards tile in, over the order the members keep.
/// Membership stays on the tabs, whose <see cref="TabState.SplitGroupId"/> names
/// this group.
public sealed record SplitGroupState(
    Guid Id,
    string? CustomTitle = null,
    DateTimeOffset? TitleModifiedAt = null,
    string? CustomIconSymbol = null,
    DateTimeOffset? IconModifiedAt = null,
    BrandColor? Tint = null,
    DateTimeOffset? TintModifiedAt = null,
    bool IsCollapsed = false,
    DateTimeOffset? CollapseModifiedAt = null,
    bool? IsCompact = null,
    DateTimeOffset? CompactModifiedAt = null,
    bool IsCollapsedToIcons = false,
    DateTimeOffset? IconCollapseModifiedAt = null,
    SplitShape? Shape = null,
    DateTimeOffset? ShapeModifiedAt = null) {
    #region Static Variables

    /// The fewest tabs a split holds, and the fewest of one split a sidebar or
    /// a window shows as a split. A shorter run keeps its membership, so a
    /// staggered sync can bring the rest, and shows as plain tabs until it does.
    public const int MinimumMembers = 2;

    /// The most tabs a split holds.
    public const int MaximumMembers = 4;

    #endregion

    #region Variables

    /// The title a split shows while no one has named it.
    [Localized]
    public string DefaultTitle => "Split View";

    public string DefaultTitleComment => "The title of a split view no one has named.";

    /// The title a person gave the split, trimmed, or null for a split that shows
    /// <see cref="DefaultTitle"/>. A blank title, however it arrived, is none.
    [Resolved]
    public string? DisplayTitle => string.IsNullOrWhiteSpace(CustomTitle) ? null : CustomTitle.Trim();

    /// The emoji the split shows as its icon, or null when it shows none.
    [Resolved]
    public string? DisplayEmojiIcon => EmojiIcon.Parse(CustomIconSymbol)?.Emoji;

    #endregion

    #region Actions - Shape

    /// The record with `shape` chosen at `now`; one row of columns is kept as
    /// no shape at all.
    internal SplitGroupState WithShape(SplitShape? shape, DateTimeOffset now) {
        var chosen = shape is null || shape.IsColumns ? null : shape.Normalized();
        return Equals(chosen, Shape) ? this : this with { Shape = chosen, ShapeModifiedAt = BrowserEditTimestamp.Normalize(now) };
    }

    /// How many children the branch a window keeps shares for as `branchId`
    /// lays out for a run of `members` cards: as the shape lays them out when
    /// its leaves count them, else as one row of columns under the split's
    /// own id. Zero for no such branch.
    internal int RenderedChildren(Guid branchId, int members) =>
        Shape is { } shape && shape.LeafCount == members ? shape.ChildCount(Id, branchId) ?? 0 : branchId == Id ? members : 0;

    #endregion

    #region Actions - Repair

    /// One metadata record per split. Repeated records merge field by field, the
    /// later clock winning; the chosen icon stays opaque to the core.
    internal static IReadOnlyList<SplitGroupState> Merged(IReadOnlyList<SplitGroupState> source) {
        var groups = new List<SplitGroupState>();
        foreach (var group in source) {
            var normalized = group with {
                CustomTitle = string.IsNullOrWhiteSpace(group.CustomTitle) ? null : group.CustomTitle.Trim(),
                TitleModifiedAt = Normalized(group.TitleModifiedAt),
                IconModifiedAt = Normalized(group.IconModifiedAt),
                TintModifiedAt = Normalized(group.TintModifiedAt),
                CollapseModifiedAt = Normalized(group.CollapseModifiedAt),
                CompactModifiedAt = Normalized(group.CompactModifiedAt),
                IconCollapseModifiedAt = Normalized(group.IconCollapseModifiedAt),
                ShapeModifiedAt = Normalized(group.ShapeModifiedAt)
            };
            int index = groups.FindIndex(candidate => candidate.Id == group.Id);
            if (index < 0) { groups.Add(normalized); continue; }
            var previous = groups[index];
            if (PreviousWins(previous.TitleModifiedAt, normalized.TitleModifiedAt))
                normalized = normalized with { CustomTitle = previous.CustomTitle, TitleModifiedAt = previous.TitleModifiedAt };
            if (PreviousWins(previous.IconModifiedAt, normalized.IconModifiedAt))
                normalized = normalized with { CustomIconSymbol = previous.CustomIconSymbol, IconModifiedAt = previous.IconModifiedAt };
            if (PreviousWins(previous.TintModifiedAt, normalized.TintModifiedAt))
                normalized = normalized with { Tint = previous.Tint, TintModifiedAt = previous.TintModifiedAt };
            if (PreviousWins(previous.CollapseModifiedAt, normalized.CollapseModifiedAt))
                normalized = normalized with { IsCollapsed = previous.IsCollapsed, CollapseModifiedAt = previous.CollapseModifiedAt };
            if (PreviousWins(previous.CompactModifiedAt, normalized.CompactModifiedAt))
                normalized = normalized with { IsCompact = previous.IsCompact, CompactModifiedAt = previous.CompactModifiedAt };
            if (PreviousWins(previous.IconCollapseModifiedAt, normalized.IconCollapseModifiedAt))
                normalized = normalized with {
                    IsCollapsedToIcons = previous.IsCollapsedToIcons,
                    IconCollapseModifiedAt = previous.IconCollapseModifiedAt
                };
            if (PreviousWins(previous.ShapeModifiedAt, normalized.ShapeModifiedAt))
                normalized = normalized with { Shape = previous.Shape, ShapeModifiedAt = previous.ShapeModifiedAt };
            groups[index] = normalized;
        }
        return [.. groups];
    }

    private static DateTimeOffset? Normalized(DateTimeOffset? clock) => clock is { } value ? BrowserEditTimestamp.Normalize(value) : null;

    /// Whether an earlier record's field wins over a repeated record's.
    private static bool PreviousWins(DateTimeOffset? previous, DateTimeOffset? current) =>
        SyncRecordStamp.Later(current is { } value ? StoredSessionCodec.Seconds(value) : null,
            previous is { } earlier ? StoredSessionCodec.Seconds(earlier) : null) == 1;

    #endregion
}
