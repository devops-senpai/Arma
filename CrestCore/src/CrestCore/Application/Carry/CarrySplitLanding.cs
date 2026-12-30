using CrestCore.Contracts;

namespace CrestCore.Application;

/// Where a lift lands among the cards the page shows: on one side of a card,
/// outside the whole split on one of its sides, where it takes the full
/// height or width, or, for a card of the split lifted alone, onto the middle
/// of another, whose place in the member order it takes. Resolved from the
/// pointer and the cards' frames alone, as `BrowserSplitDropLanding` resolves
/// a card carried within the page, so the two aim alike. A landing resolves
/// to what the session takes: a member index, the slot among the other
/// members, and the `SplitShape` the cards tile in once the card is there.
internal abstract record CarrySplitLanding {
    #region Static Variables

    /// How far inside the cards' outer edge a pointer still lands outside the
    /// whole split rather than beside the card under it.
    internal const double OuterBand = 36;

    /// The share of a card, from each edge, that still lands beside it. The
    /// middle that is left takes a card of the split onto it.
    internal const double SwapInset = 0.3;

    #endregion

    #region Abstract Methods

    /// Where a card landing here sits in `shape`, the shape of the measured
    /// cards: its member index, and the shape it makes.
    internal abstract (int MemberIndex, SplitShape Shape) Landed(SplitShape shape);

    #endregion

    #region Actions - Aiming

    /// The member index and shape a tab dropped at `point` gives the split
    /// whose cards stand at `frames`, a lone card included. The cards' order
    /// and shape are read from the frames themselves, which is how they tile
    /// on screen. Null with no cards to measure.
    internal static (int MemberIndex, SplitShape Shape)? Joining(CarryPoint point, IReadOnlyList<LayoutFrame> frames) {
        List<LayoutFrame> measured = [.. frames.Where(frame => !frame.IsEmpty)];
        if (measured.Count == 0) return null;
        var (shape, order) = Tiling(measured);
        List<LayoutFrame> ordered = [.. order.Select(index => measured[index])];
        return Aimed(point, ordered, landsOnto: false)?.Landed(shape);
    }

    /// The card a split member lifted from the sidebar, `member`, swaps with
    /// when it is let go at `point` onto the middle of another of `cards`,
    /// by tab; null anywhere else, where it lands beside a card as any tab
    /// does, and for a tab whose own card is not among them.
    internal static Guid? Swapping(Guid member, CarryPoint point, IReadOnlyList<CarryCard> cards) {
        if (cards.All(card => card.TabId != member)) return null;
        List<CarryCard> others = [.. cards.Where(card => card.TabId is not null && card.TabId != member && !card.Frame.IsEmpty)];
        if (others.Count == 0) return null;
        return Aimed(point, [.. others.Select(card => card.Frame)], landsOnto: true) is Onto onto ? others[onto.Index].TabId : null;
    }

    /// The landing the pointer aims at among `frames`, in reading order:
    /// outside the split within `OuterBand` of its edge; onto the card the
    /// pointer is in the middle of, when `landsOnto`; else on the nearest
    /// side of the card under the pointer, or of the nearest card.
    internal static CarrySplitLanding? Aimed(CarryPoint point, IReadOnlyList<LayoutFrame> frames, bool landsOnto) {
        if (frames.Count == 0) return null;
        var bounds = frames.Aggregate(Union);
        if ((frames.Count > 1 || landsOnto) && OuterSide(point, bounds) is { } outside) return new Outside(outside);
        int nearest = 0;
        double least = double.PositiveInfinity;
        for (int index = 0; index < frames.Count; index++) {
            double distance = Distance(point, frames[index]);
            if (distance >= least) continue;
            least = distance;
            nearest = index;
        }
        var frame = frames[nearest];
        if (landsOnto && Middle(frame).Contains(point.X, point.Y)) return new Onto(nearest);
        return new Beside(nearest, NearestSide(point, frame));
    }

    #endregion

    #region Actions - Reading

    /// The shape the cards at `frames` tile in, and their indices in reading
    /// order: cut across wherever no card straddles the cut, columns first.
    /// Cards caught between two layouts, which no cut separates, read as the
    /// row of columns the split view lays out.
    internal static (SplitShape Shape, IReadOnlyList<int> Order) Tiling(IReadOnlyList<LayoutFrame> frames) {
        List<List<int>> Runs(IReadOnlyList<int> cards, SplitAxis axis) {
            (double Start, double End) Span(int card) =>
                axis == SplitAxis.Horizontal ? (frames[card].X, frames[card].MaxX) : (frames[card].Y, frames[card].MaxY);
            List<List<int>> runs = [];
            double end = double.NegativeInfinity;
            foreach (int card in cards.OrderBy(card => Span(card).Start)) {
                var (start, finish) = Span(card);
                if (runs.Count == 0 || start >= end - 0.5) {
                    runs.Add([card]);
                    end = finish;
                } else {
                    runs[^1].Add(card);
                    end = Math.Max(end, finish);
                }
            }
            return runs;
        }
        (SplitShape Shape, IReadOnlyList<int> Order) Tile(IReadOnlyList<int> cards) {
            if (cards.Count <= 1) return (SplitShape.Leaf, cards);
            foreach (var axis in new[] { SplitAxis.Horizontal, SplitAxis.Vertical }) {
                var parts = Runs(cards, axis);
                if (parts.Count <= 1) continue;
                List<(SplitShape Shape, IReadOnlyList<int> Order)> tiled = [.. parts.Select(Tile)];
                return (SplitShape.Along(axis, tiled.Select(part => part.Shape)).Normalized(),
                    [.. tiled.SelectMany(part => part.Order)]);
            }
            List<int> columns = [.. cards.OrderBy(card => frames[card].X)];
            return (SplitShape.Columns(columns.Count), columns);
        }
        return Tile([.. Enumerable.Range(0, frames.Count)]);
    }

    /// The side of `bounds` the point is within `OuterBand` of, nearest
    /// first, or null for a point well inside or well outside them.
    private static SplitSide? OuterSide(CarryPoint point, LayoutFrame bounds) {
        var reach = new LayoutFrame(bounds.X - OuterBand, bounds.Y - OuterBand, bounds.Width + (2 * OuterBand), bounds.Height + (2 * OuterBand));
        if (!reach.Contains(point.X, point.Y)) return null;
        (SplitSide Side, double Distance)[] distances = [
            (SplitSide.Leading, point.X - bounds.X), (SplitSide.Trailing, bounds.MaxX - point.X),
            (SplitSide.Above, point.Y - bounds.Y), (SplitSide.Below, bounds.MaxY - point.Y),
        ];
        var nearest = distances.MinBy(candidate => candidate.Distance);
        return nearest.Distance <= OuterBand ? nearest.Side : null;
    }

    /// The side of `frame` the point is nearest, measured as a share of the
    /// frame on each axis, so a wide card is not all left and right.
    private static SplitSide NearestSide(CarryPoint point, LayoutFrame frame) {
        double width = Math.Max(frame.Width, 1);
        double height = Math.Max(frame.Height, 1);
        (SplitSide Side, double Distance)[] distances = [
            (SplitSide.Leading, (point.X - frame.X) / width), (SplitSide.Trailing, (frame.MaxX - point.X) / width),
            (SplitSide.Above, (point.Y - frame.Y) / height), (SplitSide.Below, (frame.MaxY - point.Y) / height),
        ];
        return distances.MinBy(candidate => candidate.Distance).Side;
    }

    /// The middle of `frame`, inside `SwapInset` of each edge.
    private static LayoutFrame Middle(LayoutFrame frame) =>
        new(frame.X + (frame.Width * SwapInset), frame.Y + (frame.Height * SwapInset),
            frame.Width * (1 - (2 * SwapInset)), frame.Height * (1 - (2 * SwapInset)));

    private static double Distance(CarryPoint point, LayoutFrame frame) {
        double dx = Math.Max(Math.Max(frame.X - point.X, 0), point.X - frame.MaxX);
        double dy = Math.Max(Math.Max(frame.Y - point.Y, 0), point.Y - frame.MaxY);
        return (dx * dx) + (dy * dy);
    }

    private static LayoutFrame Union(LayoutFrame first, LayoutFrame second) {
        double x = Math.Min(first.X, second.X);
        double y = Math.Min(first.Y, second.Y);
        return new(x, y, Math.Max(first.MaxX, second.MaxX) - x, Math.Max(first.MaxY, second.MaxY) - y);
    }

    #endregion

    #region Types

    /// Beside the card at `Index` among the measured frames, on `Side` of it.
    internal sealed record Beside(int Index, SplitSide Side) : CarrySplitLanding {
        internal override (int MemberIndex, SplitShape Shape) Landed(SplitShape shape) =>
            (Side.IsAfter ? Index + 1 : Index, shape.Inserting(Index, Side));
    }

    /// Outside the whole split, on `Side` of it.
    internal sealed record Outside(SplitSide Side) : CarrySplitLanding {
        internal override (int MemberIndex, SplitShape Shape) Landed(SplitShape shape) =>
            (Side.IsAfter ? shape.LeafCount : 0, shape.InsertingOutside(Side));
    }

    /// Onto the middle of the card at `Index`, for a card of the split.
    internal sealed record Onto(int Index) : CarrySplitLanding {
        internal override (int MemberIndex, SplitShape Shape) Landed(SplitShape shape) => (Index, shape);
    }

    #endregion
}
