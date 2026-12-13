import Foundation
import XCTest
@testable import MergevaleCore

final class CodingTests: XCTestCase {
    func testGameStateRoundTripsThroughJSON() throws {
        var game = GameState.newGame()
        var rng = SeededRNG(seed: 5)
        for _ in 0..<10 {
            game.tap(GameState.quarryCartStart, now: .distantPast, rng: &rng)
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

    func testAPhase2BStateRoundTrips() throws {
        let start = Date(timeIntervalSince1970: 2_000_000)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        var game = GameState.newGame()
        game.board[Coord(3, 3)] = .basket(Basket(pieces: 2))
        game.storage = [Item(chain: .bakery, tier: 6)]
        XCTAssertEqual(game.placeProducer(fromStorage: 0, at: Coord(0, 0), now: start), .placed(id: 1))
        let warehouse = Catalog.building(.warehouse)
        game.ownedBlueprints = [.warehouse]
        game.storage = warehouse.parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        XCTAssertEqual(game.placeBlueprint(.warehouse, at: Coord(2, 0)), .placed(id: 2))
        for _ in 0..<warehouse.partCount { _ = game.addPart(fromStorage: 0, now: start) }
        game.coins = 50
        XCTAssertEqual(game.buyPiece(Item(chain: .stone, tier: 3), now: start, calendar: calendar), .bought(at: Coord(3, 4)))

        let data = try JSONEncoder().encode(game)
        XCTAssertEqual(try JSONDecoder().decode(GameState.self, from: data), game)
    }
}
