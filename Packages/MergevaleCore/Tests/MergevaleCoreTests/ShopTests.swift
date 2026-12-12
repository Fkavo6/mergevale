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
}
