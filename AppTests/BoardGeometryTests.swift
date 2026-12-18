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
