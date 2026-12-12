import Foundation
import XCTest
@testable import MergevaleCore

final class GameStateTownTests: XCTestCase {
    let wall = Item(chain: .lumber, tier: 6)
    let foundation = Item(chain: .stone, tier: 6)
    let roof = Item(chain: .roofing, tier: 6)
    let start = Date(timeIntervalSince1970: 2_000_000)

    func at(_ seconds: Double) -> Date {
        start.addingTimeInterval(seconds)
    }

    // MARK: Send to town

    func testSendingATopTierItemMovesItToStorage() {
        var game = GameState.newGame()
        game.board[Coord(1, 1)] = .item(wall)
        XCTAssertEqual(game.sendToTown(from: Coord(1, 1)), .sent(wall))
        XCTAssertNil(game.board[Coord(1, 1)])
        XCTAssertEqual(game.storage, [wall])
    }

    func testOnlyTopTierItemsCanBeSent() {
        var game = GameState.newGame()
        let before = game
        XCTAssertEqual(game.sendToTown(from: Coord(2, 4)), .notTopTier, "a Twig")
        XCTAssertEqual(game.sendToTown(from: GameState.toolShedStart), .notTopTier, "a generator")
        XCTAssertEqual(game.sendToTown(from: Coord(0, 0)), .notTopTier, "an empty cell")
        XCTAssertEqual(game.sendToTown(from: Coord(9, 9)), .notTopTier, "off the board")
        XCTAssertEqual(game, before)
    }

    func testFullStorageRefusesAndChangesNothing() {
        var game = GameState.newGame()
        game.storage = Array(repeating: wall, count: Economy.storageSize)
        game.board[Coord(1, 1)] = .item(roof)
        let before = game
        XCTAssertEqual(game.sendToTown(from: Coord(1, 1)), .storageFull)
        XCTAssertEqual(game, before)
    }

    // MARK: Waiting generators

    func testWaitingGeneratorLandsNearestTheClayPitStart() {
        var game = GameState(board: Board(), pendingGenerators: [.roofing])
        let landed = game.landPendingGenerators()
        XCTAssertEqual(landed, [GeneratorLanding(chain: .roofing, at: GameState.clayPitStart)])
        XCTAssertEqual(game.board[GameState.clayPitStart], .generator(Generator(chain: .roofing)))
        XCTAssertTrue(game.pendingGenerators.isEmpty)
    }

    func testWaitingGeneratorStaysWhileTheBoardIsFull() {
        var board = Board()
        for c in Board.allCoords {
            board[c] = .item(Item(chain: .stone, tier: 1))
        }
        var game = GameState(board: board, pendingGenerators: [.roofing])
        XCTAssertEqual(game.landPendingGenerators(), [])
        XCTAssertEqual(game.pendingGenerators, [.roofing])
    }

    func testNewGameHasAnEmptyTownAndNoCoins() {
        let game = GameState.newGame()
        XCTAssertEqual(game.town, Town())
        XCTAssertTrue(game.storage.isEmpty)
        XCTAssertEqual(game.coins, 0)
        XCTAssertTrue(game.pendingGenerators.isEmpty)
        XCTAssertEqual(game.version, GameState.currentVersion)
        XCTAssertEqual(GameState.currentVersion, 2)
    }
}
