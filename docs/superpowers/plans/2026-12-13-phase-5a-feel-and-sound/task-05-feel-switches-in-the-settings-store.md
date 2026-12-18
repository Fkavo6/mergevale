### Task 5: Feel switches in the settings store

**Files:**
- Create: `App/Feel/FeelSettings.swift`
- Test: `AppTests/FeelSettingsTests.swift`

- [ ] **Step 1: Write the failing tests**

Create `AppTests/FeelSettingsTests.swift`:

```swift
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
```

- [ ] **Step 2: Run the tests and see them fail**

Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/FeelSettingsTests 2>&1 | tail -30
```

Expected: the build fails. The tail shows `Cannot find 'FeelSettings' in scope` (several times), `Testing cancelled because the build failed.`, `** TEST FAILED **`, and under "The following build commands failed:" the SwiftCompile line for `AppTests/FeelSettingsTests.swift`.

- [ ] **Step 3: Write FeelSettings**

Create `App/Feel/FeelSettings.swift`. `@Observable` keeps the `didSet` observers, and they do not run in `init`, so making the settings stores nothing. This was checked with a small macOS program: after one switch changed, the store held `false` and the observation tracker fired.

```swift
import Foundation
import Observation

/// The three switches in the Settings sheet (phase 5 spec section 4.4): sound effects, music and haptics, all on at
/// first. Each change is kept at once in the settings store (the phone's settings in the app, memory in tests), outside
/// the game save, so Start over keeps the player's choices.
@MainActor
@Observable
final class FeelSettings {
    /// The settings key for the Sound effects switch.
    static let soundEffectsKey = "feel.sounds"
    /// The settings key for the Music switch.
    static let musicKey = "feel.music"
    /// The settings key for the Haptics switch.
    static let hapticsKey = "feel.haptics"

    /// True when the game plays its sound effects.
    var soundEffects: Bool {
        didSet { store.set(soundEffects, forKey: Self.soundEffectsKey) }
    }
    /// True when the game plays its music loop (once one is bundled, decision D10).
    var music: Bool {
        didSet { store.set(music, forKey: Self.musicKey) }
    }
    /// True when the game taps the phone for merges, finished buildings, new levels and refused taps (phase 5 spec
    /// section 4.2).
    var haptics: Bool {
        didSet { store.set(haptics, forKey: Self.hapticsKey) }
    }

    /// Where the switches are kept.
    @ObservationIgnored private let store: KeyValueStore

    /// Reads the switches from `store`. A switch that was never changed has no stored value and counts as on; reading
    /// stores nothing.
    init(store: KeyValueStore) {
        self.store = store
        soundEffects = store.object(forKey: Self.soundEffectsKey) as? Bool ?? true
        music = store.object(forKey: Self.musicKey) as? Bool ?? true
        haptics = store.object(forKey: Self.hapticsKey) as? Bool ?? true
    }
}
```

- [ ] **Step 4: Run the tests and see them pass**

Run:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/FeelSettingsTests 2>&1 | tail -30
```

Expected: `** TEST SUCCEEDED **`, with 10 tests run (FeelSettingsTests).

- [ ] **Step 5: Commit**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Feel/FeelSettings.swift AppTests/FeelSettingsTests.swift && git status --short && git commit -m "App: the feel switches (sound effects, music, haptics), all on at first and kept in the settings store" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

Expected: `git status --short` lists only the two files, both staged (`A `), then the commit is made.

