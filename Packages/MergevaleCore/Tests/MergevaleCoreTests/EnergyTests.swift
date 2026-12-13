import Foundation
import XCTest
@testable import MergevaleCore

/// The energy value (phase 4 spec section 4.1): refill, the cap, spending and filling.
final class EnergyTests: XCTestCase {
    private let t0 = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private func at(_ seconds: TimeInterval) -> Date { t0.addingTimeInterval(seconds) }

    func testFullEnergyHas100AndNoWait() {
        let e = Energy.full(at: t0)
        XCTAssertEqual(e.points, 100)
        XCTAssertTrue(e.isFull)
        XCTAssertNil(e.secondsToNext(at: at(500)))
        XCTAssertNil(e.secondsToFull(at: at(500)))
    }

    func testOnePointComesBackEveryTwoMinutesWithTheLeftoverKept() {
        var e = Energy(points: 10, countedSince: t0)
        e.settle(now: at(119))
        XCTAssertEqual(e.points, 10)
        e.settle(now: at(250))
        XCTAssertEqual(e.points, 12)
        XCTAssertEqual(e.countedSince, at(240), "the 10 seconds past the second point are kept")
        XCTAssertEqual(e.secondsToNext(at: at(250)), 110)
    }

    func testRefillStopsAtTheCapAndTimeAtTheCapIsNotBanked() {
        var e = Energy(points: 99, countedSince: t0)
        e.settle(now: at(10_000))
        XCTAssertEqual(e.points, 100)
        XCTAssertEqual(e.countedSince, at(10_000))
        XCTAssertTrue(e.spend(now: at(10_000)))
        XCTAssertEqual(e.points, 99)
        XCTAssertEqual(e.secondsToNext(at: at(10_000)), 120, "a full bar dropping to 99 waits a whole 2 minutes")
    }

    func testSecondsToFullCountsEveryMissingPoint() {
        let e = Energy(points: 57, countedSince: t0)
        // 28 seconds in: the next point in 92 seconds, then 42 more at 120 seconds each.
        XCTAssertEqual(e.secondsToNext(at: at(28)), 92)
        XCTAssertEqual(e.secondsToFull(at: at(28)), 92 + 42 * 120)
    }

    func testSpendingUsesOnePointAndRefusesAtZero() {
        var e = Energy(points: 1, countedSince: t0)
        XCTAssertTrue(e.spend(now: t0))
        XCTAssertEqual(e.points, 0)
        XCTAssertFalse(e.spend(now: at(60)))
        XCTAssertEqual(e.points, 0)
        XCTAssertTrue(e.spend(now: at(120)), "the point that came back at 2 minutes is used")
        XCTAssertEqual(e.points, 0)
    }

    func testAClockSetBackAddsNothing() {
        var e = Energy(points: 50, countedSince: at(1000))
        e.settle(now: at(0))
        XCTAssertEqual(e.points, 50)
        XCTAssertEqual(e.countedSince, at(1000))
        e.settle(now: at(1240))
        XCTAssertEqual(e.points, 52, "counting goes on from where it was")
    }

    func testAFullBarWithTheClockSetBackDoesNotMoveItsCountBack() {
        var e = Energy.full(at: at(1000))
        XCTAssertTrue(e.spend(now: at(0)))
        XCTAssertEqual(e.points, 99)
        XCTAssertEqual(e.countedSince, at(1000))
        e.settle(now: at(1119))
        XCTAssertEqual(e.points, 99, "the wait counts from the later moment, so setting the clock back gains nothing")
        e.settle(now: at(1120))
        XCTAssertEqual(e.points, 100)
    }

    func testFillingSetsTheCapAndNeverMovesTheCountBack() {
        var e = Energy(points: 3, countedSince: at(500))
        e.fill(at: at(100))
        XCTAssertEqual(e.points, 100)
        XCTAssertEqual(e.countedSince, at(500))
        e.fill(at: at(900))
        XCTAssertEqual(e.countedSince, at(900))
    }

    func testPointsOutOfRangeAreHeldInRange() throws {
        XCTAssertEqual(Energy(points: -4, countedSince: t0).points, 0)
        XCTAssertEqual(Energy(points: 250, countedSince: t0).points, 100)
        let high = Data(#"{"points":250,"countedSince":0}"#.utf8)
        XCTAssertEqual(try JSONDecoder().decode(Energy.self, from: high).points, 100)
        let negative = Data(#"{"points":-3,"countedSince":0}"#.utf8)
        XCTAssertEqual(try JSONDecoder().decode(Energy.self, from: negative).points, 0)
    }

    func testRoundTripsThroughJSON() throws {
        let e = Energy(points: 42, countedSince: at(12.5))
        XCTAssertEqual(try JSONDecoder().decode(Energy.self, from: JSONEncoder().encode(e)), e)
    }
}
