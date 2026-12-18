### Task 10: BoardGeometry, the board's cell math in one testable place

The flights and pops of Task 11 need the center of any cell, but today the cell side, the gap, the centers and the drop cell lookup are private to `BoardView` (lines 17 and 95 to 124). This task moves them, unchanged, into `enum BoardGeometry` (contract) and points `BoardView` at it. Nothing on screen changes.

**Files:**
- Create: `App/Views/BoardGeometry.swift`
- Modify: `App/Views/BoardView.swift` (line 17 `gap`; line 25 the side; line 79 the drop cell; lines 91 to 124 the position and the private math)
- Test: `AppTests/BoardGeometryTests.swift` (new)

- [ ] **Step 1: Write the failing test**

Create `AppTests/BoardGeometryTests.swift`:

```swift
import MergevaleCore
import XCTest
@testable import Mergevale

/// The board's cell math, moved out of `BoardView` unchanged so the phase 5 flights and pops can find any cell's center
/// (spec section 4.1). A 46 point side is what a 361 point wide grid gets.
@MainActor
final class BoardGeometryTests: XCTestCase {
    func testTheCellSideIsTheLargestWholeSquareThatFitsTheWidth() {
        // (361 - 6 gaps of 6) / 7 = 46.4, so 46; the height alone would allow 61.
        XCTAssertEqual(BoardGeometry.side(for: CGSize(width: 361, height: 600)), 46)
    }

    func testTheCellSideFollowsTheHeightWhenTheHeightIsTighter() {
        // (400 - 8 gaps of 6) / 9 = 39.1, so 39; the width alone would allow 52.
        XCTAssertEqual(BoardGeometry.side(for: CGSize(width: 400, height: 400)), 39)
    }

    func testTheCellSideIsNeverLessThanOnePoint() {
        XCTAssertEqual(BoardGeometry.side(for: CGSize(width: 10, height: 10)), 1)
    }

    func testCellCentersStepByTheSideAndTheGap() {
        XCTAssertEqual(BoardGeometry.center(Coord(0, 0), side: 46), CGPoint(x: 23, y: 23))
        XCTAssertEqual(BoardGeometry.center(Coord(1, 2), side: 46), CGPoint(x: 75, y: 127))
        XCTAssertEqual(BoardGeometry.center(Coord(6, 8), side: 46), CGPoint(x: 335, y: 439))
    }

    func testAPointInsideACellGivesThatCell() {
        XCTAssertEqual(BoardGeometry.coord(at: CGPoint(x: 53, y: 149), side: 46), Coord(1, 2))
        XCTAssertEqual(BoardGeometry.coord(at: CGPoint(x: 0, y: 0), side: 46), Coord(0, 0))
        XCTAssertEqual(BoardGeometry.coord(at: CGPoint(x: 46, y: 46), side: 46), Coord(0, 0), "the far edge still counts")
    }

    func testEveryCellCenterGivesBackItsCell() {
        for c in Board.allCoords {
            XCTAssertEqual(BoardGeometry.coord(at: BoardGeometry.center(c, side: 46), side: 46), c)
        }
    }

    func testAPointInTheGapBetweenTwoCellsGivesNoCell() {
        XCTAssertNil(BoardGeometry.coord(at: CGPoint(x: 46.5, y: 23), side: 46), "just past the far edge of column 0")
        XCTAssertNil(BoardGeometry.coord(at: CGPoint(x: 49, y: 23), side: 46), "between columns 0 and 1")
        XCTAssertNil(BoardGeometry.coord(at: CGPoint(x: 23, y: 101), side: 46), "between rows 1 and 2")
    }

    func testAPointOutsideTheBoardGivesNoCell() {
        XCTAssertNil(BoardGeometry.coord(at: CGPoint(x: -1, y: 23), side: 46))
        XCTAssertNil(BoardGeometry.coord(at: CGPoint(x: 23, y: -0.5), side: 46))
        XCTAssertNil(BoardGeometry.coord(at: CGPoint(x: 370, y: 23), side: 46), "where an eighth column would be")
        XCTAssertNil(BoardGeometry.coord(at: CGPoint(x: 23, y: 480), side: 46), "where a tenth row would be")
    }
}
```

- [ ] **Step 2: Run it and see it fail**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/BoardGeometryTests 2>&1 | tail -30
```

Expected: the test target does not build. The tail lists `Cannot find 'BoardGeometry' in scope` once per use, then `Testing cancelled because the build failed.`, `** TEST FAILED **` and `The following build commands failed:` naming `BoardGeometryTests.swift`.

- [ ] **Step 3: Write BoardGeometry**

Create `App/Views/BoardGeometry.swift`. The math is the same as `BoardView`'s private `cellSide(for:)`, `center(_:_:)`, `coord(at:side:)` and `index(at:side:)`, line for line:

```swift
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
```

- [ ] **Step 4: Run it and see it pass**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/BoardGeometryTests 2>&1 | tail -30
```

Expected: `Executed 8 tests, with 0 failures` and `** TEST SUCCEEDED **`.

- [ ] **Step 5: Point BoardView at BoardGeometry**

In `App/Views/BoardView.swift`, make four edits.

Replace (lines 16 to 18):

```swift
    @GestureState private var drag: DragInfo?
    private let gap: CGFloat = 6
    private let bannerGap: CGFloat = 8
```

with:

```swift
    @GestureState private var drag: DragInfo?
    private let bannerGap: CGFloat = 8
```

Replace (line 25):

```swift
            let side = cellSide(for: CGSize(
```

with:

```swift
            let side = BoardGeometry.side(for: CGSize(
```

Replace (line 79):

```swift
                        guard model.state.board[c] != nil, let target = coord(at: value.location, side: side) else { return }
```

with:

```swift
                        guard model.state.board[c] != nil,
                              let target = BoardGeometry.coord(at: value.location, side: side) else { return }
```

Replace everything from line 91 to the end of the file:

```swift
            .position(x: center(c.x, side), y: center(c.y, side))
            .zIndex(dragged ? 1 : 0)
    }

    /// The largest square cell that fits both the width and the height.
    private func cellSide(for size: CGSize) -> CGFloat {
        let byWidth = (size.width - gap * CGFloat(Board.width - 1)) / CGFloat(Board.width)
        let byHeight = (size.height - gap * CGFloat(Board.height - 1)) / CGFloat(Board.height)
        return max(1, floor(min(byWidth, byHeight)))
    }

    private func length(_ count: Int, _ side: CGFloat) -> CGFloat {
        CGFloat(count) * side + CGFloat(count - 1) * gap
    }

    private func center(_ index: Int, _ side: CGFloat) -> CGFloat {
        CGFloat(index) * (side + gap) + side / 2
    }

    /// The cell under a point in board space. Nil outside the board or in the gap between two cells.
    private func coord(at point: CGPoint, side: CGFloat) -> Coord? {
        guard let x = index(at: point.x, side: side), let y = index(at: point.y, side: side) else { return nil }
        let c = Coord(x, y)
        return Board.contains(c) ? c : nil
    }

    /// The column or row under one coordinate, nil when it falls in a gap or before the board.
    private func index(at value: CGFloat, side: CGFloat) -> Int? {
        guard value >= 0 else { return nil }
        let step = side + gap
        let i = Int(floor(value / step))
        return value - CGFloat(i) * step <= side ? i : nil
    }
}
```

with:

```swift
            .position(BoardGeometry.center(c, side: side))
            .zIndex(dragged ? 1 : 0)
    }

    /// The length of `count` cells of `side` points and the gaps between them.
    private func length(_ count: Int, _ side: CGFloat) -> CGFloat {
        CGFloat(count) * side + CGFloat(count - 1) * BoardGeometry.gap
    }
}
```

- [ ] **Step 6: Run the whole app suite**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test 2>&1 | tail -30
```

Expected: `** TEST SUCCEEDED **` with 0 failures; the count is the count after Task 9 plus the 8 new tests. The board looks the same: the same `side`, centers and drop cells as before, now from one place.

- [ ] **Step 7: Commit**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Views/BoardGeometry.swift App/Views/BoardView.swift AppTests/BoardGeometryTests.swift && git commit -m "App: board cell math moves into BoardGeometry" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

