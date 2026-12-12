import Foundation
import XCTest
@testable import MergevaleCore

final class ShopTests: XCTestCase {
    let brick = Item(chain: .stone, tier: 3)
    let gutter = Item(chain: .roofing, tier: 4)
    /// A fixed calendar, so the tests agree on Linux CI and on any Mac. Midnight is at multiples of 86400 seconds.
    var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(secondsFromGMT: 0)!
        return c
    }
    /// Noon on some day.
    let noon = Date(timeIntervalSince1970: 20_000 * 86_400 + 43_200)

    func testTheShopSellsTier3And4OfTheBuildingChains() {
        XCTAssertEqual(Shop.pieces, [
            Item(chain: .lumber, tier: 3), Item(chain: .lumber, tier: 4),
            Item(chain: .stone, tier: 3), Item(chain: .stone, tier: 4),
            Item(chain: .roofing, tier: 3), Item(chain: .roofing, tier: 4),
        ])
    }

    func testPricesRiseByHalfRoundedUpToFive() {
        XCTAssertEqual((0...4).map { Shop.price(of: brick, afterBuys: $0) }, [15, 25, 40, 60, 90])
        XCTAssertEqual((0...3).map { Shop.price(of: gutter, afterBuys: $0) }, [30, 45, 70, 105])
        XCTAssertNil(Shop.price(of: Item(chain: .stone, tier: 5), afterBuys: 0))
        XCTAssertNil(Shop.price(of: Item(chain: .bakery, tier: 3), afterBuys: 0))
    }

    func testEachPieceCountsItsOwnBuys() {
        var ledger = ShopLedger()
        ledger.record(brick, now: noon, calendar: calendar)
        ledger.record(brick, now: noon, calendar: calendar)
        XCTAssertEqual(ledger.buys(of: brick, now: noon, calendar: calendar), 2)
        XCTAssertEqual(ledger.buys(of: gutter, now: noon, calendar: calendar), 0)
    }

    func testCountsGoBackToZeroOnALaterDay() {
        var ledger = ShopLedger()
        ledger.record(brick, now: noon, calendar: calendar)
        let justBeforeMidnight = noon.addingTimeInterval(43_199)
        let justAfterMidnight = noon.addingTimeInterval(43_200)
        XCTAssertEqual(ledger.buys(of: brick, now: justBeforeMidnight, calendar: calendar), 1)
        XCTAssertEqual(ledger.buys(of: brick, now: justAfterMidnight, calendar: calendar), 0)
        ledger.record(brick, now: justAfterMidnight, calendar: calendar)
        XCTAssertEqual(ledger.buys(of: brick, now: justAfterMidnight, calendar: calendar), 1, "a new day starts from 0")
    }

    func testSettingTheClockBackKeepsTheCounts() {
        var ledger = ShopLedger()
        ledger.record(brick, now: noon, calendar: calendar)
        let yesterday = noon.addingTimeInterval(-86_400)
        XCTAssertEqual(ledger.buys(of: brick, now: yesterday, calendar: calendar), 1, "never cheaper by going back")
        ledger.record(brick, now: yesterday, calendar: calendar)
        XCTAssertEqual(ledger.buys(of: brick, now: noon, calendar: calendar), 2)
    }

    func testTheLedgerRoundTrips() throws {
        var ledger = ShopLedger()
        ledger.record(brick, now: noon, calendar: calendar)
        ledger.record(gutter, now: noon, calendar: calendar)
        let data = try JSONEncoder().encode(ledger)
        XCTAssertEqual(try JSONDecoder().decode(ShopLedger.self, from: data), ledger)
    }

    func testBuyingAPiecePutsItNearTheMiddleAndRaisesItsPrice() {
        var g = GameState.newGame()
        g.coins = 100
        XCTAssertEqual(g.price(of: brick, now: noon, calendar: calendar), 15)
        XCTAssertEqual(g.buyPiece(brick, now: noon, calendar: calendar), .bought(at: Coord(3, 4)))
        XCTAssertEqual(g.board[Coord(3, 4)], .item(brick))
        XCTAssertEqual(g.coins, 85)
        XCTAssertTrue(g.discovered.contains(brick))
        XCTAssertEqual(g.price(of: brick, now: noon, calendar: calendar), 25)
        XCTAssertEqual(g.price(of: gutter, now: noon, calendar: calendar), 30)
    }

    func testTooFewCoinsOrAFullBoardBuysNothing() {
        var g = GameState.newGame()
        g.coins = 14
        let poor = g
        XCTAssertEqual(g.buyPiece(brick, now: noon, calendar: calendar), .notEnoughCoins(price: 15))
        XCTAssertEqual(g, poor)
        g.coins = 100
        for c in Board.allCoords where g.board[c] == nil { g.board[c] = .item(Item(chain: .stone, tier: 1)) }
        let full = g
        XCTAssertEqual(g.buyPiece(brick, now: noon, calendar: calendar), .boardFull)
        XCTAssertEqual(g, full)
    }

    func testAPieceTheShopDoesNotSellIsRefused() {
        var g = GameState.newGame()
        g.coins = 100
        XCTAssertEqual(g.buyPiece(Item(chain: .lumber, tier: 6), now: noon, calendar: calendar), .notSold)
        XCTAssertNil(g.price(of: Item(chain: .lumber, tier: 6), now: noon, calendar: calendar))
    }
}
