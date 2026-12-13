# Phase 4B (game clock and notes) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build part 4B of `docs/superpowers/specs/2026-12-13-phase-4-energy-and-game-clock-design.md` (sections 2.4, 2.5, 3, 5 and the 4B parts of 7 to 9): every timer runs on a game clock that reads the time from the studio's web site and counts the phone's time since restart in between, so setting the phone's clock forward does nothing; and a card asks once whether to send local notes for "Energy is full." and "<Building> is finished.".

**Architecture:** All of 4B is in the app; the core already takes every "now" from the app. A new `@MainActor` class `GameClock` gives game time through `now()`, and the app hands `{ gameClock.now() }` to `GameModel(clock:)`, so the model and every existing test keep the closure they use today. `GameClock` sits on three small protocols with fakes in tests: `BootClock` (time since restart, counting sleep, and a restart id), `WebTimeReader` (a HEAD request that reads only the Date line) and `KeyValueStore` (UserDefaults in the app, memory in tests). Notes go through a `NoteCenter` protocol; the model decides when to ask and what to schedule, and a `SystemNoteCenter` talks to `UNUserNotificationCenter`. New model parameters default to "ask nothing, schedule nothing", so no existing test changes.

**Tech Stack:** Swift 5, SwiftUI (iOS 17), UserNotifications, XCTest, XcodeGen.

---

## Ground rules for every task

- Branch `phase-4b`. Never push, merge or rebase. Commit at the end of each task with the message given, ending with these two lines:

```
Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01D2hRLBczL12cZMfq56vJcY
```

- Core tests (4B changes no core code, but run them before each commit): `cd /Users/flynnkavanaugh/Documents/GitHub/mergevale/Packages/MergevaleCore && swift test 2>&1 | grep -E "error:|failed|Executed .* tests" | tail -8` (expect `Executed 273 tests, with 0 failures`).
- App tests (after adding or renaming any file, run `xcodegen generate` first, or the new file is not built):

```
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate -q && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=461422F8-FC96-45C1-B551-232ADC249BE9' -derivedDataPath /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/dd-4b test 2>&1 | grep -E "error:|failed|Executed .* tests|TEST (SUCC|FAIL)" | tail -8
```

  To run one test class while working, add `-only-testing:MergevaleTests/<ClassName>` before `test`.
- Never install anything on the iPhone 17 simulator (UDID 60D753E3-1FFF-44B9-886C-5A5A48798B4B). It holds the owner's save.
- `Mergevale.xcodeproj` and `App/Info.plist` are generated. Never commit them, and never commit anything under `build/` or `.build/`.
- No em dashes or en dashes in code comments or docs. Comments say what the code does in plain words, like the ones around them.
- No existing test changes in 4B. The model's new parameters have defaults (no note center, an in-memory settings store), so every existing test runs as before. If an existing test fails, stop and report it; never edit it to pass.
- The app is Swift 5 language mode with no strict concurrency setting. If the compiler still refuses to pass the main actor closure `{ gameClock.now() }` to `GameModel(clock:)`, mark that parameter and the stored `clock` property `@MainActor () -> Date` and say so in your report. Change nothing else for concurrency.

## Files

| File | What it holds |
| --- | --- |
| `App/Model/KeyValueStore.swift` (new) | `KeyValueStore` protocol, UserDefaults conformance, `MemoryStore` |
| `App/Model/BootClock.swift` (new) | `BootClock` protocol and `SystemBootClock` (time since restart counting sleep, restart id) |
| `App/Model/WebTimeReader.swift` (new) | `WebTimeReader` protocol and `HTTPDateReader` (HEAD request, Date line) |
| `App/Model/GameClock.swift` (new) | The game clock rules (spec 5.1) and the once a minute web check |
| `App/Model/Notifications.swift` (new) | `PlannedNote`, `NoteCenter` protocol, `SystemNoteCenter` |
| `App/Model/GameModel.swift` | `secondsToNextBuildEnd`, the notes card state and answer, `plannedNotes()`, `appWentToBackground()`, `appBecameActive()` |
| `App/Views/NotesAskCard.swift` (new) | The game's own card that asks about notes |
| `App/Views/RootView.swift`, `App/MergevaleApp.swift` | Wiring: the game clock, web checks, the wake loop on game time, the card, background and front |
| `App/Resources/PrivacyInfo.xcprivacy` | Required reason APIs: system boot time (35F9.1) and UserDefaults (CA92.1); the comment |
| `project.yml` | Version 0.4.0, build 1 |
| `AppTests/ClockPartsTests.swift`, `AppTests/GameClockTests.swift`, `AppTests/GameModelClockTests.swift`, `AppTests/GameModelNotesTests.swift`, `AppTests/PrivacyManifestTests.swift` (all new) | App tests |

---

### Task 1: The settings store, the time since restart and the web time reader

**Files:**
- Create: `App/Model/KeyValueStore.swift`
- Create: `App/Model/BootClock.swift`
- Create: `App/Model/WebTimeReader.swift`
- Test: `AppTests/ClockPartsTests.swift`

- [x] **Step 1: Write the failing tests**

Create `AppTests/ClockPartsTests.swift`:

```swift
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
```

- [x] **Step 2: Run the tests to see them fail**

Run the app test command with `-only-testing:MergevaleTests/ClockPartsTests`. Expected: the build fails with `cannot find 'MemoryStore' in scope` (and the same for `SystemBootClock`, `HTTPDateReader`, `KeyValueStore`).

- [x] **Step 3: Write the code**

Create `App/Model/KeyValueStore.swift`:

```swift
import Foundation

/// Where the game clock and the notes card keep small values between launches (phase 4 spec section 5.1): the phone's
/// settings in the app, memory in tests. They live outside the game save, so Start over keeps them.
protocol KeyValueStore: AnyObject {
    func object(forKey defaultName: String) -> Any?
    func set(_ value: Any?, forKey defaultName: String)
}

extension UserDefaults: KeyValueStore {}

/// A store in memory: the model's default, so tests never touch the phone's settings.
final class MemoryStore: KeyValueStore {
    private var values: [String: Any] = [:]

    func object(forKey defaultName: String) -> Any? {
        values[defaultName]
    }

    func set(_ value: Any?, forKey defaultName: String) {
        values[defaultName] = value
    }
}
```

Create `App/Model/BootClock.swift`:

```swift
import Foundation

/// The phone's time since it last started and an id for that start (phase 4 spec section 5.1), behind a protocol so tests
/// use a fake. Changing the phone's clock moves neither.
protocol BootClock {
    /// Seconds since the phone started, still counting while it sleeps.
    func uptime() -> TimeInterval
    /// An id that is new each time the phone restarts, nil when it cannot be read.
    func restartID() -> String?
}

/// The real phone. `CLOCK_MONOTONIC_RAW` keeps counting while the phone sleeps (`ProcessInfo.systemUptime` stops), and
/// `kern.bootsessionuuid` is new at each start. The privacy manifest declares this as system boot time, reason 35F9.1.
struct SystemBootClock: BootClock {
    func uptime() -> TimeInterval {
        TimeInterval(clock_gettime_nsec_np(CLOCK_MONOTONIC_RAW)) / 1_000_000_000
    }

    func restartID() -> String? {
        var size = 0
        guard sysctlbyname("kern.bootsessionuuid", nil, &size, nil, 0) == 0, size > 0 else { return nil }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname("kern.bootsessionuuid", &buffer, &size, nil, 0) == 0 else { return nil }
        let bytes = buffer.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }
        let id = String(decoding: bytes, as: UTF8.self)
        return id.isEmpty ? nil : id
    }
}
```

Create `App/Model/WebTimeReader.swift`:

```swift
import Foundation

/// Reads the time from the Date line of a web answer (phase 4 spec section 5.1), behind a protocol so tests use a fake.
protocol WebTimeReader {
    /// The time in the Date line of the answer from `url`, nil on any failure. The status does not matter: a missing page
    /// has the line too.
    func readTime(from url: URL) async -> Date?
}

/// A HEAD request over HTTPS with no cookies and no cache, given up after 5 seconds. It sends nothing about the player and
/// reads nothing but the Date line.
struct HTTPDateReader: WebTimeReader {
    static let timeout: TimeInterval = 5

    func readTime(from url: URL) async -> Date? {
        let config = URLSessionConfiguration.ephemeral
        config.urlCache = nil
        config.httpCookieStorage = nil
        config.httpShouldSetCookies = false
        config.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        config.timeoutIntervalForRequest = Self.timeout
        config.timeoutIntervalForResource = Self.timeout
        let session = URLSession(configuration: config)
        defer { session.finishTasksAndInvalidate() }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalAndRemoteCacheData, timeoutInterval: Self.timeout)
        request.httpMethod = "HEAD"
        request.httpShouldHandleCookies = false
        guard let answer = try? await session.data(for: request),
              let http = answer.1 as? HTTPURLResponse,
              let line = http.value(forHTTPHeaderField: "Date") else { return nil }
        return Self.parse(line)
    }

    /// The time in a Date line such as "Sun, 13 Dec 2026 15:44:34 GMT", nil when the line is not one.
    static func parse(_ line: String) -> Date? {
        formatter.date(from: line)
    }

    private static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "GMT")
        f.dateFormat = "EEE, dd MMM yyyy HH:mm:ss zzz"
        return f
    }()
}
```

- [x] **Step 4: Run the tests to see them pass**

Run the full app test command. Expected: `** TEST SUCCEEDED **`, 227 tests (222 before), 0 failures. Run the core tests too (273, 0 failures).

- [x] **Step 5: Commit**

```bash
git add App/Model/KeyValueStore.swift App/Model/BootClock.swift App/Model/WebTimeReader.swift AppTests/ClockPartsTests.swift
git commit -m "App: the settings store, the phone's time since restart and the web time reader" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01D2hRLBczL12cZMfq56vJcY"
```

---

### Task 2: The game clock

**Files:**
- Create: `App/Model/GameClock.swift`
- Test: `AppTests/GameClockTests.swift`

- [x] **Step 1: Write the failing tests**

Create `AppTests/GameClockTests.swift`:

```swift
import XCTest
@testable import Mergevale

/// The game clock's rules (phase 4 spec section 5.1) with fake parts: online, offline, a restart, game time ahead of real
/// time, a clock set back, the once a minute web check and the time zone.
@MainActor
final class GameClockTests: XCTestCase {
    private final class Boot: BootClock {
        var up: TimeInterval = 5_000
        var id: String? = "boot-1"
        func uptime() -> TimeInterval { up }
        func restartID() -> String? { id }
    }

    private final class Web: WebTimeReader {
        var date: Date?
        var calls = 0
        var lastURL: URL?
        func readTime(from url: URL) async -> Date? {
            calls += 1
            lastURL = url
            return date
        }
    }

    private final class Phone {
        var now = Date(timeIntervalSinceReferenceDate: 800_000_000)
    }

    private let t0 = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private let boot = Boot()
    private let web = Web()
    private let phone = Phone()
    private let store = MemoryStore()

    private func at(_ seconds: TimeInterval) -> Date { t0.addingTimeInterval(seconds) }

    /// A clock on the shared fakes and store. A second one made later is the app opened again.
    private func makeClock() -> GameClock {
        let phone = self.phone
        return GameClock(boot: boot, web: web, store: store, phoneClock: { phone.now })
    }

    func testWithNothingReadOrSavedItIsThePhonesClock() {
        XCTAssertEqual(makeClock().now(), t0)
    }

    func testAWebReadingBeatsAPhoneClockSetForwardAndRunsOnWithTheTimeSinceRestart() async {
        phone.now = at(3_600)
        web.date = t0
        let clock = makeClock()
        let read = await clock.checkWebTime()
        XCTAssertTrue(read)
        XCTAssertEqual(web.lastURL, GameClock.timeURL)
        XCTAssertEqual(clock.now(), t0)
        boot.up += 120
        phone.now = at(99_999)
        XCTAssertEqual(clock.now(), at(120), "the phone's clock is not read while a reading stands")
    }

    func testOpenedAgainWithoutAReadingItGoesOnFromTheSavedEstimate() async {
        web.date = t0
        let first = makeClock()
        _ = await first.checkWebTime()
        XCTAssertEqual(first.now(), t0)
        // The app is closed, the phone's clock is pushed a day forward, and the app opens 10 minutes later, offline.
        boot.up += 600
        phone.now = at(86_400)
        web.date = nil
        XCTAssertEqual(makeClock().now(), at(600))
    }

    func testARestartFallsBackToThePhonesClock() {
        XCTAssertEqual(makeClock().now(), t0)
        boot.id = "boot-2"
        boot.up = 30
        phone.now = at(5_000)
        XCTAssertEqual(makeClock().now(), at(5_000))
    }

    func testTheTimeSinceRestartGoingBackwardsCountsAsARestart() {
        XCTAssertEqual(makeClock().now(), t0)
        boot.up = 10
        phone.now = at(700)
        XCTAssertEqual(makeClock().now(), at(700))
    }

    func testWithNoRestartIDTheSavedEstimateIsNotTrusted() {
        boot.id = nil
        XCTAssertEqual(makeClock().now(), t0)
        boot.up += 60
        phone.now = at(9_000)
        XCTAssertEqual(makeClock().now(), at(9_000))
    }

    func testGameTimeAheadOfRealTimeStandsStillUntilRealTimeCatchesUp() async {
        // Offline after a restart with the phone's clock an hour ahead: the game runs on that clock.
        phone.now = at(3_600)
        let clock = makeClock()
        XCTAssertEqual(clock.now(), at(3_600))
        // Then a web reading gives the real time.
        web.date = t0
        _ = await clock.checkWebTime()
        XCTAssertEqual(clock.now(), at(3_600), "game time never goes back, so nothing finished is undone")
        boot.up += 1_800
        XCTAssertEqual(clock.now(), at(3_600))
        boot.up += 1_801
        XCTAssertEqual(clock.now(), at(3_601), "real time caught up, so game time moves again")
    }

    func testAPhoneClockSetBackAfterARestartStandsStill() {
        XCTAssertEqual(makeClock().now(), t0)
        boot.id = "boot-2"
        boot.up = 30
        phone.now = at(-1_000)
        XCTAssertEqual(makeClock().now(), t0)
    }

    func testAFailedWebCheckIsSilentAndChangesNothing() async {
        web.date = nil
        let clock = makeClock()
        let read = await clock.checkWebTime()
        XCTAssertFalse(read)
        XCTAssertEqual(clock.now(), t0)
    }

    func testTheWebIsCheckedAtMostOnceAMinute() async {
        web.date = t0
        let clock = makeClock()
        _ = await clock.checkWebTime()
        boot.up += 59
        let tooSoon = await clock.checkWebTime()
        XCTAssertFalse(tooSoon)
        XCTAssertEqual(web.calls, 1)
        boot.up += 1
        let read = await clock.checkWebTime()
        XCTAssertTrue(read)
        XCTAssertEqual(web.calls, 2)
    }

    func testTheTimeZoneDoesNotMoveTheClock() {
        let clock = makeClock()
        let before = clock.now()
        let saved = NSTimeZone.default
        defer { NSTimeZone.default = saved }
        NSTimeZone.default = TimeZone(identifier: "Pacific/Kiritimati")!
        XCTAssertEqual(clock.now(), before)
    }

    func testTheTimeComesFromTheStudioSite() {
        XCTAssertEqual(GameClock.timeURL.absoluteString, "https://www.dunewaterstudio.com/mergevale/")
        XCTAssertEqual(GameClock.checkGap, 60)
    }
}
```

- [x] **Step 2: Run the tests to see them fail**

Run the app test command with `-only-testing:MergevaleTests/GameClockTests`. Expected: the build fails with `cannot find 'GameClock' in scope`.

- [x] **Step 3: Write the code**

Create `App/Model/GameClock.swift`:

```swift
import Foundation

/// The game clock (phase 4 spec section 5.1). Every timer runs on it instead of the phone's clock, so setting the phone's
/// clock forward does not finish builds or fill energy. Game time is the later of the last game time used and the best
/// estimate of real time, so it never goes back; when it got ahead of real time it stands still until real time catches
/// up. The best estimate, first that applies:
/// 1. the last web reading in this run, plus the time since restart that passed since it came;
/// 2. the estimate saved last time, plus the time since restart that passed since then, when the phone has not restarted
///    (same restart id, and the time since restart has not gone backwards);
/// 3. the phone's clock.
/// What it remembers sits in the settings store, not in the game save, so Start over keeps it.
@MainActor
final class GameClock {
    /// The page whose Date line gives the time: the studio's site (spec section 2.4). Every path answers with the line,
    /// even one with no page yet.
    static let timeURL = URL(string: "https://www.dunewaterstudio.com/mergevale/")!
    /// The least time between two web checks (spec section 3).
    static let checkGap: TimeInterval = 60

    /// The settings store keys. Times are seconds since the reference date.
    enum Key {
        static let gameTime = "clock.gameTime"
        static let estimate = "clock.estimate"
        static let estimateUptime = "clock.estimateUptime"
        static let restartID = "clock.restartID"
    }

    private let boot: BootClock
    private let web: WebTimeReader
    private let store: KeyValueStore
    private let phoneClock: () -> Date
    /// The last web reading in this run and the time since restart when it came. A restart ends the run, so both belong to
    /// the same start of the phone.
    private var reading: (date: Date, uptime: TimeInterval)?
    /// The time since restart when the last web check began, for the once a minute limit.
    private var lastCheck: TimeInterval?

    init(boot: BootClock, web: WebTimeReader, store: KeyValueStore, phoneClock: @escaping () -> Date = { Date() }) {
        self.boot = boot
        self.web = web
        self.store = store
        self.phoneClock = phoneClock
    }

    /// The clock the app runs on: the real phone, the studio's site and the phone's settings.
    static func live() -> GameClock {
        GameClock(boot: SystemBootClock(), web: HTTPDateReader(), store: UserDefaults.standard)
    }

    /// Game time now. It is remembered with the estimate it came from, so the next call and the next launch go on from
    /// here.
    func now() -> Date {
        let uptime = boot.uptime()
        let restartID = boot.restartID()
        let estimate = bestEstimate(uptime: uptime, restartID: restartID)
        let game = savedDate(Key.gameTime).map { max($0, estimate) } ?? estimate
        store.set(game.timeIntervalSinceReferenceDate, forKey: Key.gameTime)
        store.set(estimate.timeIntervalSinceReferenceDate, forKey: Key.estimate)
        store.set(uptime, forKey: Key.estimateUptime)
        store.set(restartID, forKey: Key.restartID)
        return game
    }

    /// Reads the time from the web, at most once a minute. True when a reading came in, so the game can catch up to it. A
    /// failure is silent: the clock goes on as before.
    @discardableResult
    func checkWebTime() async -> Bool {
        let started = boot.uptime()
        if let lastCheck, started - lastCheck < Self.checkGap {
            return false
        }
        lastCheck = started
        guard let date = await web.readTime(from: Self.timeURL) else { return false }
        reading = (date, boot.uptime())
        return true
    }

    /// The best estimate of real time (see the type's comment). A saved estimate is trusted only with a restart id to
    /// compare: with none, the phone's clock is used until a web reading comes.
    private func bestEstimate(uptime: TimeInterval, restartID: String?) -> Date {
        if let reading, uptime >= reading.uptime {
            return reading.date.addingTimeInterval(uptime - reading.uptime)
        }
        if let saved = savedDate(Key.estimate),
           let savedUptime = store.object(forKey: Key.estimateUptime) as? Double,
           uptime >= savedUptime,
           let restartID,
           store.object(forKey: Key.restartID) as? String == restartID {
            return saved.addingTimeInterval(uptime - savedUptime)
        }
        return phoneClock()
    }

    private func savedDate(_ key: String) -> Date? {
        (store.object(forKey: key) as? Double).map(Date.init(timeIntervalSinceReferenceDate:))
    }
}
```

- [x] **Step 4: Run the tests to see them pass**

Run the full app test command. Expected: `** TEST SUCCEEDED **`, 239 tests, 0 failures.

- [x] **Step 5: Commit**

```bash
git add App/Model/GameClock.swift AppTests/GameClockTests.swift
git commit -m "App: the game clock (web time, time since restart, never going back)" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01D2hRLBczL12cZMfq56vJcY"
```

---

### Task 3: Every timer runs on the game clock

**Files:**
- Modify: `App/Model/GameModel.swift` (the `clock` comment; new `secondsToNextBuildEnd`)
- Modify: `App/MergevaleApp.swift`
- Modify: `App/Views/RootView.swift`
- Test: `AppTests/GameModelClockTests.swift`

- [x] **Step 1: Write the failing tests**

Create `AppTests/GameModelClockTests.swift`:

```swift
import MergevaleCore
import XCTest
@testable import Mergevale

/// The model on the game clock (phase 4 spec section 5.1): the wait for the next build end is counted in game time, and a
/// phone clock pushed past a build's end does not finish it.
@MainActor
final class GameModelClockTests: XCTestCase {
    private var folder: URL!
    private let real = Date(timeIntervalSince1970: 3_000_000)

    private final class Boot: BootClock {
        var up: TimeInterval = 1_000
        func uptime() -> TimeInterval { up }
        func restartID() -> String? { "boot-1" }
    }

    private final class Web: WebTimeReader {
        var date: Date?
        func readTime(from url: URL) async -> Date? { date }
    }

    private final class Phone {
        var now = Date(timeIntervalSince1970: 3_000_000)
    }

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: folder)
    }

    private var saveURL: URL { folder.appendingPathComponent("save.json") }

    private func cottage(id: Int, at origin: Coord) -> Building {
        var b = Building(id: id, kind: .cottage, origin: origin)
        b.parts = Catalog.building(.cottage).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        return b
    }

    /// A town with its first cottage finished, energy on and full, and a second cottage being built that ends 15 minutes
    /// after `real`. Written as the save.
    private func writeTownWithACottageBeingBuilt() throws {
        var g = GameState.newGame()
        var first = cottage(id: 1, at: Coord(1, 6))
        first.isFinished = true
        first.earningSince = real
        var second = cottage(id: 2, at: Coord(4, 6))
        second.buildEndsAt = real.addingTimeInterval(900)
        g.town.buildings = [first, second]
        g.town.nextBuildingID = 3
        g.energy = Energy.full(at: real)
        try JSONEncoder().encode(g).write(to: saveURL)
    }

    func testTheWaitForTheNextBuildEndIsReadFromTheModelsClock() throws {
        try writeTownWithACottageBeingBuilt()
        let phone = Phone()
        let model = GameModel(saveURL: saveURL, clock: { phone.now })
        XCTAssertEqual(model.secondsToNextBuildEnd, 900)
        phone.now = real.addingTimeInterval(300)
        XCTAssertEqual(model.secondsToNextBuildEnd, 600)
        phone.now = real.addingTimeInterval(900)
        model.catchUp()
        XCTAssertNil(model.secondsToNextBuildEnd)
    }

    func testAPhoneClockPushedPastABuildsEndDoesNotFinishIt() async throws {
        try writeTownWithACottageBeingBuilt()
        let boot = Boot()
        let web = Web()
        web.date = real
        let phone = Phone()
        phone.now = real.addingTimeInterval(7_200)
        let gameClock = GameClock(boot: boot, web: web, store: MemoryStore(), phoneClock: { phone.now })
        _ = await gameClock.checkWebTime()
        let model = GameModel(saveURL: saveURL, clock: { gameClock.now() })
        XCTAssertEqual(model.state.town.building(id: 2)?.buildState, .beingBuilt(endsAt: real.addingTimeInterval(900)))
        XCTAssertEqual(model.secondsToNextBuildEnd, 900)
        XCTAssertNil(model.notice)
        boot.up += 900
        model.catchUp()
        XCTAssertEqual(model.state.town.building(id: 2)?.isFinished, true)
        XCTAssertEqual(model.notice?.text, "Cottage finished!")
    }
}
```

- [x] **Step 2: Run the tests to see them fail**

Run the app test command with `-only-testing:MergevaleTests/GameModelClockTests`. Expected: the build fails with `value of type 'GameModel' has no member 'secondsToNextBuildEnd'`.

- [x] **Step 3: Write the code**

In `App/Model/GameModel.swift`, change the comment above `clock`:

```swift
    /// Where "now" comes from: the game clock in the app (`GameClock`, phase 4 spec section 5.1), a fixed clock in tests.
    @ObservationIgnored private let clock: () -> Date
```

and just below `var nextBuildEnd: Date? { state.nextBuildEnd }` add:

```swift
    /// Game seconds until the next build end, nil when no build is under way. The app sleeps that long and catches up; if
    /// game time stood still meanwhile (it got ahead of real time), the build is not due yet and the app waits again.
    var secondsToNextBuildEnd: TimeInterval? {
        nextBuildEnd.map { $0.timeIntervalSince(clock()) }
    }
```

Replace `App/MergevaleApp.swift` with:

```swift
import SwiftUI

@main
struct MergevaleApp: App {
    /// The game clock every timer runs on (phase 4 spec section 5.1).
    @State private var gameClock: GameClock
    @State private var model: GameModel

    init() {
        let clock = GameClock.live()
        _gameClock = State(initialValue: clock)
        _model = State(initialValue: GameModel(clock: { clock.now() }))
    }

    var body: some Scene {
        WindowGroup {
            RootView(model: model, gameClock: gameClock)
        }
    }
}
```

In `App/Views/RootView.swift`:

1. Below `let model: GameModel` add:

```swift
    /// The game clock, read from the web when the app opens and when it comes back to the front (phase 4 spec section 3).
    let gameClock: GameClock
```

2. Replace the `.onChange(of: scenePhase)` block and the `.task(id: model.nextBuildEnd)` block with:

```swift
        // Builds that ended while the app was in the background are reported when it comes back, and the time is read
        // from the web again.
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                model.catchUp()
                Task { await readWebTime() }
            }
        }
        // The first open reads the time from the web too. The once a minute limit stops a second read when the scene
        // also turns active.
        .task { await readWebTime() }
        // Wakes at the next build end, counted in game time. A new end restarts the task. The loop covers a wake before the
        // end (game time stood still): it waits again. The wait is capped at an hour, so a bad saved end cannot overflow
        // the sleep.
        .task(id: model.nextBuildEnd) {
            while let left = model.secondsToNextBuildEnd, !Task.isCancelled {
                let wait = min(max(0, left), 3600) + 0.5
                try? await Task.sleep(for: .seconds(wait))
                guard !Task.isCancelled else { return }
                model.catchUp()
            }
        }
```

3. Add this method below `body`:

```swift
    /// Reads the time from the web (at most once a minute, silent on failure). When a reading came in, the town catches up
    /// to it, since game time may have moved.
    private func readWebTime() async {
        if await gameClock.checkWebTime() {
            model.catchUp()
        }
    }
```

- [x] **Step 4: Run the tests to see them pass**

Run the full app test command. Expected: `** TEST SUCCEEDED **`, 241 tests, 0 failures. Also build the app on its own once to be sure the app target compiles: `xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=461422F8-FC96-45C1-B551-232ADC249BE9' -derivedDataPath build/dd-4b build 2>&1 | grep -E "error:|BUILD (SUCC|FAIL)" | tail -5` (expect `BUILD SUCCEEDED`).

- [x] **Step 5: Commit**

```bash
git add App/Model/GameModel.swift App/MergevaleApp.swift App/Views/RootView.swift AppTests/GameModelClockTests.swift
git commit -m "App: every timer runs on the game clock; the time is read from the web on opening and coming back" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01D2hRLBczL12cZMfq56vJcY"
```

---

### Task 4: Notes through the model

**Files:**
- Create: `App/Model/Notifications.swift`
- Modify: `App/Model/GameModel.swift`
- Test: `AppTests/GameModelNotesTests.swift`

- [x] **Step 1: Write the failing tests**

Create `AppTests/GameModelNotesTests.swift`:

```swift
import MergevaleCore
import XCTest
@testable import Mergevale

/// Notes through the model (phase 4 spec sections 3 and 5.2): the card asks once, the first time energy runs out or a
/// timed build starts; news waits under it; going to the background plans the notes; coming back removes them.
@MainActor
final class GameModelNotesTests: XCTestCase {
    private var folder: URL!
    private final class Clock {
        var now = Date(timeIntervalSince1970: 3_000_000)
    }
    private final class FakeNotes: NoteCenter {
        var systemAsks = 0
        var scheduled: [[PlannedNote]] = []
        var removals = 0
        func askSystem() { systemAsks += 1 }
        func scheduleIfAllowed(_ notes: [PlannedNote]) { scheduled.append(notes) }
        func removeAll() { removals += 1 }
    }
    private let clock = Clock()
    private let notes = FakeNotes()
    private let store = MemoryStore()
    private let wall = Item(chain: .lumber, tier: 6)
    private let foundation = Item(chain: .stone, tier: 6)
    private let roof = Item(chain: .roofing, tier: 6)

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: folder)
    }

    // MARK: Helpers

    private var saveURL: URL { folder.appendingPathComponent("save.json") }

    /// A model on `state` with the fake note center and the shared settings store. A second one made later is the app
    /// opened again.
    private func makeModel(_ state: GameState) throws -> GameModel {
        try JSONEncoder().encode(state).write(to: saveURL)
        let clock = self.clock
        return GameModel(saveURL: saveURL, clock: { clock.now }, notes: notes, settings: store)
    }

    private func parts(_ kind: BuildingKind) -> [Item] {
        Catalog.building(kind).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
    }

    /// Puts a blueprint of `kind` at `origin` and fills it with `partsIn` parts through the core, at the clock's time. The
    /// parts not put in stay in storage, so the model can put them in. Returns the blueprint's id.
    @discardableResult
    private func addBlueprint(_ kind: BuildingKind, at origin: Coord, partsIn: Int, to g: inout GameState) -> Int {
        g.storage = parts(kind)
        guard case .placed(let id) = g.placeBlueprint(kind, at: origin) else {
            XCTFail("the blueprint did not fit")
            return 0
        }
        for _ in 0..<partsIn { _ = g.addPart(fromStorage: 0, now: clock.now) }
        return id
    }

    /// A new game with its first cottage (id 1) finished at (1, 6), so energy is on and the next cottage takes 15 minutes.
    private func gameWithFirstCottage() -> GameState {
        var g = GameState.newGame()
        addBlueprint(.cottage, at: Coord(1, 6), partsIn: 4, to: &g)
        return g
    }

    /// `gameWithFirstCottage()` with energy at `points`, counted from `countedSecondsAgo` before now.
    private func game(energy points: Int, countedSecondsAgo: TimeInterval = 0) -> GameState {
        var g = gameWithFirstCottage()
        g.energy = Energy(points: points, countedSince: clock.now.addingTimeInterval(-countedSecondsAgo))
        return g
    }

    private var askedFlag: Bool? { store.object(forKey: GameModel.notesAskedKey) as? Bool }

    // MARK: The card

    func testRunningOutOfEnergyOpensTheCardAndNotNowAsksNothingMore() throws {
        let model = try makeModel(game(energy: 0, countedSecondsAgo: 28))
        model.tapCell(GameState.toolShedStart)
        XCTAssertTrue(model.isAskingAboutNotes)
        XCTAssertEqual(model.notice?.text, "Out of energy. 1 more in 1 min 32 s.")
        model.answerNotesAsk(yes: false)
        XCTAssertFalse(model.isAskingAboutNotes)
        XCTAssertEqual(notes.systemAsks, 0)
        XCTAssertEqual(askedFlag, true)
        XCTAssertEqual(model.notice?.text, "Out of energy. 1 more in 1 min 32 s.", "the banner under the card is still there")
        model.tapCell(GameState.toolShedStart)
        XCTAssertFalse(model.isAskingAboutNotes, "the card asks once")
    }

    func testYesShowsTheSystemPrompt() throws {
        let model = try makeModel(game(energy: 0, countedSecondsAgo: 28))
        model.tapCell(GameState.toolShedStart)
        model.answerNotesAsk(yes: true)
        XCTAssertEqual(notes.systemAsks, 1)
        XCTAssertFalse(model.isAskingAboutNotes)
        XCTAssertEqual(askedFlag, true)
    }

    func testATimedBuildStartingOpensTheCard() throws {
        var g = gameWithFirstCottage()
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 3, to: &g)
        let model = try makeModel(g)
        model.tapStorage(0)
        model.tapTownTile(Coord(4, 6))
        XCTAssertEqual(model.notice?.text, "The cottage is being built. Ready in 15 min.")
        XCTAssertTrue(model.isAskingAboutNotes)
    }

    func testTheFirstCottageFinishingAtOnceDoesNotOpenTheCard() throws {
        var g = GameState.newGame()
        addBlueprint(.cottage, at: Coord(1, 6), partsIn: 3, to: &g)
        let model = try makeModel(g)
        model.tapStorage(0)
        model.tapTownTile(Coord(1, 6))
        XCTAssertEqual(model.state.town.building(id: 1)?.isFinished, true)
        XCTAssertFalse(model.isAskingAboutNotes)
    }

    func testWithoutANoteCenterTheCardNeverOpens() throws {
        try JSONEncoder().encode(game(energy: 0)).write(to: saveURL)
        let clock = self.clock
        let model = GameModel(saveURL: saveURL, clock: { clock.now })
        model.tapCell(GameState.toolShedStart)
        XCTAssertFalse(model.isAskingAboutNotes)
        model.appWentToBackground()
        model.appBecameActive()
    }

    func testTheCardIsNotAskedAgainAfterStartOverOrOpeningTheAppAgain() throws {
        let model = try makeModel(game(energy: 0, countedSecondsAgo: 28))
        model.tapCell(GameState.toolShedStart)
        model.answerNotesAsk(yes: true)
        model.newGame()
        XCTAssertEqual(askedFlag, true, "Start over keeps the answer")
        let again = try makeModel(game(energy: 0, countedSecondsAgo: 28))
        again.tapCell(GameState.toolShedStart)
        XCTAssertFalse(again.isAskingAboutNotes)
        XCTAssertEqual(notes.systemAsks, 1)
    }

    func testNewsThatComesUnderTheCardWaitsAndTheCoveredBannerComesBackAfterIt() throws {
        var g = game(energy: 0, countedSecondsAgo: 28)
        let id = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        if let i = g.town.buildings.firstIndex(where: { $0.id == id }) {
            g.town.buildings[i].buildEndsAt = clock.now.addingTimeInterval(30)
        }
        let model = try makeModel(g)
        model.tapCell(GameState.toolShedStart)
        XCTAssertTrue(model.isAskingAboutNotes)
        clock.now = clock.now.addingTimeInterval(31)
        model.catchUp()
        XCTAssertEqual(model.notice?.text, "Out of energy. 1 more in 1 min 32 s.", "the finish waits under the card")
        model.answerNotesAsk(yes: false)
        XCTAssertEqual(model.notice?.text, "Cottage finished! Out of energy. 1 more in 1 min 32 s.")
    }

    // MARK: Background and front

    func testGoingToTheBackgroundPlansEnergyAndEveryBuildInTheOrderTheyFinish() throws {
        var g = gameWithFirstCottage()
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        g.ownedBlueprints = [.warehouse]
        addBlueprint(.warehouse, at: Coord(0, 0), partsIn: 7, to: &g)
        g.energy = Energy(points: 57, countedSince: clock.now.addingTimeInterval(-28))
        let model = try makeModel(g)
        XCTAssertEqual(model.state.town.building(id: 2)?.buildState, .beingBuilt(endsAt: clock.now.addingTimeInterval(900)))
        XCTAssertEqual(model.state.town.building(id: 3)?.buildState, .waitingForBuilder)
        model.appWentToBackground()
        XCTAssertEqual(notes.scheduled, [[
            PlannedNote(id: "energy", text: "Energy is full.", after: 92 + 42 * 120),
            PlannedNote(id: "build-2", text: "Cottage is finished.", after: 900),
            PlannedNote(id: "build-3", text: "Warehouse is finished.", after: 900 + 3600),
        ]])
    }

    func testFullEnergyAndNoBuildsPlanNoNotes() throws {
        let model = try makeModel(game(energy: 100))
        XCTAssertEqual(model.plannedNotes(), [])
        model.appWentToBackground()
        XCTAssertEqual(notes.scheduled, [[]])
    }

    func testComingBackRemovesEveryNoteAndTellsWhatFinished() throws {
        var g = gameWithFirstCottage()
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        let model = try makeModel(g)
        clock.now = clock.now.addingTimeInterval(901)
        model.appBecameActive()
        XCTAssertEqual(notes.removals, 1)
        XCTAssertEqual(model.notice?.text, "Cottage finished!")
    }
}
```

- [x] **Step 2: Run the tests to see them fail**

Run the app test command with `-only-testing:MergevaleTests/GameModelNotesTests`. Expected: the build fails with `cannot find type 'NoteCenter' in scope` and `extra arguments 'notes', 'settings'`.

- [x] **Step 3: Write the code**

Create `App/Model/Notifications.swift`:

```swift
import Foundation
import UserNotifications

/// One note to schedule: its id, what it says and how many seconds from now it shows.
struct PlannedNote: Equatable, Sendable {
    let id: String
    let text: String
    let after: TimeInterval
}

/// Local notes (phase 4 spec section 5.2) behind a protocol, so tests use a fake.
protocol NoteCenter: AnyObject {
    /// Shows the system's own prompt. Called only after a yes on the game's card.
    func askSystem()
    /// Replaces every scheduled note with `notes` when the system allows notes; does nothing when it does not.
    func scheduleIfAllowed(_ notes: [PlannedNote])
    /// Removes every scheduled note and every note already shown.
    func removeAll()
}

/// The system's notification center. Notes have text and the default sound, and no badge.
final class SystemNoteCenter: NoteCenter {
    private let center = UNUserNotificationCenter.current()

    func askSystem() {
        center.requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    func scheduleIfAllowed(_ notes: [PlannedNote]) {
        let center = self.center
        center.getNotificationSettings { settings in
            guard settings.authorizationStatus == .authorized else { return }
            center.removeAllPendingNotificationRequests()
            for note in notes {
                let content = UNMutableNotificationContent()
                content.body = note.text
                content.sound = .default
                // The system refuses a gap of 0 or less, so a note that is due shows after 1 second.
                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, note.after), repeats: false)
                center.add(UNNotificationRequest(identifier: note.id, content: content, trigger: trigger))
            }
        }
    }

    func removeAll() {
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
    }
}
```

In `App/Model/GameModel.swift`:

1. Below `private(set) var townMode: TownMode = .idle` add:

```swift
    /// True while the game's own card asks whether to send notes (phase 4 spec section 5.2).
    private(set) var isAskingAboutNotes = false
```

2. Below the `calendar` property add:

```swift
    /// Schedules and removes local notes; nil in tests that do not look at notes, so nothing asks or schedules there.
    @ObservationIgnored private let notes: NoteCenter?
    /// Where "the notes card has asked" is kept: the phone's settings in the app, memory in tests. Outside the game save,
    /// so Start over does not ask again.
    @ObservationIgnored private let settings: KeyValueStore
    /// The settings key for "the notes card has asked".
    static let notesAskedKey = "notes.asked"
    /// The banner showing when the notes card opened, shown again when it closes so it is not lost under the card.
    @ObservationIgnored private var noticeAtAsk: Notice?
```

3. Change `init` to take and store the two new values (the rest of the body stays):

```swift
    init(
        saveURL: URL = GameModel.defaultSaveURL(),
        clock: @escaping () -> Date = { Date() },
        calendar: Calendar = .autoupdatingCurrent,
        notes: NoteCenter? = nil,
        settings: KeyValueStore = MemoryStore()
    ) {
        self.saveURL = saveURL
        self.clock = clock
        self.calendar = calendar
        self.notes = notes
        self.settings = settings
        rng = SeededRNG(seed: UInt64.random(in: 0...UInt64.max))
        state = GameModel.loadOrStartNew(from: saveURL)
        // Builds that ended while the app was closed finish now, and milestones that reading a save no longer hands out
        // are handed out (phase 3 spec section 4.3). The banner is the first thing the player sees.
        catchUp()
    }
```

4. In `tapCell`, the `.outOfEnergy` case becomes:

```swift
            case .outOfEnergy(let nextIn):
                show(.notAllowed, EnergyText.outOfEnergy(nextIn: nextIn))
                askAboutNotesIfDue()
```

5. In `putPart(_:now:)`, the `.allPartsIn` case becomes (the first branch is unchanged):

```swift
        case .allPartsIn(let id, let found):
            if found.finished.contains(id) {
                // The town's first cottage takes no time, so it is finished already.
                if let text = newsText(found) { show(.townNews, text) }
            } else if let spec = state.town.building(id: id)?.spec,
                      case .beingBuilt(let endsAt)? = state.town.building(id: id)?.buildState {
                show(.townNews, "The \(spec.nameInSentence) is being built. Ready in \(BuildTime.short(endsAt.timeIntervalSince(now))).")
                askAboutNotesIfDue()
            } else {
                let name = state.town.building(id: id)?.spec.nameInSentence ?? "building"
                show(.townNews, "All parts are in. The \(name) waits for a builder.")
                // A building that waits means another one is being built, so a timed build is under way.
                askAboutNotesIfDue()
            }
            save()
```

6. Add a new section just above `// MARK: Shop`:

```swift
    // MARK: Notes

    /// Opens the notes card the first time energy runs out or a timed build starts (phase 4 spec section 3). It asks once
    /// ever: the answer is kept in the settings store. With no note center, or while another cover is open, it does not
    /// ask; it asks the next time one of the two happens.
    private func askAboutNotesIfDue() {
        guard notes != nil, !isAskingAboutNotes, !isCovered,
              settings.object(forKey: Self.notesAskedKey) as? Bool != true else { return }
        noticeAtAsk = notice
        isAskingAboutNotes = true
        setCovered(true)
    }

    /// The answer on the notes card: Yes shows the system's prompt, Not now shows nothing more (spec section 5.2). Either
    /// way the card does not come back. The banner the card covered is shown again when it timed out meanwhile or when news
    /// waited under the card (the news then comes first), so neither goes unseen.
    func answerNotesAsk(yes: Bool) {
        guard isAskingAboutNotes else { return }
        isAskingAboutNotes = false
        settings.set(true, forKey: Self.notesAskedKey)
        if yes {
            notes?.askSystem()
        }
        if let covered = noticeAtAsk, notice?.id != covered.id || heldNews != nil {
            show(covered.kind, covered.text)
        }
        noticeAtAsk = nil
        setCovered(false)
    }

    /// The notes to schedule when the app goes to the background (spec section 5.2): "Energy is full." when energy is on
    /// and below 100, at the game time it fills, then "<Building> is finished." for every build under way or waiting, at
    /// the moment it would finish, found by catching up a copy of the game one build end at a time. Each fires after its
    /// game-time gap from now. Read without changing the game.
    func plannedNotes() -> [PlannedNote] {
        let now = clock()
        var planned: [PlannedNote] = []
        if let full = state.energy?.secondsToFull(at: now) {
            planned.append(PlannedNote(id: "energy", text: "Energy is full.", after: full))
        }
        var copy = state
        copy.catchUp(now: now)
        // At most one step per building, with room to spare; the loop always ends since each step finishes a build.
        var steps = 0
        while let end = copy.nextBuildEnd, steps < 20 {
            steps += 1
            for id in copy.catchUp(now: end).finished {
                guard let kind = copy.town.building(id: id)?.kind else { continue }
                planned.append(PlannedNote(
                    id: "build-\(id)",
                    text: "\(Catalog.building(kind).name) is finished.",
                    after: end.timeIntervalSince(now)
                ))
            }
        }
        return planned
    }

    /// The app went to the background: the notes are scheduled, if the system allows them.
    func appWentToBackground() {
        notes?.scheduleIfAllowed(plannedNotes())
    }

    /// The app opened or came back to the front: notes left from the last time are removed, and the town catches up.
    func appBecameActive() {
        notes?.removeAll()
        catchUp()
    }
```

- [x] **Step 4: Run the tests to see them pass**

Run the full app test command. Expected: `** TEST SUCCEEDED **`, 251 tests, 0 failures, and no existing test changed.

- [x] **Step 5: Commit**

```bash
git add App/Model/Notifications.swift App/Model/GameModel.swift AppTests/GameModelNotesTests.swift
git commit -m "App: the notes card asks once; going to the background plans the notes, coming back removes them" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01D2hRLBczL12cZMfq56vJcY"
```

---

### Task 5: The notes card on screen

**Files:**
- Create: `App/Views/NotesAskCard.swift`
- Modify: `App/Views/RootView.swift`, `App/MergevaleApp.swift`
- Test: `AppTests/GameModelNotesTests.swift` (one more test)

- [x] **Step 1: Write the failing test**

Add to the end of `GameModelNotesTests` (inside the class):

```swift
    func testTheCardAsksInTheSpecsWords() {
        XCTAssertEqual(NotesAskCard.question, "Get a note when energy is full or a build finishes?")
        XCTAssertEqual(NotesAskCard.yes, "Yes")
        XCTAssertEqual(NotesAskCard.notNow, "Not now")
    }
```

- [x] **Step 2: Run the test to see it fail**

Run the app test command with `-only-testing:MergevaleTests/GameModelNotesTests`. Expected: the build fails with `cannot find 'NotesAskCard' in scope`.

- [x] **Step 3: Write the code**

Create `App/Views/NotesAskCard.swift`:

```swift
import SwiftUI

/// The game's own card that asks once whether to send notes (phase 4 spec section 5.2): "Yes" shows the system's prompt,
/// "Not now" closes it. It covers both screens and the tab bar, so nothing under it can be tapped until it is answered.
/// The text grows with the reader's text size; when the card is taller than the screen it scrolls.
struct NotesAskCard: View {
    let model: GameModel
    @AccessibilityFocusState private var questionFocused: Bool

    static let question = "Get a note when energy is full or a build finishes?"
    static let yes = "Yes"
    static let notNow = "Not now"

    var body: some View {
        ZStack {
            // Dims the game and takes the taps meant for it.
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture {}
                .accessibilityHidden(true)
            ViewThatFits(in: .vertical) {
                card
                ScrollView { card }
            }
            .frame(maxWidth: 420)
            .padding(24)
        }
        .onAppear { questionFocused = true }
    }

    private var card: some View {
        VStack(spacing: 16) {
            Image(systemName: "bell.fill")
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(Palette.newGame)
                .accessibilityHidden(true)
            Text(Self.question)
                .font(Typeface.scaled(Typeface.bold, size: 20, relativeTo: .title3))
                .foregroundStyle(Palette.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($questionFocused)
            Button {
                model.answerNotesAsk(yes: true)
            } label: {
                Text(Self.yes)
                    .font(Typeface.scaled(Typeface.bold, size: 17, relativeTo: .headline))
                    .foregroundStyle(Palette.ink)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(LinearGradient(colors: [Palette.bannerTop, Palette.bannerBottom], startPoint: .top, endPoint: .bottom))
                            .shadow(color: .black.opacity(0.2), radius: 4, y: 3)
                    )
            }
            .buttonStyle(.plain)
            Button {
                model.answerNotesAsk(yes: false)
            } label: {
                Text(Self.notNow)
                    .font(Typeface.scaled(Typeface.bold, size: 16, relativeTo: .callout))
                    .foregroundStyle(Palette.newGame)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(20)
        .background { FrostedPanel(cornerRadius: 20) }
        // VoiceOver stays inside the card until it is answered.
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
    }
}
```

In `App/Views/RootView.swift`:

1. Below `.tint(Palette.newGame)` add:

```swift
        // The notes card covers both screens and the tab bar while it asks (phase 4 spec section 5.2).
        .overlay {
            if model.isAskingAboutNotes {
                NotesAskCard(model: model)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.2), value: model.isAskingAboutNotes)
```

2. Replace the `.onChange(of: scenePhase)` block and the `.task { await readWebTime() }` line from Task 3 with:

```swift
        // Coming back to the front removes the notes, reports builds that ended meanwhile and reads the time from the web
        // again. Going to the background schedules the notes.
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                model.appBecameActive()
                Task { await readWebTime() }
            case .background:
                model.appWentToBackground()
            default:
                break
            }
        }
        // The first open does the same as coming back. Catching up twice finds nothing the second time, and the once a
        // minute limit stops a second web read when the scene also turns active.
        .task {
            model.appBecameActive()
            await readWebTime()
        }
```

In `App/MergevaleApp.swift`, the model line in `init` becomes:

```swift
        _model = State(initialValue: GameModel(
            clock: { clock.now() },
            notes: SystemNoteCenter(),
            settings: UserDefaults.standard
        ))
```

- [x] **Step 4: Run the tests to see them pass**

Run the full app test command. Expected: `** TEST SUCCEEDED **`, 252 tests, 0 failures.

- [x] **Step 5: Commit**

```bash
git add App/Views/NotesAskCard.swift App/Views/RootView.swift App/MergevaleApp.swift AppTests/GameModelNotesTests.swift
git commit -m "App: the notes card on screen; notes scheduled in the background and removed on coming back" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01D2hRLBczL12cZMfq56vJcY"
```

---

### Task 6: The privacy manifest and the version

**Files:**
- Modify: `App/Resources/PrivacyInfo.xcprivacy`
- Modify: `project.yml`
- Test: `AppTests/PrivacyManifestTests.swift`

The app now reads the time since restart (system boot time) and keeps values in UserDefaults. Both are Apple "required reason" API categories, so the manifest declares both: 35F9.1 (time between events in the app, timers) and CA92.1 (the app's own settings, read only by the app).

- [x] **Step 1: Write the failing test**

Create `AppTests/PrivacyManifestTests.swift`:

```swift
import XCTest
@testable import Mergevale

/// The privacy manifest inside the app (phase 4 spec section 5.1): no tracking, no data collected, and a reason for each
/// required reason API the game clock uses. These run in the app (hosted tests), so `Bundle.main` is the app.
final class PrivacyManifestTests: XCTestCase {
    private func manifest() throws -> [String: Any] {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"), "the manifest is bundled")
        let plist = try PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil)
        return try XCTUnwrap(plist as? [String: Any])
    }

    private func reasons(for category: String) throws -> [String] {
        let types = try XCTUnwrap(manifest()["NSPrivacyAccessedAPITypes"] as? [[String: Any]])
        let entry = try XCTUnwrap(types.first { $0["NSPrivacyAccessedAPIType"] as? String == category }, "\(category) is declared")
        return try XCTUnwrap(entry["NSPrivacyAccessedAPITypeReasons"] as? [String])
    }

    func testNothingIsTrackedOrCollected() throws {
        let m = try manifest()
        XCTAssertEqual(m["NSPrivacyTracking"] as? Bool, false)
        XCTAssertEqual((m["NSPrivacyTrackingDomains"] as? [String])?.count, 0)
        XCTAssertEqual((m["NSPrivacyCollectedDataTypes"] as? [Any])?.count, 0)
    }

    func testTheTimeSinceRestartHasItsReason() throws {
        XCTAssertEqual(try reasons(for: "NSPrivacyAccessedAPICategorySystemBootTime"), ["35F9.1"])
    }

    func testTheSettingsStoreHasItsReason() throws {
        XCTAssertEqual(try reasons(for: "NSPrivacyAccessedAPICategoryUserDefaults"), ["CA92.1"])
    }
}
```

- [x] **Step 2: Run the test to see it fail**

Run the app test command with `-only-testing:MergevaleTests/PrivacyManifestTests`. Expected: `testNothingIsTrackedOrCollected` passes; the two reason tests fail on `NSPrivacyAccessedAPITypes` being nil. If `testNothingIsTrackedOrCollected` fails with "the manifest is bundled", the file is not in the app: stop and report (do not change `project.yml` to fix it without saying so).

- [x] **Step 3: Write the manifest and the version**

Replace `App/Resources/PrivacyInfo.xcprivacy` with:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<!-- Mergevale collects no data, does not track and links no third party code. The save is one JSON file in Application
     Support. The game clock makes one kind of network request: an HTTPS HEAD request to www.dunewaterstudio.com, the
     studio's own site, read only for the time in its Date line, with no cookies and no player data. Between readings it
     measures time with the time since the phone started (system boot time, reason 35F9.1: time between events in the app
     and timers), and it keeps its last readings and the notes card's answer in the app's own settings (UserDefaults,
     reason CA92.1: read and written only by the app). -->
<plist version="1.0">
<dict>
	<key>NSPrivacyTracking</key>
	<false/>
	<key>NSPrivacyTrackingDomains</key>
	<array/>
	<key>NSPrivacyCollectedDataTypes</key>
	<array/>
	<key>NSPrivacyAccessedAPITypes</key>
	<array>
		<dict>
			<key>NSPrivacyAccessedAPIType</key>
			<string>NSPrivacyAccessedAPICategorySystemBootTime</string>
			<key>NSPrivacyAccessedAPITypeReasons</key>
			<array>
				<string>35F9.1</string>
			</array>
		</dict>
		<dict>
			<key>NSPrivacyAccessedAPIType</key>
			<string>NSPrivacyAccessedAPICategoryUserDefaults</string>
			<key>NSPrivacyAccessedAPITypeReasons</key>
			<array>
				<string>CA92.1</string>
			</array>
		</dict>
	</array>
</dict>
</plist>
```

In `project.yml`, under `settings: base:`, change `MARKETING_VERSION: 0.3.0` to `MARKETING_VERSION: 0.4.0`. `CURRENT_PROJECT_VERSION` stays `1`.

- [x] **Step 4: Run the tests to see them pass**

Run the full app test command. Expected: `** TEST SUCCEEDED **`, 255 tests, 0 failures. Check the version: `grep -n "MARKETING_VERSION\|CURRENT_PROJECT_VERSION" project.yml` shows `0.4.0` and `1`.

- [x] **Step 5: Commit**

```bash
git add App/Resources/PrivacyInfo.xcprivacy project.yml AppTests/PrivacyManifestTests.swift
git commit -m "App: the privacy manifest declares system boot time and UserDefaults; version 0.4.0 (1)" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01D2hRLBczL12cZMfq56vJcY"
```

---

### Task 7: Checks on the simulator, docs (done by the controller)

**Files:**
- Modify: `README.md`, `docs/RELEASING.md`, `docs/HANDOFF.md`, `docs/superpowers/plans/2026-12-13-phase-4b-game-clock.md` (a Status section at the end)

- [x] **Step 1: Run both suites.** Record the counts (expected core 273, app 255).
- [x] **Step 2: Simulator check on the spare iPhone 17e only (UDID E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED; never 60D753E3), with a throwaway UI test from seeded saves as in 4A (not committed), at the large, xxxLarge and largest accessibility text sizes:**
  - Uninstall the app from E4EC7AA6 first, so the notes answer and the system permission start fresh. Seed energy 0 with a finished cottage; tap the Tool shed: the out-of-energy banner shows and the card covers the board, the header and the tab bar. The question shows whole; Yes and Not now each have at least 44 points of height; the card scrolls rather than cuts off at the largest size.
  - Not now: the card closes, the out-of-energy banner is there, no system prompt. Relaunch and tap again: no card.
  - Reset the answer (`xcrun simctl spawn E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED defaults delete com.dunewaterstudio.mergevale notes.asked`), seed a second cottage with 3 parts in and the last in storage, put it in: "The cottage is being built. Ready in 15 min." and the card. Yes: the system prompt shows; allow it (the UI test taps Allow through Springboard).
  - With notes allowed, seed energy 99 counted 100 seconds ago (full in 20 seconds), open the app, press Home, wait 40 seconds: "Energy is full." shows on the Springboard (the UI test finds the text there). Open the app again: the note is gone from the notification list.
  - The time is read: after a launch, `xcrun simctl spawn E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED defaults read com.dunewaterstudio.mergevale` shows `clock.gameTime`, `clock.estimate`, `clock.estimateUptime` and a non-empty `clock.restartID`. A throwaway XCTest (not committed) calls `HTTPDateReader().readTime(from: GameClock.timeURL)` and gets a time within 5 seconds of the Mac's clock, and `readTime(from: URL(string: "https://www.dunewaterstudio.invalid/")!)` gives nil within 6 seconds.
  - No network: the simulator has no airplane mode, so offline play is covered by the unit tests' fake reader and the invalid URL above. Record that.
  - The board header and cells look as in 4A (cells 43 points), and the town screen is unchanged.
- [x] **Step 3: The owner's backup** `build/saves/flynn-iphone17-save-2026-12-12.json` still decodes (4B changes no save code; version 6, energy off).
- [x] **Step 4: Compliance scan** (`bash ~/.claude/hooks/app-store-compliance-guard.sh /Users/flynnkavanaugh/Documents/GitHub/mergevale`): 0 critical. Record the warnings and the rule pack line.
- [x] **Step 5: README:** add one sentence to the top paragraph ("Phase 4B runs every timer on a game clock read from the studio's web site, and asks once whether to send notes when energy is full or a build finishes."), add the 4B plan to the spec and plan line, add "the game clock and notes" to the AppTests line, and add this section after "## Energy (phase 4A)":

```markdown
## Game clock and notes (phase 4B)

- Every timer (builds, energy, cottage coins, the oven, shop prices, the daily gift) runs on the game clock, not the phone's clock. When the app opens or comes back to the front it reads the time from the Date line of `https://www.dunewaterstudio.com/mergevale/` (a HEAD request, at most once a minute, no cookies, no player data). Between readings it counts the phone's time since it started, which changing the clock does not move. Game time never goes back: if it got ahead, it stands still until real time catches up.
- Setting the phone's clock forward does nothing while online, or while the phone has not restarted since the app last ran. Offline after a restart, the game uses the phone's clock until the next reading.
- The first time energy runs out or a timed build starts, a card asks "Get a note when energy is full or a build finishes?". Yes shows the system prompt; Not now does not ask again. With notes allowed, going to the background schedules "Energy is full." and "Cottage is finished." (and so on for every build under way or waiting); opening the app removes them.
- The clock's last readings and the card's answer are kept in the app's settings, not in the save, so New game keeps them.
```

- [x] **Step 6: RELEASING:** the Status line says the next build is 0.4.0 (1) (phase 4B, `MARKETING_VERSION` already raised). Under "On the first tester build (after phase 4B), also try:" add:

```markdown
- Run out of energy, or put the last part into a second cottage: a card asks about notes. Yes shows the system prompt; Not now does not ask again, also after New game.
- With notes allowed, start a build or spend some energy and leave the app: a note says "Cottage is finished." or "Energy is full." at about the right time. Open the app: leftover notes are gone.
- While online, push the phone's clock a few hours forward and open the app: builds and energy do not jump. Set the clock back to automatic afterwards.
```

  and in section 5 add: "App Privacy in App Store Connect stays "Data Not Collected" (the clock request sends no player data); confirm it there only with Flynn's yes. The privacy page goes on dunewaterstudio.com only after Flynn approves its text."
- [x] **Step 7: HANDOFF:** Current state names `phase-4b` (4B built, not pushed) and the test counts; Next steps: the privacy page text for Flynn's yes, then the internal TestFlight build 0.4.0 (1) (upload and adding testers each need his yes).
- [x] **Step 8: Plan Status:** what changed from this plan, the checks and their results, what was left for later (at least: the restart id and the time since restart counting sleep are checked on the simulator only, a real phone is needed; the clock-forward check needs TestFlight on a real phone).
- [x] **Step 9: Commit** `Docs: phase 4B checks`.

## Status

Built 2026-12-13 on `phase-4b`, cut from `phase-4a` (PR #3), not pushed. Core tests 273 (unchanged), app tests 279 (222 before 4B), all passing.

- Built as planned: tasks 1 to 3 (the clock parts, the game clock, every timer on it) and 4 to 6 (notes through the model, the card on screen, the privacy manifest and 0.4.0 (1)), by two builders, one test-only deviation each (a Flour sack milestone in one clock fixture; more padding on the card's buttons at the largest text size).
- Changed by the reviews (the clock review asked for changes; the notes review approved once its one fix was made; the final whole-branch review found one more, covered in the last item):
  - (Replaced by the final review's change below.) After a restart, the clock holds at the last game time used until the first web check of the run answers or fails (at most 5 seconds), and remembers nothing while holding. Before, the catch-up when the app opens read the phone's clock first and kept it, so a clock pushed forward after a restart finished builds even online. A new test in the app's own launch order fails without the hold.
  - With no restart id to read, the time since restart going backwards is the only sign of a restart; a missed restart leaves the estimate behind real time, never ahead.
  - A reading is matched to the middle of its wait, and one that took more than 10 seconds is dropped. The wake loop waits at most a minute, so a reading that moves game time forward cannot leave a build finishing late on screen. The request sends "Mergevale" as its user agent and no phone languages. The restart id is read once per run.
  - The card no longer shows the banner that opened it again (it could be stale: an old countdown, or "being built" after the build finished). News that waits under the card is told alone. After Yes, news keeps waiting until the system prompt is answered. Another view closing cannot uncover the card. A schedule whose permission check answers after the app came back adds nothing. The screens behind the card are marked hidden from VoiceOver and focus moves to the question after the card fades in (not verified with VoiceOver).
- Checks:
  - Simulator, spare iPhone 17e only, with a throwaway UI test (not committed): the card covers the board, header and tab bar and blocks taps; its question shows whole at large, xxxLarge and the largest size, with Yes and Not now at least 44 points (68 at the largest); Not now asks nothing and a relaunch does not ask again; a second cottage's last part shows "The cottage is being built. Ready in 15 min." with the card, and Yes shows the system prompt; with notes allowed, "Energy is full." showed on the home screen about 17 seconds after leaving, and opening the app removed it from the list; the clock keys are written with a non-empty restart id and game time matched the Mac's clock (repeat launches: game time equal to the estimate); a live read of the studio site was 0.64 seconds from the Mac's clock in 0.2 seconds, and an invalid host gave nothing in 0.04 seconds; board cells stayed 43 points and the town screen is unchanged.
  - The owner's backup save still reads as version 6 with energy off (4B changes no core code).
  - Compliance scan (rule pack v2.5.1): 0 critical. Warnings as before: no privacy policy link yet (the page waits for Flynn's yes), On-Demand Resources (a false alarm from build files), a fixed font size and no haptics (known), the 2026 age rating questions.
- Changed by the final review (one Critical, fixed with tests that fail without it):
  - After a restart, any finished first check ended the hold: one that failed before the network was up, one dropped as too slow because the app was left at once, or an old one finishing after a newer one began. The game then took a pushed phone clock for good, even online. Now only a web reading ends the hold, or 3 quick failures in a row with no trip to the background (the phone is offline). Slow answers, failures across a trip to the background and cancelled checks keep the hold and try again; one check runs at a time. Six new clock tests cover the network coming up during the retries, the three quick failures, a slow answer, a failure across a trip to the background, a second check while one waits, and a cancelled check.
  - Smaller fixes: the system prompt's answer no longer uncovers a Shop opened meanwhile (the views' cover is kept apart; one new test); a note can no longer be added just after coming back (the count check and the system calls run under one lock); the log line is at the notice level, so Console keeps it; the card's focus move checks that the card is still there.
  - A second reviewer checked the fix with a probe built on the real clock files: the three ways in from the final review are closed. Its findings, also fixed: actions during the hold were stamped with the held time, and the longer hold made that a real gain (up to the whole time the phone was off on a build, energy given back, two gifts across midnight), so actions that use the time now wait while the clock holds, with "Checking the time. Try again in a moment." (generator and oven taps, putting a part in, tapping a town tile, moving a building, collecting from a bubble, buying a piece or a blueprint, the gift; 7 new model tests, the bubble and the blueprint after its follow-up check); a check dropped because one runs now makes the running check go on past its 10 tries, so the hold cannot stick with the app in front; a trip to the background between quick failures starts the count again (3 new clock tests, one of them for the 10-try limit). Its other finding is kept as designed and written down: no network in the first few seconds after a restart counts as offline.
  - After these: core 273, app 279 tests, all passing; a build with complete concurrency checking shows no warnings in the app's code. The last commit (`5823df6`, the bubble and the blueprint) had no reviewer after it; its two tests failed before the change.
  - Simulator again at `5823df6` (spare iPhone 17e, fresh install, throwaway UI test): the card's Yes showed the system prompt, Allow closed it; "Energy is full." showed on the home screen 17 seconds after leaving and was gone after opening the app. A pretend restart (another restart id written into the app's settings before launch): a tap at once and a tap 6 seconds later both spent energy with no "Checking the time" banner, and the app wrote back the real restart id with game time equal to its estimate, within about 3 seconds of the Mac's clock, which happens only once a web reading ended the hold. A plain launch looked as before.
  - Release archive of 0.4.0 (1) from `5823df6`, not uploaded.
- Not checked or left for later:
  - Notes planned during the hold come late by the held gap (the safe direction).
  - Yes on the card is saved before the system prompt is answered: if the app is closed during the prompt, it is not asked again (no settings switch until later).
  - A force quit from the app switcher may skip the background step, so no notes are scheduled; check on the phone.
  - Every read of game time writes 4 settings keys (cheap, but wasteful).
  - The Shop sheet shows no banners, so a buy refused while the clock holds looks like a button that does nothing until the hold ends (under a second online, up to about 19 seconds offline).
  - The "Checking the time" banner itself was not seen on screen: online, the hold ended before the first tap.
  - A real phone: whether `kern.bootsessionuuid` can be read in the app (if not, a restart is spotted only by the time since restart going backwards), whether `CLOCK_MONOTONIC_RAW` keeps counting while the phone sleeps (true on the Mac), the clock-forward check (spec section 9), and VoiceOver staying inside the card (the UI test tree lists the screens behind it, but it also lists the bell marked hidden, so it proves nothing either way; if VoiceOver reaches the tab bar, show the card as a full screen cover).
  - The card's scroll fallback (the card fit whole at the largest size on the 17e), and the reader's 5 second timeout (the invalid host fails at once).
  - One line in the phone's log (Console, subsystem com.dunewaterstudio.mergevale, category clock) says whether the restart id can be read, for the TestFlight check.
  - The plan's `xcrun simctl spawn ... defaults` commands do not reach the app's settings on the simulator; the check edited the app's own preferences file instead.
  - The "Energy is full." note ignores a level refill that a build finishing would bring, so it can come later than needed (still true when it comes).
  - Game time that got far ahead (a clock pushed forward, a restart and offline play) has no way back short of deleting the app: Start over keeps the clock. A limit (trusting a web reading more than a day behind) is a choice for Flynn.
