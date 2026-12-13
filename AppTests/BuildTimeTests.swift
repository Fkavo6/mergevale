import XCTest
@testable import Mergevale

/// The time left on a build, as the chip and the banner write it and as VoiceOver reads it.
final class BuildTimeTests: XCTestCase {
    func testUnderAMinuteIsUnder1Min() {
        XCTAssertEqual(BuildTime.short(0), "under 1 min")
        XCTAssertEqual(BuildTime.short(59), "under 1 min")
        XCTAssertEqual(BuildTime.short(-5), "under 1 min", "a build that is due has nothing left")
        XCTAssertEqual(BuildTime.spoken(0), "under 1 minute")
        XCTAssertEqual(BuildTime.spoken(59), "under 1 minute")
    }

    func testTimeLeftRoundsUpToTheWholeMinute() {
        XCTAssertEqual(BuildTime.short(60), "1 min")
        XCTAssertEqual(BuildTime.short(61), "2 min")
        XCTAssertEqual(BuildTime.short(900), "15 min")
        XCTAssertEqual(BuildTime.spoken(60), "1 minute")
        XCTAssertEqual(BuildTime.spoken(61), "2 minutes")
        XCTAssertEqual(BuildTime.spoken(900), "15 minutes")
    }

    func testHoursAndMinutes() {
        XCTAssertEqual(BuildTime.short(3600), "1 h")
        XCTAssertEqual(BuildTime.short(3900), "1 h 5 min")
        XCTAssertEqual(BuildTime.short(14_400), "4 h")
        XCTAssertEqual(BuildTime.spoken(3600), "1 hour")
        XCTAssertEqual(BuildTime.spoken(3900), "1 hour 5 minutes")
        XCTAssertEqual(BuildTime.spoken(3660), "1 hour 1 minute")
        XCTAssertEqual(BuildTime.spoken(14_400), "4 hours")
        XCTAssertEqual(BuildTime.spoken(7320), "2 hours 2 minutes")
    }

    func testABadSavedTimeDoesNotCrash() {
        XCTAssertFalse(BuildTime.short(1e300).isEmpty)
        XCTAssertFalse(BuildTime.spoken(1e300).isEmpty)
        XCTAssertFalse(BuildTime.short(.infinity).isEmpty)
        XCTAssertFalse(BuildTime.spoken(.infinity).isEmpty)
        XCTAssertEqual(BuildTime.short(.nan), "under 1 min")
    }
}
