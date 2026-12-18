import MergevaleCore
import SwiftUI

/// Where the board's cells sit, as pure math the board view and the tests share. The flights and pops of phase 5 (spec
/// section 4.1) need the center of any cell, so the math lives here instead of inside `BoardView`. Cells are squares of
/// `side` points with `gap` points between them, laid out from the top left of the "board" coordinate space.
enum BoardGeometry {
    /// Space between two cells, in points.
    static let gap: CGFloat = 6

    /// The largest whole point square cell for which all 7 by 9 cells and their gaps fit both the width and the height of
    /// `size`, and never less than 1. `size` is the room for the grid alone: the banner and the tray padding are already
    /// taken off.
    static func side(for size: CGSize) -> CGFloat {
        let byWidth = (size.width - gap * CGFloat(Board.width - 1)) / CGFloat(Board.width)
        let byHeight = (size.height - gap * CGFloat(Board.height - 1)) / CGFloat(Board.height)
        return max(1, floor(min(byWidth, byHeight)))
    }

    /// The center of cell `c` in board space.
    static func center(_ c: Coord, side: CGFloat) -> CGPoint {
        CGPoint(x: middle(of: c.x, side: side), y: middle(of: c.y, side: side))
    }

    /// The cell under a point in board space. Nil outside the board or in the gap between two cells. A point exactly on a
    /// cell's far edge still counts as that cell.
    static func coord(at point: CGPoint, side: CGFloat) -> Coord? {
        guard let x = index(at: point.x, side: side), let y = index(at: point.y, side: side) else { return nil }
        let c = Coord(x, y)
        return Board.contains(c) ? c : nil
    }

    /// The middle of column or row `index`, measured from the board's top left.
    private static func middle(of index: Int, side: CGFloat) -> CGFloat {
        CGFloat(index) * (side + gap) + side / 2
    }

    /// The column or row under one coordinate, nil when it falls in a gap or before the board.
    private static func index(at value: CGFloat, side: CGFloat) -> Int? {
        guard value >= 0 else { return nil }
        let step = side + gap
        let i = Int(floor(value / step))
        return value - CGFloat(i) * step <= side ? i : nil
    }
}
