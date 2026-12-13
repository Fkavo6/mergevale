import XCTest
@testable import MergevaleCore

final class GameStateTests: XCTestCase {
    private let a = Coord(1, 1)
    private let b = Coord(5, 6)

    private func state(_ pieces: [Coord: Occupant]) -> GameState {
        var board = Board()
        for (c, occupant) in pieces {
            board[c] = occupant
        }
        return GameState(board: board)
    }

    private func item(_ chain: ChainID, _ tier: Int) -> Occupant {
        .item(Item(chain: chain, tier: tier))
    }

    // MARK: Moves

    func testMoveIntoAnEmptyCell() {
        var game = state([a: item(.lumber, 2)])
        XCTAssertEqual(game.move(from: a, to: b), .moved(from: a, to: b))
        XCTAssertNil(game.board[a])
        XCTAssertEqual(game.board[b], item(.lumber, 2))
    }

    func testTwoEqualItemsMergeIntoTheTargetCell() {
        var game = state([a: item(.stone, 3), b: item(.stone, 3)])
        let result = game.move(from: a, to: b)
        XCTAssertEqual(result, .merged(into: b, item: Item(chain: .stone, tier: 4), isNewDiscovery: true))
        XCTAssertNil(game.board[a])
        XCTAssertEqual(game.board[b], item(.stone, 4))
        XCTAssertTrue(game.discovered.contains(Item(chain: .stone, tier: 4)))
    }

    func testSecondMergeOfTheSameItemIsNotANewDiscovery() {
        let c = Coord(0, 0)
        let d = Coord(0, 1)
        var game = state([a: item(.lumber, 1), b: item(.lumber, 1), c: item(.lumber, 1), d: item(.lumber, 1)])
        XCTAssertEqual(game.move(from: a, to: b), .merged(into: b, item: Item(chain: .lumber, tier: 2), isNewDiscovery: true))
        XCTAssertEqual(game.move(from: c, to: d), .merged(into: d, item: Item(chain: .lumber, tier: 2), isNewDiscovery: false))
    }

    func testDifferentTiersSwap() {
        var game = state([a: item(.lumber, 1), b: item(.lumber, 2)])
        XCTAssertEqual(game.move(from: a, to: b), .swapped(a, b))
        XCTAssertEqual(game.board[a], item(.lumber, 2))
        XCTAssertEqual(game.board[b], item(.lumber, 1))
    }

    func testDifferentChainsSwap() {
        var game = state([a: item(.lumber, 3), b: item(.stone, 3)])
        XCTAssertEqual(game.move(from: a, to: b), .swapped(a, b))
        XCTAssertEqual(game.board[a], item(.stone, 3))
        XCTAssertEqual(game.board[b], item(.lumber, 3))
    }

    func testTwoTopTierItemsSwapInsteadOfMerging() {
        var game = state([a: item(.lumber, 6), b: item(.lumber, 6)])
        XCTAssertEqual(game.move(from: a, to: b), .swapped(a, b))
        XCTAssertEqual(game.board[a], item(.lumber, 6))
        XCTAssertEqual(game.board[b], item(.lumber, 6))
    }

    func testItemAndGeneratorSwap() {
        let shed = Occupant.generator(Generator(chain: .lumber))
        var game = state([a: item(.lumber, 1), b: shed])
        XCTAssertEqual(game.move(from: a, to: b), .swapped(a, b))
        XCTAssertEqual(game.board[a], shed)
        XCTAssertEqual(game.board[b], item(.lumber, 1))
    }

    func testGeneratorMovesIntoAnEmptyCell() {
        let shed = Occupant.generator(Generator(chain: .lumber))
        var game = state([a: shed])
        XCTAssertEqual(game.move(from: a, to: b), .moved(from: a, to: b))
        XCTAssertEqual(game.board[b], shed)
    }

    func testMovesThatDoNothing() {
        var game = state([a: item(.lumber, 1)])
        let before = game
        XCTAssertEqual(game.move(from: a, to: a), .nothing)
        XCTAssertEqual(game.move(from: b, to: a), .nothing, "empty source")
        XCTAssertEqual(game.move(from: a, to: Coord(7, 0)), .nothing, "target off the board")
        XCTAssertEqual(game.move(from: Coord(-1, 0), to: a), .nothing, "source off the board")
        XCTAssertEqual(game, before)
    }

    func testMergingAllTheWayUpReachesTheTopTier() {
        // Two tier 5 Frames make a Timber wall, the piece for the town.
        var game = state([a: item(.lumber, 5), b: item(.lumber, 5)])
        guard case .merged(_, let wall, _) = game.move(from: a, to: b) else {
            return XCTFail("expected a merge")
        }
        XCTAssertEqual(wall.name, "Timber wall")
        XCTAssertTrue(wall.isTopTier)
    }

    // MARK: Taps

    func testTapOnAnEmptyOrItemCellIsNotAGenerator() {
        var game = state([a: item(.lumber, 1)])
        var rng = SeededRNG(seed: 1)
        XCTAssertEqual(game.tap(a, now: .distantPast, rng: &rng), .notAGenerator)
        XCTAssertEqual(game.tap(b, now: .distantPast, rng: &rng), .notAGenerator)
        XCTAssertEqual(game.tap(Coord(9, 9), now: .distantPast, rng: &rng), .notAGenerator)
    }

    func testTapOnAGeneratorSpawnsItsChainInTheNearestEmptyCell() {
        let quarry = Coord(3, 4)
        var game = state([quarry: .generator(Generator(chain: .stone))])
        var rng = SeededRNG(seed: 3)
        guard case .spawned(let spot, let dropped) = game.tap(quarry, now: .distantPast, rng: &rng) else {
            return XCTFail("expected a spawn")
        }
        XCTAssertEqual(spot, Coord(2, 3))
        XCTAssertEqual(dropped.chain, .stone)
        XCTAssertTrue([1, 2].contains(dropped.tier))
        XCTAssertEqual(game.board[spot], .item(dropped))
        XCTAssertTrue(game.discovered.contains(dropped))
    }

    func testTapsFillTheBoardThenReportBoardFull() {
        let shed = Coord(0, 0)
        var game = state([shed: .generator(Generator(chain: .lumber))])
        var rng = SeededRNG(seed: 9)
        for _ in 0..<62 {
            guard case .spawned = game.tap(shed, now: .distantPast, rng: &rng) else {
                return XCTFail("expected a spawn while the board has room")
            }
        }
        XCTAssertEqual(game.board.emptyCount, 0)
        let full = game
        XCTAssertEqual(game.tap(shed, now: .distantPast, rng: &rng), .boardFull)
        XCTAssertEqual(game, full)
    }

    func testSameSeedGivesTheSameDrops() {
        var first = GameState.newGame()
        var second = GameState.newGame()
        var rngA = SeededRNG(seed: 77)
        var rngB = SeededRNG(seed: 77)
        for _ in 0..<20 {
            XCTAssertEqual(first.tap(GameState.toolShedStart, now: .distantPast, rng: &rngA), second.tap(GameState.toolShedStart, now: .distantPast, rng: &rngB))
        }
        XCTAssertEqual(first, second)
    }

    // MARK: New game

    func testNewGameLayout() {
        let game = GameState.newGame()
        XCTAssertEqual(game.board[GameState.toolShedStart], .generator(Generator(chain: .lumber)))
        XCTAssertEqual(game.board[GameState.quarryCartStart], .generator(Generator(chain: .stone)))
        XCTAssertEqual(game.board[Coord(2, 4)], .item(Item(chain: .lumber, tier: 1)))
        XCTAssertEqual(game.board[Coord(4, 4)], .item(Item(chain: .lumber, tier: 1)))
        XCTAssertEqual(game.board[GameState.clayPitStart], .generator(Generator(chain: .roofing)))
        XCTAssertEqual(GameState.clayPitStart, Coord(3, 8))
        XCTAssertEqual(game.board.emptyCount, 58)
        XCTAssertEqual(game.discovered, [Item(chain: .lumber, tier: 1)])
    }
}
