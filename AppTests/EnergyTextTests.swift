import XCTest
@testable import Mergevale

/// Every energy sentence (phase 4 spec sections 4.1 and 4.2).
final class EnergyTextTests: XCTestCase {
    func testTheWaitForTheNextPoint() {
        XCTAssertEqual(EnergyText.next(92), "1 min 32 s")
        XCTAssertEqual(EnergyText.next(45), "45 s")
        XCTAssertEqual(EnergyText.next(120), "2 min")
        XCTAssertEqual(EnergyText.next(0.2), "1 s")
        XCTAssertEqual(EnergyText.next(91.4), "1 min 32 s", "rounded up to the second")
    }

    func testTheWaitForTheNextPointSpoken() {
        XCTAssertEqual(EnergyText.nextSpoken(92), "1 minute 32 seconds")
        XCTAssertEqual(EnergyText.nextSpoken(61), "1 minute 1 second")
        XCTAssertEqual(EnergyText.nextSpoken(1), "1 second")
        XCTAssertEqual(EnergyText.nextSpoken(120), "2 minutes")
    }

    func testTheBannerAndVoiceOver() {
        let partly = EnergyReading(points: 57, nextIn: 92, fullIn: 5132)
        XCTAssertEqual(EnergyText.banner(partly), "Energy 57 of 100. Full in 1 h 26 min.")
        XCTAssertEqual(EnergyText.spoken(partly), "Energy, 57 of 100, 1 more in 1 minute 32 seconds")
        let full = EnergyReading(points: 100, nextIn: nil, fullIn: nil)
        XCTAssertEqual(EnergyText.banner(full), "Energy is full.")
        XCTAssertEqual(EnergyText.spoken(full), "Energy, full")
    }

    func testAStrangeWaitNeverCrashes() {
        XCTAssertEqual(EnergyText.next(.nan), "1 s")
        XCTAssertEqual(EnergyText.nextSpoken(.nan), "1 second")
        XCTAssertEqual(EnergyText.next(-5), "1 s")
        XCTAssertEqual(EnergyText.next(-.infinity), "1 s")
        XCTAssertEqual(EnergyText.next(.infinity), "1666 h 39 min", "capped like a build time")
    }

    /// Only after the clock was set back can the next point be an hour or more away.
    func testAWaitOfAnHourOrMoreReadsInHours() {
        XCTAssertEqual(EnergyText.next(3599), "59 min 59 s")
        XCTAssertEqual(EnergyText.next(3600), "1 h")
        XCTAssertEqual(EnergyText.next(86_520), "24 h 2 min")
        XCTAssertEqual(EnergyText.nextSpoken(86_520), "24 hours 2 minutes")
        XCTAssertEqual(EnergyText.outOfEnergy(nextIn: 86_520), "Out of energy. 1 more in 24 h 2 min.")
    }

    func testOutOfEnergyAndTheMilestoneSentences() {
        XCTAssertEqual(EnergyText.outOfEnergy(nextIn: 92), "Out of energy. 1 more in 1 min 32 s.")
        XCTAssertEqual(EnergyText.started, "Energy is on: each tap uses 1, and 1 comes back every 2 min.")
        XCTAssertEqual(EnergyText.refilled, "Energy refilled.")
    }
}
