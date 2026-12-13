# Phase 4A (energy) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build part 4A of `docs/superpowers/specs/2026-12-13-phase-4-energy-and-game-clock-design.md` (sections 2 to 4, 6 and the 4A parts of 7 to 9): energy turns on, full, when the first cottage is finished; each generator tap uses 1; 1 comes back every 2 minutes up to 100; a new town level refills it; the board header shows it; saves go to version 6.

**Architecture:** The rules stay in the pure Swift package `Packages/MergevaleCore`. A new value type `Energy` holds the points and the moment refill was last counted, and settles the same way cottage coins do (`Earnings.swift`). `GameState` gains `energy: Energy?` (nil until it turns on). `reachMilestones(now:)` turns it on and refills it on a new level, and `tap(_:now:rng:)` spends it. The app reads energy from the clock without changing the game (as it already does for build countdowns), shows it beside the coins, and turns refusals and milestones into banners.

**Tech Stack:** Swift 5, SwiftUI (iOS 17), XCTest, XcodeGen, headless Chrome for the art export.

---

## Ground rules for every task

- Branch `phase-4a`. Never push, merge or rebase. Commit at the end of each task with the message given, ending with these two lines:

```
Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01D2hRLBczL12cZMfq56vJcY
```

- Core tests: `cd /Users/flynnkavanaugh/Documents/GitHub/mergevale/Packages/MergevaleCore && swift test 2>&1 | grep -E "error:|failed|Executed .* tests" | tail -8` (expect `Executed N tests, with 0 failures`).
- App tests (after adding or renaming any file, run `xcodegen generate` first, or the new file is not built):

```
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate -q && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=461422F8-FC96-45C1-B551-232ADC249BE9' -derivedDataPath /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/dd-4a test 2>&1 | grep -E "error:|failed|Executed .* tests|TEST (SUCC|FAIL)" | tail -8
```

- Never install anything on the iPhone 17 simulator (UDID 60D753E3-1FFF-44B9-886C-5A5A48798B4B). It holds the owner's save.
- `Mergevale.xcodeproj` and `App/Info.plist` are generated. Never commit them, and never commit anything under `build/` or `.build/`.
- No em dashes or en dashes in code comments or docs. Comments say what the code does in plain words, like the ones around them.
- When a rule change makes an existing test's expected value wrong (for example a banner that now ends with the energy sentence), update the expected value to what the new rule gives and say so in your report. Never change a rule to keep an old expected value.
- Where an old test expects no news (for example `XCTAssertTrue(g.reachMilestones(now: ...).isEmpty)` in `BakeryTests`, or a check that opening the app shows no banner) and now gets the energy news only because its town has a finished cottage, give that test's seed energy first (`g.energy = Energy.full(at: <the test's moment>)`) so the assert keeps its meaning. Never loosen or delete such an assert.
- Every changed line in an existing test must be one of: the `now:` argument, a version 5 that becomes 6, an energy sentence in its planned place, or a seed given energy as above. Anything else needs a reason in your report.

## Files

| File | What it holds |
| --- | --- |
| `Packages/MergevaleCore/Sources/MergevaleCore/Energy.swift` (new) | The `Energy` value: points, refill, spending, filling |
| `Packages/MergevaleCore/Sources/MergevaleCore/GameState.swift` | `energy` field, save version 6, reading rules, `tap(_:now:rng:)`, `TapResult.outOfEnergy` |
| `Packages/MergevaleCore/Sources/MergevaleCore/GameState+Milestones.swift` | `reachMilestones(now:)` turns energy on and refills it; `MilestoneNews` gains two flags |
| `Packages/MergevaleCore/Sources/MergevaleCore/GameState+Builds.swift`, `GameState+Town.swift` | Pass `now` to `reachMilestones` |
| `Packages/MergevaleCore/Tests/MergevaleCoreTests/EnergyTests.swift` (new) | The value |
| `Packages/MergevaleCore/Tests/MergevaleCoreTests/EnergyRulesTests.swift` (new) | Turning on, level refill, tap cost |
| `Packages/MergevaleCore/Tests/MergevaleCoreTests/SaveUpgradeTests.swift` | Version 6 reading rules |
| `App/Model/EnergyText.swift` (new) | `EnergyReading` and every energy sentence |
| `App/Model/GameModel.swift`, `App/Model/Notice.swift` | Tap refusal, `energyNow()`, `tapEnergy()`, milestone sentences, `Notice.Kind.energy` |
| `App/Views/EnergyCount.swift` (new), `App/Views/ContentView.swift`, `App/Views/NoticeBanner.swift` | The count in the board header |
| `Art/town.svg`, `tools/art/export.mjs`, `App/Model/ArtNames.swift`, `App/Resources/Assets.xcassets/Art/energy.imageset` (new) | The bolt picture |
| `AppTests/EnergyTextTests.swift` (new), `AppTests/GameModelEnergyTests.swift` (new) | App tests |

---

### Task 1: The energy value

**Files:**
- Create: `Packages/MergevaleCore/Sources/MergevaleCore/Energy.swift`
- Test: `Packages/MergevaleCore/Tests/MergevaleCoreTests/EnergyTests.swift`

- [x] **Step 1: Write the failing tests**

Create `Packages/MergevaleCore/Tests/MergevaleCoreTests/EnergyTests.swift`:

```swift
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
```

- [x] **Step 2: Run the core tests and check they fail**

Run the core test command. Expected: compile errors, `cannot find 'Energy' in scope`.

- [x] **Step 3: Write `Energy.swift`**

Create `Packages/MergevaleCore/Sources/MergevaleCore/Energy.swift`:

```swift
import Foundation

/// Energy (phase 4 spec section 4.1): each generator tap uses 1, and 1 comes back every `secondsPerPoint` up to `cap`.
///
/// - Points are whole. Time already spent toward the next point is kept, as with cottage coins.
/// - Time at the cap is not banked: a full bar restarts its count at `now`.
/// - `countedSince` never moves back, so setting the phone clock back gains nothing.
public struct Energy: Hashable, Codable, Sendable {
    /// The most energy there can be.
    public static let cap = 100
    /// Seconds for 1 point to come back.
    public static let secondsPerPoint: TimeInterval = 120

    /// From 0 to `cap`.
    public private(set) var points: Int
    /// The moment refill was counted up to. Below the cap, the next point comes `secondsPerPoint` after it.
    public private(set) var countedSince: Date

    /// Points outside 0 to `cap` are held in range: the cap is a number to tune, so a strange amount is not an error.
    public init(points: Int, countedSince: Date) {
        self.points = min(max(points, 0), Energy.cap)
        self.countedSince = countedSince
    }

    /// A full bar, counted from `moment`.
    public static func full(at moment: Date) -> Energy {
        Energy(points: cap, countedSince: moment)
    }

    public var isFull: Bool { points >= Energy.cap }

    /// Adds the points that came back from `countedSince` up to `now`. A `now` before `countedSince` changes nothing.
    public mutating func settle(now: Date) {
        guard now >= countedSince else { return }
        guard points < Energy.cap else {
            countedSince = now
            return
        }
        let elapsed = now.timeIntervalSince(countedSince)
        let room = Energy.cap - points
        if elapsed >= Double(room) * Energy.secondsPerPoint {
            points = Energy.cap
            countedSince = now
        } else {
            // Below the room left, so the whole number is small.
            let earned = Int((elapsed / Energy.secondsPerPoint).rounded(.down))
            points += earned
            countedSince = countedSince.addingTimeInterval(Double(earned) * Energy.secondsPerPoint)
        }
    }

    /// This energy as it stands at `now`, without changing it.
    public func settled(at now: Date) -> Energy {
        var copy = self
        copy.settle(now: now)
        return copy
    }

    /// Seconds from `now` until the next point comes back; nil when full.
    public func secondsToNext(at now: Date) -> TimeInterval? {
        let current = settled(at: now)
        guard !current.isFull else { return nil }
        return current.countedSince.addingTimeInterval(Energy.secondsPerPoint).timeIntervalSince(now)
    }

    /// Seconds from `now` until the bar is full; nil when full.
    public func secondsToFull(at now: Date) -> TimeInterval? {
        let current = settled(at: now)
        guard let next = current.secondsToNext(at: now) else { return nil }
        return next + Double(Energy.cap - current.points - 1) * Energy.secondsPerPoint
    }

    /// Uses 1 point at `now`, after counting what came back. Returns false, with nothing used, when there is none.
    public mutating func spend(now: Date) -> Bool {
        settle(now: now)
        guard points > 0 else { return false }
        points -= 1
        return true
    }

    /// Fills the bar at `now` (a new town level).
    public mutating func fill(at now: Date) {
        points = Energy.cap
        countedSince = max(countedSince, now)
    }

    private enum CodingKeys: String, CodingKey {
        case points, countedSince
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            points: try container.decode(Int.self, forKey: .points),
            countedSince: try container.decode(Date.self, forKey: .countedSince)
        )
    }
}
```

- [x] **Step 4: Run the core tests and check they pass**

Expected: `Executed N tests, with 0 failures` (N is 248 plus the 10 new ones).

- [x] **Step 5: Commit**

```bash
git add Packages/MergevaleCore/Sources/MergevaleCore/Energy.swift Packages/MergevaleCore/Tests/MergevaleCoreTests/EnergyTests.swift
git commit -m "Core: the energy value (refill every 2 minutes up to 100, spending, filling)"
```

---

### Task 2: Energy in the save

**Files:**
- Modify: `Packages/MergevaleCore/Sources/MergevaleCore/GameState.swift`
- Modify: `Packages/MergevaleCore/Tests/MergevaleCoreTests/SaveUpgradeTests.swift`
- Modify: `Packages/MergevaleCore/Tests/MergevaleCoreTests/GameStateTownTests.swift`

- [x] **Step 1: Write the failing tests**

Add these three tests to `SaveUpgradeTests` (inside the class, after `testAnAmountOutOfRangeIsClampedAndTheSaveStillReads`). They use the file's existing helpers `gameWithCottage()` and `json(of:edit:)`:

```swift
    func testEnergyRoundTripsAndAVersion5SaveReadsWithEnergyOff() throws {
        var g = gameWithCottage()
        g.energy = Energy(points: 42, countedSince: Date(timeIntervalSinceReferenceDate: 800_000_000))
        let back = try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(g))
        XCTAssertEqual(back.energy, g.energy)
        XCTAssertEqual(back.version, 6)

        let version5 = try json(of: gameWithCottage()) { object in
            object["version"] = 5
            object.removeValue(forKey: "energy")
        }
        XCTAssertNil(try JSONDecoder().decode(GameState.self, from: version5).energy)
    }

    func testEnergyOnWithNoFinishedCottageMakesTheSaveUnreadable() throws {
        var g = GameState.newGame()
        g.energy = Energy.full(at: Date(timeIntervalSinceReferenceDate: 800_000_000))
        XCTAssertThrowsError(try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(g))) { error in
            guard case DecodingError.dataCorrupted(let context) = error else {
                return XCTFail("expected a corrupted-data error, got \(error)")
            }
            XCTAssertTrue(context.debugDescription.contains("energy"), context.debugDescription)
        }
    }

    func testEnergyOutOfRangeIsHeldInRangeAndTheSaveStillReads() throws {
        let data = try json(of: gameWithCottage()) { object in
            object["energy"] = ["points": 500, "countedSince": 800_000_000]
        }
        XCTAssertEqual(try JSONDecoder().decode(GameState.self, from: data).energy?.points, 100)
    }
```

Then make every existing "current version is 5" check say 6:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale/Packages/MergevaleCore/Tests/MergevaleCoreTests
sed -i '' -E 's/\.version, 5\)/.version, 6)/; s/currentVersion, 5\)/currentVersion, 6)/' SaveUpgradeTests.swift GameStateTownTests.swift
grep -n "version, [56])\|currentVersion, [56])" SaveUpgradeTests.swift GameStateTownTests.swift
```

Expected: every line printed ends in `6)` (5 lines in `SaveUpgradeTests.swift`, 1 in `GameStateTownTests.swift`).

- [x] **Step 2: Run the core tests and check they fail**

Expected: compile error, `value of type 'GameState' has no member 'energy'`.

- [x] **Step 3: Add `energy` to `GameState`**

In `GameState.swift`:

1. Change the version comment and number:

```swift
    /// The save format: 1 was phase 1 (written without this key), 2 was phase 2A (the town), 3 was phase 2B (bakery,
    /// blueprints, shop), 4 was phase 3A (build timers), 5 was phase 3B (town levels and the daily gift). 6 is phase 4A
    /// (energy).
    public static let currentVersion = 6
```

2. After the `lastGiftDay` property add:

```swift
    /// Energy (phase 4 spec section 4.1). Nil until the town's first cottage is finished; generator taps are free until
    /// then.
    public var energy: Energy?
```

3. In `init(...)` add the parameter `energy: Energy? = nil` after `lastGiftDay: Int? = nil`, and `self.energy = energy` after `self.lastGiftDay = lastGiftDay`.

4. Change `CodingKeys` to:

```swift
    private enum CodingKeys: String, CodingKey {
        case version, board, discovered, town, storage, coins, pendingGenerators, ownedBlueprints, shop, levelReached
        case lastGiftDay, energy
    }
```

5. In `init(from:)`, after `lastGiftDay = try container.decodeIfPresent(Int.self, forKey: .lastGiftDay)` add:

```swift
        energy = try container.decodeIfPresent(Energy.self, forKey: .energy)
```

and after `version = GameState.currentVersion` add:

```swift
        if energy != nil, !town.buildings.contains(where: { $0.kind == .cottage && $0.isFinished }) {
            throw DecodingError.dataCorruptedError(
                forKey: .energy,
                in: container,
                debugDescription: "energy is on but no cottage is finished"
            )
        }
```

6. Add to the reading doc comment above `init(from:)`, after the sentence about `levelReached`: "A save before version 6 has no energy and reads with energy off; the first catch-up turns it on when a cottage is finished. Energy with no finished cottage cannot be read."

7. In `encode(to:)` after the `lastGiftDay` line add:

```swift
        try container.encodeIfPresent(energy, forKey: .energy)
```

- [x] **Step 4: Run the core tests and check they pass**

Expected: 0 failures.

- [x] **Step 5: Commit**

```bash
git add Packages/MergevaleCore/Sources/MergevaleCore/GameState.swift Packages/MergevaleCore/Tests/MergevaleCoreTests/SaveUpgradeTests.swift Packages/MergevaleCore/Tests/MergevaleCoreTests/GameStateTownTests.swift
git commit -m "Core: energy in the save (version 6); energy with no finished cottage cannot be read"
```

---

### Task 3: Energy turns on with the first cottage and fills on a new level

**Files:**
- Modify: `Packages/MergevaleCore/Sources/MergevaleCore/GameState+Milestones.swift`
- Modify: `Packages/MergevaleCore/Sources/MergevaleCore/GameState+Builds.swift:72`
- Modify: `Packages/MergevaleCore/Sources/MergevaleCore/GameState+Town.swift:149`
- Create: `Packages/MergevaleCore/Tests/MergevaleCoreTests/EnergyRulesTests.swift`
- Modify: `Packages/MergevaleCore/Tests/MergevaleCoreTests/BlueprintTests.swift`, `BakeryTests.swift` (the `reachMilestones()` calls)

- [x] **Step 1: Write the failing tests**

Create `Packages/MergevaleCore/Tests/MergevaleCoreTests/EnergyRulesTests.swift`:

```swift
import Foundation
import XCTest
@testable import MergevaleCore

/// When energy turns on, when a new level fills it, and what a tap costs (phase 4 spec section 4.1).
final class EnergyRulesTests: XCTestCase {
    private let t0 = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private let wall = Item(chain: .lumber, tier: 6)
    private let foundation = Item(chain: .stone, tier: 6)
    private let roof = Item(chain: .roofing, tier: 6)

    private func cottage(id: Int, at origin: Coord, finished: Bool = true) -> Building {
        var b = Building(id: id, kind: .cottage, origin: origin)
        b.parts = [wall, wall, foundation, roof]
        b.isFinished = finished
        b.earningSince = finished ? t0 : nil
        return b
    }

    /// A new game with `cottages` finished cottages along the top rows (ids from 1).
    private func game(cottages: Int) -> GameState {
        var g = GameState.newGame()
        let spots = [Coord(0, 0), Coord(2, 0), Coord(4, 0)]
        g.town.buildings = (0..<cottages).map { cottage(id: $0 + 1, at: spots[$0]) }
        g.town.nextBuildingID = cottages + 1
        return g
    }

    func testEnergyIsOffInANewGame() {
        var g = GameState.newGame()
        XCTAssertNil(g.energy)
        XCTAssertFalse(g.catchUp(now: t0).milestones.energyStarted)
        XCTAssertNil(g.energy)
    }

    func testTheFirstFinishedCottageTurnsEnergyOnFull() {
        var g = GameState.newGame()
        var b = cottage(id: 1, at: Coord(0, 0), finished: false)
        b.buildEndsAt = t0.addingTimeInterval(60)
        g.town.buildings = [b]
        g.town.nextBuildingID = 2
        XCTAssertFalse(g.catchUp(now: t0).milestones.energyStarted)
        XCTAssertNil(g.energy)
        let news = g.catchUp(now: t0.addingTimeInterval(61))
        XCTAssertEqual(news.finished, [1])
        XCTAssertTrue(news.milestones.energyStarted)
        XCTAssertEqual(g.energy?.points, 100)
        XCTAssertFalse(g.catchUp(now: t0.addingTimeInterval(62)).milestones.energyStarted, "only once")
    }

    func testATownWithACottageButNoEnergyHearsAboutEnergyOnTheFirstCatchUp() {
        var g = game(cottages: 1)
        let news = g.catchUp(now: t0)
        XCTAssertTrue(news.milestones.energyStarted)
        XCTAssertFalse(news.milestones.energyRefilled)
        XCTAssertEqual(g.energy, Energy.full(at: t0))
    }

    func testANewLevelFillsEnergy() {
        var g = game(cottages: 3)
        g.energy = Energy(points: 10, countedSince: t0)
        let news = g.reachMilestones(now: t0.addingTimeInterval(30))
        XCTAssertEqual(news.levels, [2])
        XCTAssertTrue(news.energyRefilled)
        XCTAssertFalse(news.energyStarted)
        XCTAssertEqual(g.energy?.points, 100)
        XCTAssertFalse(g.reachMilestones(now: t0.addingTimeInterval(40)).energyRefilled, "only with a new level")
    }

    func testEnergyStartingWithALevelInOneCallIsToldAsStartedOnly() {
        var g = game(cottages: 3)
        let news = g.reachMilestones(now: t0)
        XCTAssertEqual(news.levels, [2])
        XCTAssertTrue(news.energyStarted)
        XCTAssertFalse(news.energyRefilled)
        XCTAssertFalse(news.isEmpty)
    }
}
```

Then pass a moment to the five existing `reachMilestones()` calls in the tests:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale/Packages/MergevaleCore/Tests/MergevaleCoreTests
sed -i '' 's/reachMilestones()/reachMilestones(now: .distantPast)/g' BlueprintTests.swift BakeryTests.swift
grep -rn "reachMilestones()" . || echo "none left"
```

- [x] **Step 2: Run the core tests and check they fail**

Expected: compile errors, `value of type 'MilestoneNews' has no member 'energyStarted'` and an extra argument `now`.

- [x] **Step 3: Write the rule**

In `GameState+Milestones.swift`:

1. Add two fields to `MilestoneNews`, after `unlocked`:

```swift
    /// Energy just turned on, with the first finished cottage (phase 4 spec section 4.1).
    public var energyStarted = false
    /// A new level just filled energy that was already on.
    public var energyRefilled = false
```

and change `isEmpty` to:

```swift
    public var isEmpty: Bool {
        levels.isEmpty && landed.isEmpty && waiting.isEmpty && unlocked.isEmpty && !energyStarted && !energyRefilled
    }
```

2. Change the signature and doc comment of `reachMilestones` to take `now`, and add the energy steps right after the `levelReached` block:

```swift
    /// Hands out what the town has earned so far: each town level reached since the last call (phase 3 spec section 5.3),
    /// energy, full, once a cottage is finished, and a full bar on each new level when energy was already on (phase 4 spec
    /// section 4.1), the Flour sack once a cottage is finished, the Flower basket at level 2, and each blueprint whose
    /// level is reached (the Warehouse at 2, the Town Hall at 3). Safe to call any time; a milestone already reached does
    /// nothing. Called at the end of every `catchUp(now:)`.
    @discardableResult
    public mutating func reachMilestones(now: Date) -> MilestoneNews {
        var news = MilestoneNews()
        let level = townLevel.level
        if level > levelReached {
            news.levels = Array((levelReached + 1)...level)
            levelReached = level
        }
        if energy != nil {
            if !news.levels.isEmpty {
                energy?.fill(at: now)
                news.energyRefilled = true
            }
        } else if finishedCottages >= 1 {
            energy = Energy.full(at: now)
            news.energyStarted = true
        }
        if finishedCottages >= 1 {
            arrive(.bakery, news: &news)
        }
        // ... the rest of the function is unchanged
```

Keep everything after `arrive(.bakery, news: &news)` as it is. Add `import Foundation` at the top of the file if `Date` is not found.

3. In `GameState+Builds.swift`, in `catchUp(now:)`, change `news.milestones = reachMilestones()` to:

```swift
        news.milestones = reachMilestones(now: now)
```

4. In `GameState+Town.swift`, in `placeProducer(fromStorage:at:now:)`, change `return .decorPlaced(id: id, news: reachMilestones())` to:

```swift
        return .decorPlaced(id: id, news: reachMilestones(now: now))
```

- [x] **Step 4: Run the core tests and check they pass**

Expected: 0 failures. If an existing test now fails only because a `MilestoneNews` or `TownNews` it compares whole has `energyStarted` or `energyRefilled` set, add that flag to the test's expected value (ground rules) and list the test in your report.

- [x] **Step 5: Commit**

```bash
git add Packages/MergevaleCore/Sources/MergevaleCore Packages/MergevaleCore/Tests/MergevaleCoreTests
git commit -m "Core: energy turns on, full, with the first finished cottage and fills on each new level"
```

---

### Task 4: A generator tap uses energy

**Files:**
- Modify: `Packages/MergevaleCore/Sources/MergevaleCore/GameState.swift` (`TapResult`, `tap`)
- Modify: `Packages/MergevaleCore/Tests/MergevaleCoreTests/EnergyRulesTests.swift`
- Modify: the tests that call `tap(_:rng:)`: `GameStateTests.swift`, `CodingTests.swift`, `BakeryTests.swift`, `TownHallTests.swift`
- Modify: `App/Model/GameModel.swift` (one line, so the app still builds)

- [x] **Step 1: Write the failing tests**

Add to `EnergyRulesTests` (inside the class, at the end):

```swift
    func testAGeneratorTapUsesOneEnergy() {
        var g = game(cottages: 1)
        g.energy = Energy(points: 5, countedSince: t0)
        var rng = SeededRNG(seed: 7)
        guard case .spawned = g.tap(GameState.toolShedStart, now: t0, rng: &rng) else { return XCTFail("no piece") }
        XCTAssertEqual(g.energy?.points, 4)
    }

    func testWithNoEnergyATapIsRefusedAndNothingChanges() {
        var g = game(cottages: 1)
        g.energy = Energy(points: 0, countedSince: t0)
        let before = g
        var rng = SeededRNG(seed: 7)
        XCTAssertEqual(
            g.tap(GameState.toolShedStart, now: t0.addingTimeInterval(28), rng: &rng),
            .outOfEnergy(nextIn: 92)
        )
        XCTAssertEqual(g, before)
    }

    func testBeforeEnergyIsOnTapsAreFree() {
        var g = GameState.newGame()
        var rng = SeededRNG(seed: 7)
        guard case .spawned = g.tap(GameState.toolShedStart, now: t0, rng: &rng) else { return XCTFail("no piece") }
        XCTAssertNil(g.energy)
    }

    func testAFullBoardRefusesTheTapWithoutUsingEnergy() {
        var g = game(cottages: 1)
        g.energy = Energy(points: 5, countedSince: t0)
        for y in 0..<Board.height {
            for x in 0..<Board.width where g.board[Coord(x, y)] == nil {
                g.board[Coord(x, y)] = .item(Item(chain: .stone, tier: 1))
            }
        }
        var rng = SeededRNG(seed: 7)
        XCTAssertEqual(g.tap(GameState.toolShedStart, now: t0, rng: &rng), .boardFull)
        XCTAssertEqual(g.energy?.points, 5)
    }

    func testABreadBasketTapUsesNoEnergy() {
        var g = game(cottages: 1)
        g.energy = Energy(points: 0, countedSince: t0)
        g.board[Coord(0, 0)] = .basket(Basket())
        var rng = SeededRNG(seed: 7)
        guard case .spawned = g.tap(Coord(0, 0), now: t0, rng: &rng) else { return XCTFail("no piece") }
        XCTAssertEqual(g.energy?.points, 0)
    }
```

Then pass a moment in the existing calls (energy is off or full in all of them, so the moment does not matter):

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale/Packages/MergevaleCore/Tests/MergevaleCoreTests
sed -i '' -E 's/\.tap\(([^,()]+(\([^()]*\))?), rng:/.tap(\1, now: .distantPast, rng:/g' GameStateTests.swift CodingTests.swift BakeryTests.swift TownHallTests.swift
grep -n "\.tap(" GameStateTests.swift CodingTests.swift BakeryTests.swift TownHallTests.swift | grep -v "now:" || echo "all calls pass now"
```

If a call is printed as missing `now:`, add `now: .distantPast, ` before its `rng:` by hand.

- [x] **Step 2: Run the core tests and check they fail**

Expected: compile errors, an extra argument `now`, and `type 'TapResult' has no member 'outOfEnergy'`.

- [x] **Step 3: Write the rule**

In `GameState.swift`:

1. Add a case to `TapResult`, after `boardFull`:

```swift
    /// A generator tap with no energy left (phase 4 spec section 4.1). `nextIn` is the seconds until the next point.
    /// Nothing changed.
    case outOfEnergy(nextIn: TimeInterval)
```

Add `import Foundation` at the top of `GameState.swift` if it is not there.

2. Change `tap` to take `now` and spend energy for a generator. Replace its doc comment, signature and the `.generator` case:

```swift
    /// Taps the cell `c` at `now`. A generator drops one item into the nearest empty cell and uses 1 energy once energy is
    /// on; with none left the tap is refused. A bread basket drops one tier 2 piece of the next part's chain (random among
    /// the building chains with no blueprint) and uses no energy; its last piece lands in its own cell. A refused tap
    /// changes nothing.
    @discardableResult
    public mutating func tap(_ c: Coord, now: Date, rng: inout SeededRNG) -> TapResult {
        guard Board.contains(c) else { return .notAGenerator }
        switch board[c] {
        case .generator(let generator)?:
            guard let spot = board.nearestEmpty(to: c) else { return .boardFull }
            if var meter = energy {
                guard meter.spend(now: now) else {
                    return .outOfEnergy(nextIn: meter.secondsToNext(at: now) ?? Energy.secondsPerPoint)
                }
                energy = meter
            }
            let weights = Catalog.generator(generator.chain).dropWeights
            let item = Item(chain: generator.chain, tier: rng.pickWeighted(weights) + 1)
            board[spot] = .item(item)
            discovered.insert(item)
            return .spawned(at: spot, item: item)
```

Leave the `.basket` and `default` cases as they are.

3. In `App/Model/GameModel.swift`, in `tapCell(_:)`, change `let result = state.tap(c, rng: &generatorRNG)` to `let result = state.tap(c, now: clock(), rng: &generatorRNG)`. Task 6 adds the banner for the new result.

- [x] **Step 4: Run the core tests and the app tests and check they pass**

Expected: core 0 failures; app builds and 0 failures.

- [x] **Step 5: Commit**

```bash
git add Packages/MergevaleCore/Sources/MergevaleCore/GameState.swift Packages/MergevaleCore/Tests/MergevaleCoreTests App/Model/GameModel.swift
git commit -m "Core: a generator tap uses 1 energy once energy is on; with none left it is refused"
```

---

### Task 5: Energy sentences

**Files:**
- Create: `App/Model/EnergyText.swift`
- Test: `AppTests/EnergyTextTests.swift`

- [x] **Step 1: Write the failing tests**

Create `AppTests/EnergyTextTests.swift`:

```swift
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

    func testOutOfEnergyAndTheMilestoneSentences() {
        XCTAssertEqual(EnergyText.outOfEnergy(nextIn: 92), "Out of energy. 1 more in 1 min 32 s.")
        XCTAssertEqual(EnergyText.started, "Energy is on: each tap uses 1, and 1 comes back every 2 min.")
        XCTAssertEqual(EnergyText.refilled, "Energy refilled.")
    }
}
```

- [x] **Step 2: Run the app tests and check they fail**

Expected: compile errors, `cannot find 'EnergyText' in scope`.

- [x] **Step 3: Write `EnergyText.swift`**

Create `App/Model/EnergyText.swift`:

```swift
import Foundation
import MergevaleCore

/// Energy as the player sees it at one moment: the points, the seconds to the next point and to a full bar (both nil when
/// full).
struct EnergyReading: Equatable {
    let points: Int
    let nextIn: TimeInterval?
    let fullIn: TimeInterval?
}

/// Every energy sentence: the banners, VoiceOver and the milestone sentences (phase 4 spec sections 4.1 and 4.2).
enum EnergyText {
    /// The end of the first cottage's banner.
    static let started = "Energy is on: each tap uses 1, and 1 comes back every 2 min."
    /// Said right after "Town level N!" when energy was already on.
    static let refilled = "Energy refilled."

    /// The banner for a generator tap with no energy: "Out of energy. 1 more in 1 min 32 s."
    static func outOfEnergy(nextIn: TimeInterval) -> String {
        "Out of energy. 1 more in \(next(nextIn))."
    }

    /// The banner for a tap on the energy count: "Energy 57 of 100. Full in 1 h 26 min." or "Energy is full."
    static func banner(_ reading: EnergyReading) -> String {
        guard let fullIn = reading.fullIn else { return "Energy is full." }
        return "Energy \(reading.points) of \(Energy.cap). Full in \(BuildTime.short(fullIn))."
    }

    /// VoiceOver for the energy count: "Energy, 57 of 100, 1 more in 1 minute 32 seconds" or "Energy, full".
    static func spoken(_ reading: EnergyReading) -> String {
        guard let nextIn = reading.nextIn else { return "Energy, full" }
        return "Energy, \(reading.points) of \(Energy.cap), 1 more in \(nextSpoken(nextIn))"
    }

    /// The wait for the next point, which is at most 2 minutes: "1 min 32 s", "45 s", "2 min".
    static func next(_ seconds: TimeInterval) -> String {
        let (m, s) = minutesAndSeconds(seconds)
        switch (m, s) {
        case (0, _): return "\(s) s"
        case (_, 0): return "\(m) min"
        default: return "\(m) min \(s) s"
        }
    }

    /// The same wait spoken: "1 minute 32 seconds", "1 second", "2 minutes".
    static func nextSpoken(_ seconds: TimeInterval) -> String {
        let (m, s) = minutesAndSeconds(seconds)
        let minutes = m == 1 ? "1 minute" : "\(m) minutes"
        let secs = s == 1 ? "1 second" : "\(s) seconds"
        switch (m, s) {
        case (0, _): return secs
        case (_, 0): return minutes
        default: return "\(minutes) \(secs)"
        }
    }

    /// Whole minutes and seconds, rounded up to the second, at least 1 second. Capped before any whole number is made, so
    /// a strange time cannot crash.
    private static func minutesAndSeconds(_ seconds: TimeInterval) -> (Int, Int) {
        let whole = Int(min(max(seconds.rounded(.up), 1), 99_999))
        return (whole / 60, whole % 60)
    }
}
```

- [x] **Step 4: Run the app tests and check they pass**

Expected: 0 failures.

- [x] **Step 5: Commit**

```bash
git add App/Model/EnergyText.swift AppTests/EnergyTextTests.swift
git commit -m "App: every energy sentence (banners, VoiceOver, milestones)"
```

---

### Task 6: Energy through the model

**Files:**
- Modify: `App/Model/GameModel.swift`
- Modify: `App/Model/Notice.swift`
- Modify: `App/Views/NoticeBanner.swift` (only if it no longer compiles)
- Test: `AppTests/GameModelEnergyTests.swift`

- [x] **Step 1: Write the failing tests**

Create `AppTests/GameModelEnergyTests.swift`:

```swift
import MergevaleCore
import XCTest
@testable import Mergevale

/// Phase 4A through the model: the tap refusal, reading energy from the clock, the energy banner and the milestone
/// sentences.
@MainActor
final class GameModelEnergyTests: XCTestCase {
    private var folder: URL!
    private final class Clock {
        var now = Date(timeIntervalSince1970: 3_000_000)
    }
    private let clock = Clock()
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

    private var saveURL: URL { folder.appendingPathComponent("save.json") }

    private func makeModel(_ state: GameState) throws -> GameModel {
        try JSONEncoder().encode(state).write(to: saveURL)
        let clock = self.clock
        return GameModel(saveURL: saveURL, clock: { clock.now })
    }

    private func saved() throws -> GameState {
        try JSONDecoder().decode(GameState.self, from: Data(contentsOf: saveURL))
    }

    private func finishedCottage(id: Int, at origin: Coord) -> Building {
        var b = Building(id: id, kind: .cottage, origin: origin)
        b.parts = [wall, wall, foundation, roof]
        b.isFinished = true
        b.earningSince = clock.now
        return b
    }

    /// A new game with one finished cottage and its milestones handed out, so energy is on; then energy is set to `points`,
    /// counted from `countedSecondsAgo` before now.
    private func game(energy points: Int, countedSecondsAgo: TimeInterval = 0) -> GameState {
        var g = GameState.newGame()
        g.town.buildings = [finishedCottage(id: 1, at: Coord(1, 6))]
        g.town.nextBuildingID = 2
        _ = g.catchUp(now: clock.now)
        g.energy = Energy(points: points, countedSince: clock.now.addingTimeInterval(-countedSecondsAgo))
        return g
    }

    func testTappingAGeneratorWithNoEnergySaysWhenTheNextPointComes() throws {
        let model = try makeModel(game(energy: 0, countedSecondsAgo: 28))
        let before = model.state
        model.tapCell(GameState.toolShedStart)
        XCTAssertEqual(model.notice?.kind, .notAllowed)
        XCTAssertEqual(model.notice?.text, "Out of energy. 1 more in 1 min 32 s.")
        XCTAssertEqual(model.state, before)
    }

    func testATapUsesEnergyAndIsSaved() throws {
        let model = try makeModel(game(energy: 5))
        model.tapCell(GameState.toolShedStart)
        XCTAssertEqual(model.state.energy?.points, 4)
        XCTAssertEqual(try saved().energy?.points, 4)
    }

    func testEnergyNowReadsTheClockWithoutChangingTheGame() throws {
        let model = try makeModel(game(energy: 57, countedSecondsAgo: 28))
        let before = model.state
        XCTAssertEqual(model.energyNow(), EnergyReading(points: 57, nextIn: 92, fullIn: 92 + 42 * 120))
        clock.now += 92
        XCTAssertEqual(model.energyNow()?.points, 58)
        XCTAssertEqual(model.state, before)
    }

    func testEnergyNowIsNilBeforeEnergyIsOn() throws {
        let model = try makeModel(GameState.newGame())
        XCTAssertNil(model.energyNow())
    }

    func testTappingTheEnergyCountSaysWhenItIsFull() throws {
        let model = try makeModel(game(energy: 57, countedSecondsAgo: 28))
        model.tapEnergy()
        XCTAssertEqual(model.notice?.kind, .energy)
        XCTAssertEqual(model.notice?.text, "Energy 57 of 100. Full in 1 h 26 min.")
    }

    func testACottageFinishingTurnsEnergyOnAndSaysSo() throws {
        var g = GameState.newGame()
        var b = Building(id: 1, kind: .cottage, origin: Coord(1, 6))
        b.parts = [wall, wall, foundation, roof]
        b.buildEndsAt = clock.now.addingTimeInterval(-60)
        g.town.buildings = [b]
        g.town.nextBuildingID = 2
        let model = try makeModel(g)
        XCTAssertEqual(
            model.notice?.text,
            "Cottage finished! The Flour sack has arrived. Energy is on: each tap uses 1, and 1 comes back every 2 min."
        )
        XCTAssertEqual(model.state.energy?.points, 100)
    }

    func testANewLevelSaysEnergyRefilledRightAfterTheLevel() throws {
        var g = game(energy: 10)
        g.town.buildings += [finishedCottage(id: 2, at: Coord(3, 0)), finishedCottage(id: 3, at: Coord(5, 0))]
        g.town.nextBuildingID = 4
        let model = try makeModel(g)
        XCTAssertEqual(model.state.energy?.points, 100)
        let text = model.notice?.text ?? "no banner"
        XCTAssertTrue(text.hasPrefix("Town level 2! Energy refilled. "), text)
    }
}
```

- [x] **Step 2: Run the app tests and check they fail**

Expected: compile errors, `value of type 'GameModel' has no member 'energyNow'` and `type 'Notice.Kind' has no member 'energy'`.

- [x] **Step 3: Write the model changes**

1. In `App/Model/Notice.swift`, add a kind after `notAllowed`:

```swift
        /// What the energy count says when tapped (phase 4 spec section 4.2).
        case energy
```

and make it good news: change `case .readyForTown, .newPiece, .townNews: return true` to `case .readyForTown, .newPiece, .townNews, .energy: return true`. If `App/Views/NoticeBanner.swift` stops compiling because its `switch kind` has no `.energy` case, add `case .energy: return "bolt.fill"`.

2. In `App/Model/GameModel.swift`, in `tapCell(_:)`, replace

```swift
            if result == .boardFull {
                show(.boardFull, "The board is full. Merge or move pieces to make room.")
            } else {
                save()
            }
```

with

```swift
            switch result {
            case .boardFull:
                show(.boardFull, "The board is full. Merge or move pieces to make room.")
            case .outOfEnergy(let nextIn):
                show(.notAllowed, EnergyText.outOfEnergy(nextIn: nextIn))
            case .spawned, .notAGenerator:
                save()
            }
```

3. In `milestoneText(_:)`, put the energy sentences in, and update its doc comment's example to "Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived.":

```swift
    private func milestoneText(_ news: MilestoneNews) -> String? {
        let levels = news.levels.map { "Town level \($0)!" }
        let refilled = news.energyRefilled ? [EnergyText.refilled] : []
        let free = news.unlocked.map { "The \(Catalog.building($0).name) blueprint is free to build." }
        let arrived = news.landed.map { "The \(Catalog.generator($0.chain).name) has arrived." }
        let started = news.energyStarted ? [EnergyText.started] : []
        let sentences = levels + refilled + free + arrived + started
        return sentences.isEmpty ? nil : sentences.joined(separator: " ")
    }
```

4. After `timeLeft(on:)`, add:

```swift
    /// Energy as it stands now, nil before energy is on (phase 4 spec section 4.2). It is read from the clock and never
    /// catches up, so drawing the header never changes the game.
    func energyNow() -> EnergyReading? {
        guard let energy = state.energy else { return nil }
        let now = clock()
        return EnergyReading(
            points: energy.settled(at: now).points,
            nextIn: energy.secondsToNext(at: now),
            fullIn: energy.secondsToFull(at: now)
        )
    }

    /// A tap on the energy count: says how long until energy is full.
    func tapEnergy() {
        guard let reading = energyNow() else { return }
        show(.energy, EnergyText.banner(reading))
    }
```

5. Change the comment on `clock` from "Phase 4 moves it to server time." to "Phase 4B moves it to the game clock."

- [x] **Step 4: Run the app tests and check they pass**

Expected: the 7 new tests pass. Existing tests that check the first cottage's banner or a level banner will now fail, because those banners gain the energy sentences. For each, update only the expected text to what the app now shows (ground rules), and list every test you changed in your report. Then run again: 0 failures.

- [x] **Step 5: Commit**

```bash
git add App/Model AppTests App/Views/NoticeBanner.swift
git commit -m "App: the out-of-energy banner, energy read from the clock, and the energy milestone sentences"
```

---

### Task 7: The energy picture

**Files:**
- Modify: `Art/town.svg` (add a symbol after `coin`)
- Modify: `tools/art/export.mjs` (the `ART` list)
- Modify: `App/Model/ArtNames.swift`
- Create (by the export): `App/Resources/Assets.xcassets/Art/energy.imageset/`

- [x] **Step 1: Draw the bolt**

In `Art/town.svg`, right after the `</symbol>` that closes `<symbol id="coin" ...>` and before `</defs>`, add:

```xml
    <symbol id="energy" viewBox="0 0 64 64">
      <path d="M37 5 L13 36 H29 L24 59 L51 25 H35 L42 5 Z" fill="#D9821E" transform="translate(1.2 1.6)"/>
      <path d="M37 5 L13 36 H29 L24 59 L51 25 H35 L42 5 Z" fill="#FFD23F"/>
      <path d="M36.2 9 L18.5 32.5" fill="none" stroke="#FFF6C2" stroke-width="2.4" stroke-linecap="round"/>
      <path d="M37 5 L13 36 H29 L24 59 L51 25 H35 L42 5 Z" fill="none" stroke="#F2A93B" stroke-width="1.2" stroke-linejoin="round"/>
    </symbol>
```

A bolt, not a circle, so it never reads as a second coin.

- [x] **Step 2: Add it to the export list**

In `tools/art/export.mjs`, in the `ART` list, change

```js
  ["coin", "coin"],
];
```

to

```js
  ["coin", "coin"],
  ["energy", "energy"],
];
```

- [x] **Step 3: Export, and keep only the new picture**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale
node tools/art/export.mjs
for f in $(git status --porcelain App/Resources/Assets.xcassets | grep -v "energy.imageset" | awk '{print $2}'); do git checkout -- "$f"; done
git status --porcelain App/Resources/Assets.xcassets
ls App/Resources/Assets.xcassets/Art/energy.imageset
```

Expected: the last `git status` shows only `?? App/Resources/Assets.xcassets/Art/energy.imageset/`, and the folder holds `Contents.json`, `energy@2x.png` and `energy@3x.png`. Look at `energy@3x.png` with the Read tool: a yellow bolt with an orange shadow on a transparent background.

- [x] **Step 4: Name it in `ArtNames`**

In `App/Model/ArtNames.swift`, after `static let coin = "coin"`, add:

```swift
    /// The bolt beside the energy count.
    static let energy = "energy"
```

and change the type's doc comment "there is one `coin` and one bread basket" to "there is one `coin`, one `energy` bolt and one bread basket".

- [x] **Step 5: Build and commit**

Run the app tests (expect 0 failures), then:

```bash
git add Art/town.svg tools/art/export.mjs App/Model/ArtNames.swift App/Resources/Assets.xcassets/Art/energy.imageset
git commit -m "Art: the energy bolt"
```

---

### Task 8: The energy count in the board header

**Files:**
- Create: `App/Views/EnergyCount.swift`
- Modify: `App/Views/ContentView.swift`

- [x] **Step 1: Write the view**

Create `App/Views/EnergyCount.swift`:

```swift
import SwiftUI

/// Energy in the board header (phase 4 spec section 4.2): the bolt and the points on a light pill like the coins. Hidden
/// until energy is on. A tap says how long until it is full. It redraws every few seconds, since energy comes back with
/// time, and reads the clock without changing the game.
struct EnergyCount: View {
    let model: GameModel

    var body: some View {
        TimelineView(.periodic(from: .now, by: 5)) { _ in
            if let reading = model.energyNow() {
                Button {
                    model.tapEnergy()
                } label: {
                    pill(reading)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(EnergyText.spoken(reading))
                .accessibilityHint("Says when energy is full")
            }
        }
    }

    private func pill(_ reading: EnergyReading) -> some View {
        HStack(spacing: 4) {
            Image(decorative: ArtNames.energy)
                .resizable()
                .scaledToFit()
                .frame(width: 22, height: 22)
            Text("\(reading.points)")
                .font(Typeface.scaled(Typeface.bold, size: 17, relativeTo: .headline))
                .foregroundStyle(Palette.ink)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.vertical, 4)
        .padding(.leading, 5)
        .padding(.trailing, 10)
        .background(Capsule().fill(Palette.panelTint(reduceTransparency: true)))
        // 44 points of tap room around the pill.
        .frame(minHeight: 44)
        .contentShape(Rectangle())
        // One size below the coins, so at the largest sizes the energy shrinks before the coins do.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }
}
```

- [x] **Step 2: Put it in the header**

In `App/Views/ContentView.swift`, change

```swift
                Spacer(minLength: 0)
                CoinCount(coins: model.state.coins)
```

to

```swift
                Spacer(minLength: 0)
                EnergyCount(model: model)
                    .layoutPriority(-1)
                CoinCount(coins: model.state.coins)
```

- [x] **Step 3: Build and run the app tests**

Run the app test command. Expected: 0 failures.

- [x] **Step 4: Commit**

```bash
git add App/Views/EnergyCount.swift App/Views/ContentView.swift
git commit -m "App: the energy count beside the coins on the board"
```

---

### Task 9: Checks on the simulator, docs (done by the controller)

**Files:**
- Modify: `README.md`, `docs/superpowers/plans/2026-12-13-phase-4a-energy.md` (a Status section at the end)

- [x] **Step 1: Run both suites.** Record the counts.
- [x] **Step 2: Simulator check on the spare iPhone 17e (UDID E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED), from seeded saves, at the large, xxxLarge and largest accessibility text sizes:**
  - a new game: no energy count in the header;
  - the first cottage finishing: the banner "Cottage finished! The Flour sack has arrived. Energy is on: ..." shows whole within 3 lines, and the count appears at 100;
  - energy at 0: a generator tap shows "Out of energy. 1 more in ..."; a bread basket tap still drops a piece;
  - a tap on the count shows "Energy N of 100. Full in ...";
  - three finished cottages reaching level 2: "Cottage finished! Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived." (about 120 characters, the longest banner now) shows whole at all three sizes, and the count reads 100. If it does not fit, the fallback is dropping "Energy refilled." from a banner that already has 3 sentences or more (the count shows 100 anyway); record it;
  - a count seeded about 115 seconds after its last point ticks up by 1 on its own within 10 seconds, with no tap;
  - the header holds the title, the energy count, the coins and New game on one line, each button with 44 points of tap room, and the board cells stay the size they were before 4A;
  - on a new game (no energy), the header looks the same as in a 3B screenshot: if the gap before the coins grew, the empty `TimelineView` takes spacing, so move the `if let` outside the `TimelineView`.
  If the header does not fit at the largest sizes, the fallbacks in order: remove `.layoutPriority(-1)` from `EnergyCount` in `ContentView` (it squeezes the count before the title shrinks); lower `EnergyCount`'s `dynamicTypeSize` cap to `.xLarge`; let the title's `minimumScaleFactor` go to 0.5. Record what was done.
- [x] **Step 3: The owner's backup** `build/saves/flynn-iphone17-save-2026-12-12.json` still decodes with the 4A core (version 6, energy off since it has no finished cottage).
- [x] **Step 4: README:** add energy to what the game does now, in one line.
- [x] **Step 5: Plan Status:** what changed from this plan, the checks and their results, what was left for later.
- [x] **Step 6: Commit** `Docs: phase 4A checks`.

## Status

Built on `phase-4a`, 2026-12-13. Core tests 273 (248 before 4A), app tests 222 (206 before), all passing.

What was built:
- `Energy` (points 0 to 100, 1 back every 2 minutes, leftover seconds kept, nothing banked while full, never counted backwards) and `GameState.energy`, nil until the first finished cottage. Saves are version 6; older saves load with energy off and the first catch-up turns it on, full, with its sentence.
- `reachMilestones(now:)` turns energy on with the first finished cottage and fills it on each new level; `tap(_:now:rng:)` spends 1 per generator tap and refuses with `.outOfEnergy(nextIn:)` when there is none. Bread baskets, merges and the town use none.
- The banners: "Out of energy. 1 more in 1 min 32 s.", "Energy 57 of 100. Full in 1 h 26 min." when the count is tapped, "Energy refilled." right after a level, "Energy is on: ..." at the end of the first cottage's banner.
- The energy bolt (in `Art/town.svg`) and the count beside the coins on the board, hidden until energy is on, redrawn every 5 seconds, with a VoiceOver label.

What changed from this plan:
- Task 8's `.layoutPriority(-1)` on the energy count hid its number at the default text size (the simulator showed only the bolt). The header now gives the energy count and the coins their full width (`.fixedSize`), lets the title shrink to half size, uses spacing 8, and New game is a 44 point round arrow icon (VoiceOver: "New game"; it still asks first). The count shows only when energy is on, so a new game's header has no empty slot.
- Review fixes: one definition of a finished cottage in the save check; the catch-up comment no longer claims every action catches up first (a board tap does not; the app catches up around it); a wait that is not a number cannot crash; a wait of an hour or more (only after the clock was set back) reads like a build time ("24 h 2 min"); tests for energy with only a cottage under construction, a Park bed reaching a level, a refused tap writing no save, tapping a full count and tapping before energy is on, New game turning energy off; the bolt in `BundledArtTests`. The New game icon shows its name large on a long press (Large Content Viewer).
- The spec now says energy turns on at the catch-up that finishes the first cottage (not at the cottage's end time), and that the rules sit in `GameState+Milestones.swift` and `GameState.swift` rather than a new file.
- The plan's sed for the version number missed `object["version"] as? Int, 5` in `SaveUpgradeTests`; it was changed by hand. One core test (`TownLevelTests.testBelowLevel2ThereIsNoLevelNewsAndNoFlowerBasket`) got an energy seed so its "no news" assert keeps its meaning. 14 app tests gained an energy sentence in their expected banner, and nothing else.

Checks:
- Reviews: core tasks 1 to 4 approved; app tasks 5 to 8 approved after fixes; the final whole-branch review found nothing critical and called the code ready, with minor fixes (README and RELEASING lines, two comments, the Large Content Viewer, the New game test), all made. It also checked that no action can write a save with energy on and no finished cottage, and that 0.3.0 can still read a version 6 save.
- Simulator (spare iPhone 17e, a throwaway UI test from seeded saves, not committed), at the default, xxxLarge and the largest accessibility text sizes: a new game has no count; the first cottage's banner shows whole in 3 lines and the count reads full; at 0 energy a generator tap shows "Out of energy. 1 more in 1 min 22 s." and a bread basket still drops a piece; tapping the count shows "Energy 0 of 100. Full in 3 h 20 min."; reaching level 2 shows "Cottage finished! Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived." in 3 lines at the largest size; the count went from 57 to 58 on its own 13 seconds after launch. Board cells stayed 43 points in every case, the same as before 4A. With 1,234 and 12,345 coins the counts stay whole at every size.
- The owner's save backup (`build/saves/flynn-iphone17-save-2026-12-12.json`) reads with the 4A core as version 6 with energy off and no news.

Left for later:
- At xxxLarge and above with a 5 digit coin balance, the title shortens to "Mergev...". The counts stay whole.
- "Energy refilled." is said on a new level even when the bar was already full.
- Pacing, an estimate from the code: an average tap gives 1.15 tier 1 pieces, a cottage needs 128, so level 2 (2 more cottages after energy turns on) takes about 223 taps against a full bar of 100, roughly 4 hours of refill before bread baskets and shop pieces. The numbers (cap 100, 2 minutes a point) are constants in `Energy.swift` to tune after testers play.
- Two rare banners likely need 4 lines where the banner shows 3 (measured by the final review with the bundled font, not seen on the simulator): opening a save from before 3B with finished cottages (about 175 characters; the cut text is "Energy is on...") and one action catching up two build ends that reach a level (about 170). No tester has such a save. VoiceOver reads the whole text. The fallback is dropping "Energy refilled." from a banner that already has 3 sentences, or letting such a banner run to 4 lines.
- A generator tap in the half second between a build's end and the app's wake-up for it is counted before that build's news (for example refused at 0 energy just before a level refills it).
- The core tests have not run on GitHub Actions for this branch: it is not pushed.
- Not tested: a real phone, VoiceOver start to finish, a narrower phone than the 17e.
