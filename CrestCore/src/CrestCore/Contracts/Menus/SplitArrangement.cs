namespace CrestCore.Contracts;

/// A ready-made shape a split's cards may tile in, as the split menu's Arrange
/// submenu offers them for as many cards as the split holds. The core's menu
/// icons are symbols, so each row wears the symbol nearest its shape.
public sealed class SplitArrangement {
    #region Static Variables

    private static readonly SplitShape Leaf = SplitShape.Leaf;

    public static readonly SplitArrangement SideBySide = new(name: "sideBySide", MenuLabel.SideBySide, "rectangle.split.2x1", SplitShape.Columns(2));
    public static readonly SplitArrangement Stacked = new(name: "stacked", MenuLabel.Stacked, "rectangle.split.1x2", Rows(2));
    public static readonly SplitArrangement ThreeAcross = new(name: "threeAcross", MenuLabel.ThreeAcross, "rectangle.split.3x1", SplitShape.Columns(3));
    public static readonly SplitArrangement ThreeStacked = new(name: "threeStacked", MenuLabel.ThreeStacked, "rectangle.grid.1x2", Rows(3));
    public static readonly SplitArrangement OneLeftTwoStackedRight = new(name: "oneLeftTwoStackedRight", MenuLabel.OneLeftTwoStackedRight, "rectangle.3.group",
        SplitShape.Along(SplitAxis.Horizontal, [Leaf, Rows(2)]));
    public static readonly SplitArrangement TwoStackedLeftOneRight = new(name: "twoStackedLeftOneRight", MenuLabel.TwoStackedLeftOneRight, "rectangle.3.group",
        SplitShape.Along(SplitAxis.Horizontal, [Rows(2), Leaf]));
    public static readonly SplitArrangement OneAboveTwoBelow = new(name: "oneAboveTwoBelow", MenuLabel.OneAboveTwoBelow, "rectangle.3.group",
        SplitShape.Along(SplitAxis.Vertical, [Leaf, SplitShape.Columns(2)]));
    public static readonly SplitArrangement TwoAboveOneBelow = new(name: "twoAboveOneBelow", MenuLabel.TwoAboveOneBelow, "rectangle.3.group",
        SplitShape.Along(SplitAxis.Vertical, [SplitShape.Columns(2), Leaf]));
    public static readonly SplitArrangement FourAcross = new(name: "fourAcross", MenuLabel.FourAcross, "rectangle.grid.3x2", SplitShape.Columns(4));
    public static readonly SplitArrangement FourStacked = new(name: "fourStacked", MenuLabel.FourStacked, "rectangle.grid.1x2", Rows(4));
    public static readonly SplitArrangement Grid = new(name: "grid", MenuLabel.Grid, "rectangle.split.2x2",
        SplitShape.Along(SplitAxis.Vertical, [SplitShape.Columns(2), SplitShape.Columns(2)]));
    public static readonly SplitArrangement OneLeftThreeStackedRight = new(name: "oneLeftThreeStackedRight", MenuLabel.OneLeftThreeStackedRight, "rectangle.3.group",
        SplitShape.Along(SplitAxis.Horizontal, [Leaf, Rows(3)]));
    public static readonly SplitArrangement ThreeStackedLeftOneRight = new(name: "threeStackedLeftOneRight", MenuLabel.ThreeStackedLeftOneRight, "rectangle.3.group",
        SplitShape.Along(SplitAxis.Horizontal, [Rows(3), Leaf]));
    public static readonly SplitArrangement OneAboveThreeBelow = new(name: "oneAboveThreeBelow", MenuLabel.OneAboveThreeBelow, "rectangle.3.group",
        SplitShape.Along(SplitAxis.Vertical, [Leaf, SplitShape.Columns(3)]));
    public static readonly SplitArrangement ThreeAboveOneBelow = new(name: "threeAboveOneBelow", MenuLabel.ThreeAboveOneBelow, "rectangle.3.group",
        SplitShape.Along(SplitAxis.Vertical, [SplitShape.Columns(3), Leaf]));
    public static readonly SplitArrangement TwoStackedLeftTwoAcrossRight = new(name: "twoStackedLeftTwoAcrossRight", MenuLabel.TwoStackedLeftTwoAcrossRight, "rectangle.3.group",
        SplitShape.Along(SplitAxis.Horizontal, [Rows(2), Leaf, Leaf]));
    public static readonly SplitArrangement TwoAcrossLeftTwoStackedRight = new(name: "twoAcrossLeftTwoStackedRight", MenuLabel.TwoAcrossLeftTwoStackedRight, "rectangle.3.group",
        SplitShape.Along(SplitAxis.Horizontal, [Leaf, Leaf, Rows(2)]));

    /// Every arrangement, for two, three and four cards, in the order the
    /// menu lists them.
    public static IReadOnlyList<SplitArrangement> All { get; } = [
        SideBySide, Stacked, ThreeAcross, ThreeStacked, OneLeftTwoStackedRight, TwoStackedLeftOneRight, OneAboveTwoBelow,
        TwoAboveOneBelow, FourAcross, FourStacked, Grid, OneLeftThreeStackedRight, ThreeStackedLeftOneRight, OneAboveThreeBelow,
        ThreeAboveOneBelow, TwoStackedLeftTwoAcrossRight, TwoAcrossLeftTwoStackedRight
    ];

    #endregion

    #region Variables

    /// The arrangement's stable name, which a chosen row travels as.
    public string Name { get; }

    /// What the menu calls the arrangement.
    public MenuLabel Label { get; }

    /// The SF Symbol beside the row, nearest to how the cards tile.
    public string Symbol { get; }

    /// How the cards tile.
    internal SplitShape Shape { get; }

    #endregion

    #region Constructors

    private SplitArrangement(string name, MenuLabel label, string symbol, SplitShape shape) {
        Name = name;
        Label = label;
        Symbol = symbol;
        Shape = shape;
    }

    #endregion

    #region Actions - Lookup

    public static SplitArrangement? Named(string? name) => All.FirstOrDefault(arrangement => arrangement.Name == name);

    /// The arrangements for a split of `count` cards.
    public static IEnumerable<SplitArrangement> For(int count) => All.Where(arrangement => arrangement.Shape.LeafCount == count);

    /// The shape a split of `count` cards shows: `kept` while its leaves count
    /// the cards, else a row of columns.
    public static SplitShape Shown(SplitShape? kept, int count) =>
        kept is { } shape && shape.LeafCount == count ? shape : SplitShape.Columns(count);

    private static SplitShape Rows(int count) => SplitShape.Along(SplitAxis.Vertical, Enumerable.Repeat(Leaf, count));

    #endregion
}
