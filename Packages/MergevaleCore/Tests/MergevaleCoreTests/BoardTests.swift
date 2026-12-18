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

    // MARK: The first mergeable pair (the idle nudge, phase 5 spec section 4.1)

    func testFirstMergeablePairOnANewGameIsTheTwoTwigs() {
        XCTAssertEqual(
            GameState.newGame().board.firstMergeablePair(),
            MergeablePair(first: Coord(2, 4), second: Coord(4, 4))
        )
    }

    func testFirstMergeablePairStartsFromTheEarliestCellInReadingOrder() {
        var board = Board()
        let twig = Item(chain: .lumber, tier: 1)
        let pebble = Item(chain: .stone, tier: 1)
        board[Coord(3, 2)] = .item(twig)
        board[Coord(4, 2)] = .item(twig)
        board[Coord(6, 1)] = .item(pebble)
        board[Coord(0, 5)] = .item(pebble)
        // The Pebble at (6, 1) comes first in reading order, so its pair wins over the two Twigs side by side.
        XCTAssertEqual(board.firstMergeablePair(), MergeablePair(first: Coord(6, 1), second: Coord(0, 5)))
    }

    func testFirstMergeablePairTakesTheFirstLaterPartnerInReadingOrder() {
        var board = Board()
        let clay = Item(chain: .roofing, tier: 1)
        board[Coord(1, 0)] = .item(clay)
        board[Coord(4, 6)] = .item(clay)
        board[Coord(2, 3)] = .item(clay)
        XCTAssertEqual(board.firstMergeablePair(), MergeablePair(first: Coord(1, 0), second: Coord(2, 3)))
    }

    func testFirstMergeablePairSkipsGenerators() {
        var board = Board()
        board[Coord(0, 0)] = .generator(Generator(chain: .lumber))
        board[Coord(1, 0)] = .generator(Generator(chain: .lumber))
        XCTAssertNil(board.firstMergeablePair())
    }

    func testFirstMergeablePairSkipsBreadBaskets() {
        var board = Board()
        board[Coord(0, 0)] = .basket(Basket(pieces: 2))
        board[Coord(1, 0)] = .basket(Basket(pieces: 2))
        XCTAssertNil(board.firstMergeablePair())
    }

    func testFirstMergeablePairSkipsTopTierPieces() {
        var board = Board()
        let wall = Item(chain: .lumber, tier: 6)
        let brick = Item(chain: .stone, tier: 3)
        board[Coord(0, 0)] = .item(wall)
        board[Coord(1, 0)] = .item(wall)
        XCTAssertNil(board.firstMergeablePair(), "two top tier pieces do not merge")
        board[Coord(5, 7)] = .item(brick)
        board[Coord(6, 8)] = .item(brick)
        XCTAssertEqual(board.firstMergeablePair(), MergeablePair(first: Coord(5, 7), second: Coord(6, 8)))
    }

    func testFirstMergeablePairIsNilWhenNoTwoPiecesMerge() {
        var board = Board()
        XCTAssertNil(board.firstMergeablePair(), "an empty board")
        board[Coord(3, 4)] = .item(Item(chain: .lumber, tier: 1))
        XCTAssertNil(board.firstMergeablePair(), "a lone Twig")
        board[Coord(4, 4)] = .item(Item(chain: .lumber, tier: 2))
        XCTAssertNil(board.firstMergeablePair(), "a Twig and a Plank are different tiers")
        board[Coord(5, 4)] = .item(Item(chain: .stone, tier: 1))
        XCTAssertNil(board.firstMergeablePair(), "a Twig and a Pebble are different chains")
    }

    func testFirstMergeablePairFindsAPairSplitFarApart() {
        var board = Board()
        let bud = Item(chain: .garden, tier: 1)
        board[Coord(0, 0)] = .item(bud)
        board[Coord(6, 8)] = .item(bud)
        XCTAssertEqual(board.firstMergeablePair(), MergeablePair(first: Coord(0, 0), second: Coord(6, 8)))
    }

    func testFirstMergeablePairSkipsALonePieceBeforeALaterPair() {
        var board = Board()
        let wheat = Item(chain: .bakery, tier: 1)
        let pebble = Item(chain: .stone, tier: 1)
        board[Coord(0, 0)] = .item(wheat)
        board[Coord(3, 3)] = .item(pebble)
        board[Coord(5, 7)] = .item(pebble)
        XCTAssertEqual(board.firstMergeablePair(), MergeablePair(first: Coord(3, 3), second: Coord(5, 7)))
    }
}
