import XCTest
@testable import MergevaleCore

final class GiftTests: XCTestCase {
    /// The phone's calendar in a time zone 5 hours 45 minutes ahead of UTC, so a date that starts on the hour in UTC would
    /// give the wrong answer.
    let nepal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(secondsFromGMT: 5 * 3_600 + 45 * 60)!
        return c
    }()

    /// `hour`:`minute` on December `day`, 2026, on the phone's clock.
    func moment(day: Int = 12, hour: Int, minute: Int = 0) -> Date {
        nepal.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    func townHall(finished: Bool) -> Building {
        var b = Building(id: 2, kind: .townhall, origin: Coord(0, 0))
        b.parts = Catalog.building(.townhall).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        b.isFinished = finished
        return b
    }

    /// A game whose town has a Town Hall, finished when `finished`, and an otherwise empty board.
    func game(finished: Bool = true) -> GameState {
        var g = GameState()
        g.town.buildings = [townHall(finished: finished)]
        g.town.nextBuildingID = 3
        g.ownedBlueprints = [.townhall]
        return g
    }

    func testTheGiftNumbersComeFromEconomy() {
        XCTAssertEqual(Economy.giftCoins, 25)
    }

    func testOnlyAFinishedTownHallHasAGift() {
        XCTAssertFalse(GameState().giftIsReady(now: moment(hour: 9), calendar: nepal))
        XCTAssertFalse(game(finished: false).giftIsReady(now: moment(hour: 9), calendar: nepal))
        XCTAssertTrue(game().giftIsReady(now: moment(hour: 9), calendar: nepal), "the first gift is ready on the day it finishes")
        var g = game(finished: false)
        XCTAssertEqual(g.collectGift(now: moment(hour: 9), calendar: nepal), .notReady)
        XCTAssertEqual(g.coins, 0)
    }

    func testCollectingGives25CoinsAndABreadBasketNearestTheMiddle() {
        var g = game()
        g.coins = 10
        XCTAssertEqual(g.collectGift(now: moment(hour: 9), calendar: nepal), .collected(basketAt: Economy.boardMiddle))
        XCTAssertEqual(g.coins, 35)
        XCTAssertEqual(g.board[Economy.boardMiddle], .basket(Basket()))
        XCTAssertEqual(g.lastGiftDay, 20261212)
    }

    func testOneGiftPerCalendarDateOnThePhonesClock() {
        var g = game()
        _ = g.collectGift(now: moment(hour: 0, minute: 5), calendar: nepal)
        XCTAssertFalse(g.giftIsReady(now: moment(hour: 23, minute: 59), calendar: nepal), "same date")
        XCTAssertEqual(g.collectGift(now: moment(hour: 23, minute: 59), calendar: nepal), .notReady)
        XCTAssertEqual(g.coins, 25)
        XCTAssertTrue(g.giftIsReady(now: moment(day: 13, hour: 0, minute: 0), calendar: nepal), "midnight here, 18:15 UTC")
    }

    func testTheDateIsReadInThePhonesTimeZoneNotUTC() {
        var g = game()
        // 05:00 on the 13th here is 23:15 on the 12th in UTC.
        _ = g.collectGift(now: moment(day: 12, hour: 9), calendar: nepal)
        XCTAssertTrue(g.giftIsReady(now: moment(day: 13, hour: 5), calendar: nepal))
    }

    func testSettingTheClockBackGivesNoExtraGift() {
        var g = game()
        _ = g.collectGift(now: moment(day: 14, hour: 9), calendar: nepal)
        XCTAssertFalse(g.giftIsReady(now: moment(day: 13, hour: 9), calendar: nepal))
        XCTAssertEqual(g.collectGift(now: moment(day: 13, hour: 9), calendar: nepal), .notReady)
        XCTAssertEqual(g.lastGiftDay, 20261214, "the later date stays")
    }

    func testAFullBoardGivesNothingAndTheGiftStaysReady() {
        var g = game()
        for c in Board.allCoords { g.board[c] = .item(Item(chain: .lumber, tier: 1)) }
        XCTAssertEqual(g.collectGift(now: moment(hour: 9), calendar: nepal), .boardFull)
        XCTAssertEqual(g.coins, 0)
        XCTAssertNil(g.lastGiftDay)
        XCTAssertTrue(g.giftIsReady(now: moment(hour: 9), calendar: nepal))
    }

    func testCollectingCatchesUpFirstSoATownHallThatJustFinishedHasItsGift() {
        var g = game(finished: false)
        g.catchUp(now: moment(hour: 8))  // a builder starts on the Town Hall: ready at 12:00
        XCTAssertFalse(g.giftIsReady(now: moment(hour: 12, minute: 1), calendar: nepal), "the game has not caught up yet")
        XCTAssertEqual(g.collectGift(now: moment(hour: 12, minute: 1), calendar: nepal), .collected(basketAt: Economy.boardMiddle))
    }

    func testTheGiftDateIsSavedAndAnOlderSaveHasNone() throws {
        var g = game()
        _ = g.collectGift(now: moment(hour: 9), calendar: nepal)
        let data = try JSONEncoder().encode(g)
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(object["lastGiftDay"] as? Int, 20261212)
        XCTAssertEqual(try JSONDecoder().decode(GameState.self, from: data), g)
        let fresh = try JSONSerialization.jsonObject(with: JSONEncoder().encode(game())) as? [String: Any]
        XCTAssertNil(fresh?["lastGiftDay"], "absent before the first gift")
    }
}
