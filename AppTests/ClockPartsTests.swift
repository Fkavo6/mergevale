import XCTest
@testable import Mergevale

/// The pieces under the game clock (phase 4 spec section 5.1): the settings store, the phone's time since restart and
/// the web time reader's Date line.
@MainActor
final class ClockPartsTests: XCTestCase {
    func testTheMemoryStoreKeepsAndRemovesValues() {
        let store = MemoryStore()
        XCTAssertNil(store.object(forKey: "a"))
        store.set(12.5, forKey: "a")
        XCTAssertEqual(store.object(forKey: "a") as? Double, 12.5)
        store.set(nil, forKey: "a")
        XCTAssertNil(store.object(forKey: "a"))
    }

    func testUserDefaultsWorksAsTheStore() throws {
        let name = "mergevale-test-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let store: KeyValueStore = defaults
        store.set(800_000_000.25, forKey: "clock.gameTime")
        store.set("boot-1", forKey: "clock.restartID")
        XCTAssertEqual(store.object(forKey: "clock.gameTime") as? Double, 800_000_000.25)
        XCTAssertEqual(store.object(forKey: "clock.restartID") as? String, "boot-1")
        store.set(nil, forKey: "clock.restartID")
        XCTAssertNil(store.object(forKey: "clock.restartID"))
    }

    func testThePhonesTimeSinceRestartCountsUpAndItsRestartIDStaysPut() throws {
        let boot = SystemBootClock()
        let first = boot.uptime()
        XCTAssertGreaterThan(first, 0)
        Thread.sleep(forTimeInterval: 0.05)
        XCTAssertGreaterThan(boot.uptime(), first)
        let id = try XCTUnwrap(boot.restartID(), "the restart id can be read")
        XCTAssertFalse(id.isEmpty)
        XCTAssertEqual(boot.restartID(), id)
    }

    func testTheDateLineIsRead() {
        var parts = DateComponents()
        parts.calendar = Calendar(identifier: .gregorian)
        parts.timeZone = TimeZone(identifier: "GMT")
        parts.year = 2026
        parts.month = 12
        parts.day = 13
        parts.hour = 15
        parts.minute = 44
        parts.second = 34
        XCTAssertEqual(HTTPDateReader.parse("Sun, 13 Dec 2026 15:44:34 GMT"), parts.date)
    }

    func testALineThatIsNotADateGivesNothing() {
        XCTAssertNil(HTTPDateReader.parse("soon"))
        XCTAssertNil(HTTPDateReader.parse(""))
    }
}
