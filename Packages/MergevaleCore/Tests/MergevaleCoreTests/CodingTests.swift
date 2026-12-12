import Foundation
import XCTest
@testable import MergevaleCore

final class CodingTests: XCTestCase {
    func testGameStateRoundTripsThroughJSON() throws {
        var game = GameState.newGame()
        var rng = SeededRNG(seed: 5)
        for _ in 0..<10 {
            game.tap(GameState.quarryCartStart, rng: &rng)
        }
        game.move(from: Coord(2, 4), to: Coord(4, 4))

        let data = try JSONEncoder().encode(game)
        let decoded = try JSONDecoder().decode(GameState.self, from: data)
        XCTAssertEqual(decoded, game)
    }

    func testBoardWithTheWrongCellCountIsRefused() {
        let json = #"{"cells":[null,null]}"#
        XCTAssertThrowsError(try JSONDecoder().decode(Board.self, from: Data(json.utf8)))
    }

    func testItemWithATierOutOfRangeIsRefused() {
        for tier in [0, 7] {
            let json = #"{"chain":"lumber","tier":\#(tier)}"#
            XCTAssertThrowsError(try JSONDecoder().decode(Item.self, from: Data(json.utf8)), "tier \(tier)")
        }
    }

    func testUnknownChainIsRefused() {
        let json = #"{"chain":"marble","tier":1}"#
        XCTAssertThrowsError(try JSONDecoder().decode(Item.self, from: Data(json.utf8)))
    }

    func testABasketRoundTripsAndABadCountIsRefused() throws {
        var board = Board()
        board[Coord(1, 1)] = .basket(Basket(pieces: 3))
        let data = try JSONEncoder().encode(board)
        XCTAssertEqual(try JSONDecoder().decode(Board.self, from: data), board)
        let bad = Data(#"{"pieces":9}"#.utf8)
        XCTAssertThrowsError(try JSONDecoder().decode(Basket.self, from: bad))
    }
}
