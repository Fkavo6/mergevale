import XCTest
@testable import Mergevale

/// The three feel switches (phase 5 spec section 4.4): all on at first, each one kept in the settings store as soon as it
/// changes, and read back on the next launch. Built on `MemoryStore`, so the simulator's real settings are never touched.
@MainActor
final class FeelSettingsTests: XCTestCase {
    func testEverySwitchIsOnWhenNothingIsStored() {
        let settings = FeelSettings(store: MemoryStore())
        XCTAssertTrue(settings.soundEffects)
        XCTAssertTrue(settings.music)
        XCTAssertTrue(settings.haptics)
    }

    func testMakingTheSettingsStoresNothing() {
        let store = MemoryStore()
        _ = FeelSettings(store: store)
        XCTAssertNil(store.object(forKey: "feel.sounds"))
        XCTAssertNil(store.object(forKey: "feel.music"))
        XCTAssertNil(store.object(forKey: "feel.haptics"))
    }

    func testTurningSoundEffectsOffStoresOnlyThatSwitch() {
        let store = MemoryStore()
        let settings = FeelSettings(store: store)
        settings.soundEffects = false
        XCTAssertEqual(store.object(forKey: "feel.sounds") as? Bool, false)
        XCTAssertNil(store.object(forKey: "feel.music"))
        XCTAssertNil(store.object(forKey: "feel.haptics"))
    }

    func testTurningMusicOffStoresOnlyThatSwitch() {
        let store = MemoryStore()
        let settings = FeelSettings(store: store)
        settings.music = false
        XCTAssertEqual(store.object(forKey: "feel.music") as? Bool, false)
        XCTAssertNil(store.object(forKey: "feel.sounds"))
        XCTAssertNil(store.object(forKey: "feel.haptics"))
    }

    func testTurningHapticsOffStoresOnlyThatSwitch() {
        let store = MemoryStore()
        let settings = FeelSettings(store: store)
        settings.haptics = false
        XCTAssertEqual(store.object(forKey: "feel.haptics") as? Bool, false)
        XCTAssertNil(store.object(forKey: "feel.sounds"))
        XCTAssertNil(store.object(forKey: "feel.music"))
    }

    func testASwitchTurnedBackOnIsStoredAsOn() {
        let store = MemoryStore()
        let settings = FeelSettings(store: store)
        settings.haptics = false
        settings.haptics = true
        XCTAssertEqual(store.object(forKey: "feel.haptics") as? Bool, true)
    }

    func testStoredOffSwitchesAreReadBack() {
        let store = MemoryStore()
        store.set(false, forKey: "feel.sounds")
        store.set(false, forKey: "feel.music")
        store.set(false, forKey: "feel.haptics")
        let settings = FeelSettings(store: store)
        XCTAssertFalse(settings.soundEffects)
        XCTAssertFalse(settings.music)
        XCTAssertFalse(settings.haptics)
    }

    func testAChoiceSurvivesTheNextLaunch() {
        let store = MemoryStore()
        FeelSettings(store: store).music = false
        let nextLaunch = FeelSettings(store: store)
        XCTAssertFalse(nextLaunch.music)
        XCTAssertTrue(nextLaunch.soundEffects)
        XCTAssertTrue(nextLaunch.haptics)
    }

    func testAValueThatIsNotYesOrNoCountsAsOn() {
        let store = MemoryStore()
        store.set("off", forKey: "feel.sounds")
        XCTAssertTrue(FeelSettings(store: store).soundEffects)
    }

    func testThePhonesSettingsKeepTheSwitches() throws {
        let name = "mergevale-test-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        FeelSettings(store: defaults).soundEffects = false
        let nextLaunch = FeelSettings(store: defaults)
        XCTAssertFalse(nextLaunch.soundEffects)
        XCTAssertTrue(nextLaunch.music)
    }
}
