import XCTest
@testable import MergevaleCore

final class BoardTests: XCTestCase {
    func testNewBoardIsSevenByNineAndEmpty() {
        let board = Board()
        XCTAssertEqual(board.cells.count, 63)
        XCTAssertEqual(board.emptyCount, 63)
        XCTAssertEqual(Board.allCoords.count, 63)
        XCTAssertEqual(Board.allCoords.first, Coord(0, 0))
        XCTAssertEqual(Board.allCoords.last, Coord(6, 8))
    }

    func testContainsEdges() {
        XCTAssertTrue(Board.contains(Coord(0, 0)))
        XCTAssertTrue(Board.contains(Coord(6, 8)))
        XCTAssertFalse(Board.contains(Coord(-1, 0)))
        XCTAssertFalse(Board.contains(Coord(7, 0)))
        XCTAssertFalse(Board.contains(Coord(0, 9)))
    }

    func testSubscriptSetsAndClears() {
        var board = Board()
        let twig = Item(chain: .lumber, tier: 1)
        board[Coord(3, 4)] = .item(twig)
        XCTAssertEqual(board[Coord(3, 4)], .item(twig))
        XCTAssertEqual(board.emptyCount, 62)
        board[Coord(3, 4)] = nil
        XCTAssertNil(board[Coord(3, 4)])
    }

    func testNearestEmptyPrefersSmallestRowThenColumnOnTies() {
        var board = Board()
        board[Coord(3, 4)] = .generator(Generator(chain: .lumber))
        // All eight neighbors are at distance 1. The first in row order is (2, 3).
        XCTAssertEqual(board.nearestEmpty(to: Coord(3, 4)), Coord(2, 3))
    }

    func testNearestEmptySkipsFilledCells() {
        var board = Board()
        let pebble = Item(chain: .stone, tier: 1)
        board[Coord(3, 4)] = .generator(Generator(chain: .stone))
        for c in [Coord(2, 3), Coord(3, 3), Coord(4, 3), Coord(2, 4)] {
            board[c] = .item(pebble)
        }
        XCTAssertEqual(board.nearestEmpty(to: Coord(3, 4)), Coord(4, 4))
    }

    func testNearestEmptyGoesFurtherWhenTheRingIsFull() {
        var board = Board()
        let twig = Item(chain: .lumber, tier: 1)
        board[Coord(0, 0)] = .generator(Generator(chain: .lumber))
        board[Coord(1, 0)] = .item(twig)
        board[Coord(0, 1)] = .item(twig)
        board[Coord(1, 1)] = .item(twig)
        // Distance 2 cells in row order: (2, 0) comes first.
        XCTAssertEqual(board.nearestEmpty(to: Coord(0, 0)), Coord(2, 0))
    }

    func testNearestEmptyIsNilOnAFullBoard() {
        var board = Board()
        for c in Board.allCoords {
            board[c] = .item(Item(chain: .lumber, tier: 1))
        }
        XCTAssertEqual(board.emptyCount, 0)
        XCTAssertNil(board.nearestEmpty(to: Coord(3, 4)))
    }
}
