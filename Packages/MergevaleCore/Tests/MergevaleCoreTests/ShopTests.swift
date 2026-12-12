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

    func testTheStartPricesComeFromEconomy() {
        XCTAssertEqual(Economy.shopTier3StartPrice, 15)
        XCTAssertEqual(Economy.shopTier4StartPrice, 30)
        XCTAssertEqual(Shop.startPrice(of: brick), Economy.shopTier3StartPrice)
        XCTAssertEqual(Shop.startPrice(of: gutter), Economy.shopTier4StartPrice)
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

    func testABrickIsBoughtWithExactlyItsPrice() {
        var g = GameState.newGame()
        g.coins = 15
        XCTAssertEqual(g.buyPiece(brick, now: noon, calendar: calendar), .bought(at: Coord(3, 4)))
        XCTAssertEqual(g.coins, 0)
    }

    // MARK: The day is a calendar date

    /// A calendar `hours` from UTC (negative is west).
    func calendar(hoursFromUTC hours: Int) -> Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(secondsFromGMT: hours * 3_600)!
        return c
    }

    /// `hour`:`minute` on December `day`, 2026, as `calendar` reads the clock.
    func moment(_ calendar: Calendar, day: Int = 12, hour: Int, minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    func testTheDayEndsAtMidnightInThePhonesTimeZone() {
        let west = calendar(hoursFromUTC: -5)
        var ledger = ShopLedger()
        ledger.record(brick, now: moment(west, hour: 18), calendar: west)
        XCTAssertEqual(ledger.buys(of: brick, now: moment(west, hour: 19, minute: 10), calendar: west), 1, "past midnight in UTC, still the same date here")
        XCTAssertEqual(ledger.buys(of: brick, now: moment(west, hour: 23, minute: 59), calendar: west), 1)
        XCTAssertEqual(ledger.buys(of: brick, now: moment(west, day: 13, hour: 0), calendar: west), 0)
    }

    func testMovingWestOnTheSameDateKeepsTheCounts() {
        let utcMinus5 = calendar(hoursFromUTC: -5)
        let utcMinus8 = calendar(hoursFromUTC: -8)
        var ledger = ShopLedger()
        ledger.record(brick, now: moment(utcMinus5, hour: 12), calendar: utcMinus5)
        XCTAssertEqual(ledger.buys(of: brick, now: moment(utcMinus8, hour: 12), calendar: utcMinus8), 1, "still December 12")
        XCTAssertEqual(ledger.buys(of: brick, now: moment(utcMinus8, day: 13, hour: 0), calendar: utcMinus8), 0)
    }

    // MARK: The saved shape

    func testTheSavedShapeIsADateNumberAndAListOfCountsInShopOrder() throws {
        var ledger = ShopLedger()
        let now = moment(calendar, hour: 12)
        ledger.record(gutter, now: now, calendar: calendar)
        ledger.record(brick, now: now, calendar: calendar)
        ledger.record(brick, now: now, calendar: calendar)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let text = String(decoding: try encoder.encode(ledger), as: UTF8.self)
        XCTAssertEqual(text, #"{"buys":[{"count":2,"item":{"chain":"stone","tier":3}},{"count":1,"item":{"chain":"roofing","tier":4}}],"day":20261212}"#)
    }

    func testTheSavedShapeReads() throws {
        let json = #"{"day":20261212,"buys":[{"item":{"chain":"stone","tier":3},"count":2}]}"#
        let ledger = try JSONDecoder().decode(ShopLedger.self, from: Data(json.utf8))
        XCTAssertEqual(ledger.buys(of: brick, now: moment(calendar, hour: 12), calendar: calendar), 2)
        XCTAssertEqual(ledger.buys(of: gutter, now: moment(calendar, hour: 12), calendar: calendar), 0)
        XCTAssertEqual(ledger.buys(of: brick, now: moment(calendar, day: 13, hour: 0), calendar: calendar), 0)
    }

    func testEntriesWithACountBelowOneOrAPieceNotSoldAreDropped() throws {
        let json = """
        {"day":20261212,"buys":[
        {"item":{"chain":"stone","tier":3},"count":0},
        {"item":{"chain":"roofing","tier":4},"count":-4},
        {"item":{"chain":"stone","tier":1},"count":5},
        {"item":{"chain":"lumber","tier":3},"count":1}]}
        """
        let ledger = try JSONDecoder().decode(ShopLedger.self, from: Data(json.utf8))
        let now = moment(calendar, hour: 12)
        XCTAssertEqual(ledger.buys(of: brick, now: now, calendar: calendar), 0, "a count of 0")
        XCTAssertEqual(ledger.buys(of: gutter, now: now, calendar: calendar), 0, "a count of -4")
        XCTAssertEqual(ledger.buys(of: Item(chain: .stone, tier: 1), now: now, calendar: calendar), 0, "not sold")
        XCTAssertEqual(ledger.buys(of: Item(chain: .lumber, tier: 3), now: now, calendar: calendar), 1)
    }

    func testALedgerWithNoBuysKeyReadsAsEmpty() throws {
        let ledger = try JSONDecoder().decode(ShopLedger.self, from: Data(#"{"day":20261212}"#.utf8))
        XCTAssertEqual(ledger.buys(of: brick, now: moment(calendar, hour: 12), calendar: calendar), 0)
    }

    func testTheSameItemTwiceInASaveTakesTheLargerCount() throws {
        let json = #"{"day":20261212,"buys":[{"item":{"chain":"stone","tier":3},"count":2},{"item":{"chain":"stone","tier":3},"count":3}]}"#
        let ledger = try JSONDecoder().decode(ShopLedger.self, from: Data(json.utf8))
        XCTAssertEqual(ledger.buys(of: brick, now: moment(calendar, hour: 12), calendar: calendar), 3)
    }

    func testAHugeSavedCountIsHarmless() throws {
        let json = #"{"day":20261212,"buys":[{"item":{"chain":"stone","tier":3},"count":9223372036854775807}]}"#
        var ledger = try JSONDecoder().decode(ShopLedger.self, from: Data(json.utf8))
        let now = moment(calendar, hour: 12)
        ledger.record(brick, now: now, calendar: calendar)
        let bought = ledger.buys(of: brick, now: now, calendar: calendar)
        XCTAssertEqual(Shop.price(of: brick, afterBuys: bought), Shop.price(of: brick, afterBuys: 20))
    }

    func testAHugeCountOfBuysCostsTheSameAs20() {
        XCTAssertEqual(Shop.price(of: brick, afterBuys: 1_000_000), Shop.price(of: brick, afterBuys: 20))
        XCTAssertEqual(Shop.price(of: gutter, afterBuys: Int.max), Shop.price(of: gutter, afterBuys: 20))
    }
}
