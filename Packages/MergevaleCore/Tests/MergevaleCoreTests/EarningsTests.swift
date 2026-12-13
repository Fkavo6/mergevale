import Foundation
import XCTest
@testable import MergevaleCore

final class EarningsTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 1_000_000)

    /// A finished cottage with `bubble` coins, earning since `start`.
    private func cottage(bubble: Int = 0) -> Building {
        var b = Building(id: 1, kind: .cottage, origin: Coord(0, 0))
        b.isFinished = true
        b.bubble = bubble
        b.earningSince = start
        return b
    }

    private func at(_ seconds: Double) -> Date {
        start.addingTimeInterval(seconds)
    }

    func testTenCoinsAnHourOnTheRoad() {
        var b = cottage()
        b.settle(now: at(3600), onRoad: true)
        XCTAssertEqual(b.bubble, 10)
        XCTAssertEqual(b.earningSince, at(3600))
    }

    func testPartTimeTowardTheNextCoinIsKept() {
        var b = cottage()
        b.settle(now: at(500), onRoad: true)
        XCTAssertEqual(b.bubble, 1)
        XCTAssertEqual(b.earningSince, at(360), "the 140 seconds past the first coin still count")
        b.settle(now: at(720), onRoad: true)
        XCTAssertEqual(b.bubble, 2)
    }

    func testBubbleStopsAtTheCapAndTimeAtTheCapIsLost() {
        var b = cottage(bubble: 25)
        b.settle(now: at(10 * 3600), onRoad: true)
        XCTAssertEqual(b.bubble, 30)
        XCTAssertEqual(b.earningSince, at(10 * 3600))
        b.bubble = 0
        b.settle(now: at(10 * 3600 + 360), onRoad: true)
        XCTAssertEqual(b.bubble, 1, "after collecting, earning starts again from the collect")
    }

    func testOffTheRoadEarnsNothingAndThatTimeIsNotPaidLater() {
        var b = cottage(bubble: 4)
        b.settle(now: at(7200), onRoad: false)
        XCTAssertEqual(b.bubble, 4)
        XCTAssertEqual(b.earningSince, at(7200))
        b.settle(now: at(7200 + 360), onRoad: true)
        XCTAssertEqual(b.bubble, 5)
    }

    func testClockSetBackEarnsNothingAndKeepsTheSavedTime() {
        var b = cottage(bubble: 3)
        b.settle(now: at(-5000), onRoad: true)
        XCTAssertEqual(b.bubble, 3)
        XCTAssertEqual(b.earningSince, start)
        b.settle(now: at(-5000), onRoad: false)
        XCTAssertEqual(b.earningSince, start, "even off the road, a clock behind the saved time changes nothing")
        b.settle(now: at(360), onRoad: true)
        XCTAssertEqual(b.bubble, 4, "back on time, nothing is paid twice")
    }

    func testABlueprintNeverEarns() {
        var b = Building(id: 1, kind: .cottage, origin: Coord(0, 0))
        b.settle(now: at(99_999), onRoad: true)
        XCTAssertEqual(b.bubble, 0)
        XCTAssertNil(b.earningSince)
    }

    func testAnEarningStartFarInThePastFillsTheBubbleWithoutOverflow() {
        var b = Building(id: 1, kind: .cottage, origin: Coord(0, 0))
        b.parts = Catalog.building(.cottage).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        b.isFinished = true
        b.earningSince = Date(timeIntervalSinceReferenceDate: -1e300)
        let now = Date(timeIntervalSinceReferenceDate: 800_000_000)
        b.settle(now: now, onRoad: true)
        XCTAssertEqual(b.bubble, 30)
        XCTAssertEqual(b.earningSince, now)
    }

    func testCoinsWaitingLooksWithoutChanging() {
        let b = cottage(bubble: 2)
        XCTAssertEqual(b.amountWaiting(at: at(3600), onRoad: true), 12)
        XCTAssertEqual(b.amountWaiting(at: at(3600), onRoad: false), 2)
        XCTAssertEqual(b.bubble, 2)
        XCTAssertEqual(b.earningSince, start)
    }
}
