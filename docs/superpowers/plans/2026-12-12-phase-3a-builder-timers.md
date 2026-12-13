# Phase 3A (builder timers) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build part 3A of `docs/superpowers/specs/2026-12-12-phase-3-builds-and-levels-design.md` (sections 4, 6 and the 3A parts of 7 to 9): a blueprint with every part in is built by a builder over time, the next blueprint can be filled meanwhile, finishing happens as a function of `now` (so builds that end while the app is closed are reported when it opens), saves go to version 4, and a building read from a save is checked.

**Architecture:** The rules stay in the pure Swift package `Packages/MergevaleCore`. One function, `GameState.catchUp(now:)`, finishes due builds in time order, starts waiting ones when a builder comes free, and hands out milestones; it returns `TownNews`. Every core action that takes `now` calls it first. The app (`App/`) calls it when a save is read, when the app comes to the front, at the next build end, and before each action, and turns the news into one banner.

**Tech Stack:** Swift 5, SwiftUI (iOS 17), XCTest, XcodeGen.

---

## Ground rules for every task

- Branch `phase-3a`. Never push, merge or rebase. Commit at the end of each task with the message given, ending with these two lines:

```
Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01D2hRLBczL12cZMfq56vJcY
```

- Core tests: `cd /Users/flynnkavanaugh/Documents/GitHub/mergevale/Packages/MergevaleCore && swift test 2>&1 | grep -E "error:|failed|Executed .* tests" | tail -8` (expect `Executed N tests, with 0 failures`).
- App tests (after adding or renaming any file, run `xcodegen generate` first, or the new file is not built):

```
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate -q && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=461422F8-FC96-45C1-B551-232ADC249BE9' -derivedDataPath /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/dd-3a test 2>&1 | grep -E "error:|failed|Executed .* tests|TEST (SUCC|FAIL)" | tail -8
```

- Never install anything on the iPhone 17 simulator (UDID 60D753E3-1FFF-44B9-886C-5A5A48798B4B). It holds the owner's save.
- `Mergevale.xcodeproj` and `App/Info.plist` are generated. Never commit them, and never commit anything under `build/`.
- Docs and comments: plain words, no em or en dashes.
- Every commit leaves both test suites green. When a change makes an existing test fail, the task says which tests may change and how; any other failure is a bug in the new code.
- Write the failing test first, run it and see it fail, then write the code.

## File map

Core (`Packages/MergevaleCore/Sources/MergevaleCore/`):

| File | Change |
| --- | --- |
| `Earnings.swift` | settle compares time with the room left before making a whole number |
| `Economy.swift` | builders at start, cottage and Warehouse build times |
| `Buildings.swift` | `BuildingSpec.buildSeconds` |
| `Town.swift` | `Building.buildEndsAt`, checked decoding; `Town.blueprint` skips full buildings |
| `Builds.swift` (new) | `BuildState`, `Building.hasAllParts`, `Building.buildState` |
| `GameState+Builds.swift` (new) | `TownNews`, builders, `nextBuildEnd`, `buildSeconds(for:)`, `catchUp(now:)` |
| `GameState+Town.swift` | `AddPartResult.allPartsIn`; actions catch up first; remove only a true blueprint |
| `GameState+Shop.swift` | `buyPiece` catches up first |
| `GameState.swift` | version 4; the decoder no longer hands out milestones |
| `GameState+Milestones.swift` | doc comment only |

App (`App/`): `Model/BuildTime.swift` (new), `Model/GameModel.swift`, `Views/RootView.swift`, `Views/TownGridView.swift`, `Views/TownToolRow.swift`.

Tests: core `Packages/MergevaleCore/Tests/MergevaleCoreTests/` (new `BuildTests.swift`; changes to `EarningsTests.swift`, `SaveUpgradeTests.swift`, `BlueprintTests.swift`, and any test that finishes a second cottage or a Warehouse through `addPart`); app `AppTests/` (new `GameModelBuildTests.swift`, `BuildTimeTests.swift`; changes to `GameModelBakeryTests.swift`, `GameModelTownTests.swift`, `TownGridLabelsTests.swift`).

---

## Task 1: Earning math that cannot overflow

**Files:**
- Modify: `Packages/MergevaleCore/Sources/MergevaleCore/Earnings.swift`
- Test: `Packages/MergevaleCore/Tests/MergevaleCoreTests/EarningsTests.swift`

Why: `Int(elapsed / perUnit)` traps when a saved `earningSince` is very far in the past (a hand-edited save). Spec section 6.

- [ ] **Step 1: Write the failing test** (add to `EarningsTests`, following the file's existing helpers for a finished cottage on a road):

```swift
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
```

- [ ] **Step 2: Run it and see it fail** (the test process crashes on the `Int` conversion).

- [ ] **Step 3: Change `settle`** so the comparison happens on time, before any whole number is made. Replace the body after the two guards with:

```swift
        let elapsed = now.timeIntervalSince(since)
        let room = spec.bubbleCap - bubble
        if elapsed >= Double(room) * perUnit {
            bubble = spec.bubbleCap
            earningSince = now
        } else {
            // Below the room left, so the whole number is small.
            let earned = Int((elapsed / perUnit).rounded(.down))
            bubble += earned
            earningSince = since.addingTimeInterval(Double(earned) * perUnit)
        }
```

- [ ] **Step 4: Run the core tests.** All pass.

- [ ] **Step 5: Commit** `Core: earning math compares time with the room left, so no saved time can overflow it`.

---

## Task 2: Build times and building states

**Files:**
- Modify: `Economy.swift`, `Buildings.swift`, `Town.swift`, `GameState+Town.swift`
- Create: `Packages/MergevaleCore/Sources/MergevaleCore/Builds.swift`, `Packages/MergevaleCore/Tests/MergevaleCoreTests/BuildTests.swift`

Nothing creates a waiting or being-built building yet (the last part still finishes at once until Task 4), so no existing test changes.

- [ ] **Step 1: Write the failing tests** in the new `BuildTests.swift`:

```swift
import XCTest
@testable import MergevaleCore

final class BuildTests: XCTestCase {
    let t0 = Date(timeIntervalSinceReferenceDate: 800_000_000)

    func cottageParts() -> [Item] {
        Catalog.building(.cottage).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
    }

    func testBuildTimes() {
        XCTAssertEqual(Catalog.building(.cottage).buildSeconds, 15 * 60)
        XCTAssertEqual(Catalog.building(.warehouse).buildSeconds, 60 * 60)
        XCTAssertEqual(Catalog.building(.oven).buildSeconds, 0)
        XCTAssertEqual(Economy.startingBuilders, 1)
    }

    func testABuildingsStateFollowsItsPartsAndTimer() {
        var b = Building(id: 1, kind: .cottage, origin: Coord(0, 0))
        XCTAssertEqual(b.buildState, .blueprint)
        b.parts = cottageParts()
        XCTAssertTrue(b.hasAllParts)
        XCTAssertEqual(b.buildState, .waitingForBuilder)
        b.buildEndsAt = t0
        XCTAssertEqual(b.buildState, .beingBuilt(endsAt: t0))
        b.isFinished = true
        XCTAssertEqual(b.buildState, .finished)
    }

    func testAFullBuildingIsNotTheBlueprint() {
        var g = GameState()
        var full = Building(id: 1, kind: .cottage, origin: Coord(0, 0))
        full.parts = cottageParts()
        g.town.buildings = [full]
        g.town.nextBuildingID = 2
        XCTAssertNil(g.town.blueprint)
        XCTAssertNil(g.nextNeededPart)
        XCTAssertEqual(g.placeBlueprint(.cottage, at: Coord(4, 0)), .placed(id: 2), "the next blueprint can go down")
        XCTAssertEqual(g.town.blueprint?.id, 2)
    }

    func testOnlyATrueBlueprintCanBeRemoved() {
        var g = GameState()
        var full = Building(id: 1, kind: .cottage, origin: Coord(0, 0))
        full.parts = cottageParts()
        g.town.buildings = [full]
        XCTAssertEqual(g.removeBlueprint(1), .noSuchBlueprint)
        XCTAssertEqual(g.town.buildings.count, 1)
    }
}
```

- [ ] **Step 2: Run the core tests and see them fail to compile.**

- [ ] **Step 3: Add the numbers to `Economy.swift`** (inside the enum, after `warehouseCottageGoal`):

```swift
    /// Builders a town has from the start (phase 3 spec section 3). The Town Hall adds one in 3B.
    public static let startingBuilders = 1
    /// Seconds a builder takes for a cottage. The town's first cottage takes none (phase 3 spec section 4.2).
    public static let cottageBuildSeconds: TimeInterval = 15 * 60
    /// Seconds a builder takes for the Warehouse.
    public static let warehouseBuildSeconds: TimeInterval = 60 * 60
```

`Economy.swift` has no imports; add `import Foundation` at the top for `TimeInterval`.

- [ ] **Step 4: Add `buildSeconds` to `BuildingSpec`** in `Buildings.swift`. Add `import Foundation` at the top of the file. After `public let output: BuildingOutput` add:

```swift
    /// Seconds a builder takes once every part is in. 0 for the oven, which is finished the moment it is placed.
    public let buildSeconds: TimeInterval
```

In `Catalog.building(_:)` pass `buildSeconds: Economy.cottageBuildSeconds` for the cottage, `buildSeconds: 0` for the oven and `buildSeconds: Economy.warehouseBuildSeconds` for the Warehouse (as the last argument, after `output:`).

- [ ] **Step 5: Add `buildEndsAt` to `Building`** in `Town.swift`. After `earningSince`:

```swift
    /// The moment a builder finishes it. Nil until a builder starts (phase 3 spec section 4.1), and nil again once it is
    /// finished.
    public var buildEndsAt: Date?
```

and set `buildEndsAt = nil` in `init(id:kind:origin:)`.

- [ ] **Step 6: Create `Builds.swift`:**

```swift
import Foundation

/// Where a building stands on its way up (phase 3 spec section 4.1).
public enum BuildState: Equatable, Sendable {
    /// Still missing parts. At most one building in the town is a blueprint.
    case blueprint
    /// Every part is in and no builder is free yet.
    case waitingForBuilder
    /// A builder is on it; it is finished at `endsAt`.
    case beingBuilt(endsAt: Date)
    /// Built: it earns, bakes or adds storage.
    case finished
}

extension Building {
    /// True when every part the blueprint needs is in.
    public var hasAllParts: Bool { parts.count >= spec.partCount }

    public var buildState: BuildState {
        if isFinished { return .finished }
        if let endsAt = buildEndsAt { return .beingBuilt(endsAt: endsAt) }
        return hasAllParts ? .waitingForBuilder : .blueprint
    }
}
```

- [ ] **Step 7: `Town.blueprint`** in `Town.swift` becomes:

```swift
    /// The one blueprint still missing parts, if any. A building with every part in (waiting for a builder or being
    /// built) is not a blueprint any more (phase 3 spec section 4.1).
    public var blueprint: Building? {
        buildings.first { $0.buildState == .blueprint }
    }
```

- [ ] **Step 8: `removeBlueprint`** in `GameState+Town.swift`: its first guard becomes `guard let i = town.index(of: id), town.buildings[i].buildState == .blueprint else { return .noSuchBlueprint }`. Update its doc comment: "Removes blueprint `id` while it holds no parts. A building with every part in cannot be removed."

- [ ] **Step 9: Run the core tests.** All pass. Then run the app tests (the app reads `town.blueprint`; nothing should change).

- [ ] **Step 10: Commit** `Core: build times and the four building states`.

---

## Task 3: Catching up: builders, finishing and milestones as a function of now

**Files:**
- Create: `Packages/MergevaleCore/Sources/MergevaleCore/GameState+Builds.swift`
- Modify: `GameState+Town.swift`, `GameState+Shop.swift`, `GameState+Milestones.swift`
- Test: `BuildTests.swift`

The last part still finishes at once until Task 4, so in this task tests set up waiting and being-built buildings by hand.

- [ ] **Step 1: Write the failing tests** (add to `BuildTests`). Helpers first:

```swift
    /// A town with one finished cottage on the road at (2,8), so the next cottage takes its full build time.
    func gameWithFinishedCottage() -> GameState {
        var g = GameState()
        var done = Building(id: 1, kind: .cottage, origin: Coord(1, 8))
        done.parts = cottageParts()
        done.isFinished = true
        done.earningSince = t0
        g.town.buildings = [done]
        g.town.nextBuildingID = 2
        return g
    }

    /// Adds a building of `kind` at `origin` with every part in and no builder yet. Returns its id.
    @discardableResult
    func addFull(_ kind: BuildingKind, at origin: Coord, to g: inout GameState) -> Int {
        let id = g.town.nextBuildingID
        g.town.nextBuildingID += 1
        var b = Building(id: id, kind: kind, origin: origin)
        b.parts = Catalog.building(kind).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        g.town.buildings.append(b)
        return id
    }
```

Tests:

```swift
    func testCatchUpStartsAWaitingBuildingWhenABuilderIsFree() {
        var g = gameWithFinishedCottage()
        let id = addFull(.cottage, at: Coord(4, 0), to: &g)
        let news = g.catchUp(now: t0)
        XCTAssertEqual(news.finished, [])
        XCTAssertEqual(g.town.building(id: id)?.buildState, .beingBuilt(endsAt: t0.addingTimeInterval(900)))
        XCTAssertEqual(g.nextBuildEnd, t0.addingTimeInterval(900))
        XCTAssertEqual(g.buildersBusy, 1)
    }

    func testABuildFinishesAtItsEndMomentAndNotBefore() {
        var g = gameWithFinishedCottage()
        let id = addFull(.cottage, at: Coord(4, 0), to: &g)
        g.catchUp(now: t0)
        XCTAssertEqual(g.catchUp(now: t0.addingTimeInterval(899)).finished, [])
        XCTAssertEqual(g.catchUp(now: t0.addingTimeInterval(900)).finished, [id])
        let b = g.town.building(id: id)
        XCTAssertEqual(b?.isFinished, true)
        XCTAssertNil(b?.buildEndsAt)
        XCTAssertEqual(b?.bubble, 20, "the starting coins are added at the finish")
        XCTAssertEqual(b?.earningSince, t0.addingTimeInterval(900), "earning counts from the finish, not from the check")
        XCTAssertNil(g.nextBuildEnd)
    }

    func testEarningCountsFromTheFinishMomentWhenTheAppNoticesLater() {
        var g = gameWithFinishedCottage()
        let id = addFull(.cottage, at: Coord(4, 7), to: &g)  // touches the starting road at (3,7) and (3,8)
        g.catchUp(now: t0)
        let later = t0.addingTimeInterval(900 + 1800)
        g.catchUp(now: later)
        XCTAssertEqual(g.amountWaiting(in: id, now: later), 25, "20 to start plus 5 for the half hour since the finish")
    }

    func testTheTownsFirstCottageTakesNoTime() {
        var g = GameState()
        let id = addFull(.cottage, at: Coord(4, 0), to: &g)
        let news = g.catchUp(now: t0)
        XCTAssertEqual(news.finished, [id])
        XCTAssertEqual(g.town.building(id: id)?.earningSince, t0)
        XCTAssertEqual(news.milestones.landed.map(\.chain), [.bakery], "the Flour sack comes with the first cottage")
    }

    func testABuildingWaitsWhileTheBuilderIsBusyThenStartsWhenItIsFree() {
        var g = gameWithFinishedCottage()
        let cottage = addFull(.cottage, at: Coord(4, 0), to: &g)
        g.catchUp(now: t0)
        g.ownedBlueprints.insert(.warehouse)
        let warehouse = addFull(.warehouse, at: Coord(0, 0), to: &g)
        XCTAssertEqual(g.catchUp(now: t0.addingTimeInterval(60)).finished, [])
        XCTAssertEqual(g.town.building(id: warehouse)?.buildState, .waitingForBuilder)
        XCTAssertNil(g.town.blueprint, "a waiting building is not the blueprint")

        // The app was closed: the cottage ended at t0+900, so the Warehouse started then, not when the app opened.
        let news = g.catchUp(now: t0.addingTimeInterval(2000))
        XCTAssertEqual(news.finished, [cottage])
        XCTAssertEqual(g.town.building(id: warehouse)?.buildState, .beingBuilt(endsAt: t0.addingTimeInterval(900 + 3600)))
    }

    func testEverythingDueWhileClosedFinishesInTimeOrder() {
        var g = gameWithFinishedCottage()
        let cottage = addFull(.cottage, at: Coord(4, 0), to: &g)
        g.catchUp(now: t0)
        g.ownedBlueprints.insert(.warehouse)
        let warehouse = addFull(.warehouse, at: Coord(0, 0), to: &g)
        let news = g.catchUp(now: t0.addingTimeInterval(86_400))
        XCTAssertEqual(news.finished, [cottage, warehouse])
        XCTAssertEqual(g.storageCapacity, 16)
    }

    func testWaitingBuildingsStartOldestFirst() {
        var g = gameWithFinishedCottage()
        let a = addFull(.cottage, at: Coord(4, 0), to: &g)
        g.catchUp(now: t0)
        let b = addFull(.cottage, at: Coord(6, 0), to: &g)
        let c = addFull(.cottage, at: Coord(4, 2), to: &g)
        g.catchUp(now: t0.addingTimeInterval(901))
        XCTAssertEqual(g.town.building(id: a)?.isFinished, true)
        XCTAssertEqual(g.town.building(id: b)?.buildState, .beingBuilt(endsAt: t0.addingTimeInterval(1800)))
        XCTAssertEqual(g.town.building(id: c)?.buildState, .waitingForBuilder)
    }

    func testSettingTheClockBackNeverFinishesABuildEarly() {
        var g = gameWithFinishedCottage()
        let id = addFull(.cottage, at: Coord(4, 0), to: &g)
        g.catchUp(now: t0)
        let before = g
        XCTAssertTrue(g.catchUp(now: t0.addingTimeInterval(-3600)).isEmpty)
        XCTAssertEqual(g, before)
        XCTAssertEqual(g.catchUp(now: t0.addingTimeInterval(900)).finished, [id])
    }

    func testCatchUpHandsOutMilestonesWithNoBuildDue() {
        var g = gameWithFinishedCottage()  // a finished cottage and no Flour sack, like a 2A save
        XCTAssertEqual(g.catchUp(now: t0).milestones.landed.map(\.chain), [.bakery])
        XCTAssertTrue(g.catchUp(now: t0).isEmpty, "only once")
    }

    func testABuildingBeingBuiltMovesButTakesNoParts() {
        var g = gameWithFinishedCottage()
        let id = addFull(.cottage, at: Coord(4, 0), to: &g)
        g.catchUp(now: t0)
        g.storage = [Item(chain: .lumber, tier: 6)]
        XCTAssertEqual(g.addPart(fromStorage: 0, now: t0), .noBlueprint)
        XCTAssertEqual(g.moveBuilding(id, to: Coord(4, 2), now: t0), .moved)
        XCTAssertEqual(g.town.building(id: id)?.buildState, .beingBuilt(endsAt: t0.addingTimeInterval(900)))
    }

    func testAOneOfAKindBuildingBeingBuiltCountsAsInTheTown() {
        var g = gameWithFinishedCottage()
        g.ownedBlueprints.insert(.warehouse)
        addFull(.warehouse, at: Coord(0, 0), to: &g)
        g.catchUp(now: t0)
        XCTAssertEqual(g.blueprintStatus(.warehouse), .alreadyInTown)
        XCTAssertEqual(g.placeBlueprint(.warehouse, at: Coord(4, 0)), .alreadyInTown)
    }

    func testActionsCatchUpFirst() {
        var g = gameWithFinishedCottage()
        let id = addFull(.cottage, at: Coord(4, 0), to: &g)
        g.catchUp(now: t0)
        XCTAssertEqual(g.collect(from: id, now: t0.addingTimeInterval(960)), .collected(20),
                       "the build ended at t0+900, so collecting at t0+960 finds a finished cottage")
    }

    func testTheOvenNeedsNoBuilder() {
        var g = gameWithFinishedCottage()
        addFull(.cottage, at: Coord(4, 0), to: &g)
        g.catchUp(now: t0)
        g.storage = [Item(chain: .bakery, tier: 6)]
        guard case .placed(let oven) = g.placeProducer(fromStorage: 0, at: Coord(6, 6), now: t0) else {
            return XCTFail("the oven should be placed")
        }
        XCTAssertEqual(g.town.building(id: oven)?.buildState, .finished)
        XCTAssertEqual(g.buildersBusy, 1, "the builder is still on the cottage")
    }
```

- [ ] **Step 2: Run the core tests and see them fail to compile.**

- [ ] **Step 3: Create `GameState+Builds.swift`:**

```swift
import Foundation

/// What a catch-up found (phase 3 spec section 4.3): the buildings a builder finished, in the order they finished, and
/// the milestones reached.
public struct TownNews: Equatable, Sendable {
    /// Building ids, earliest finish first.
    public var finished: [Int] = []
    public var milestones = MilestoneNews()

    public init() {}

    public var isEmpty: Bool { finished.isEmpty && milestones.isEmpty }
}

extension GameState {
    /// How many buildings can be built at the same time. The Town Hall adds one in 3B.
    public var builderCount: Int { Economy.startingBuilders }

    /// Buildings a builder is on now.
    public var buildersBusy: Int {
        town.buildings.filter { !$0.isFinished && $0.buildEndsAt != nil }.count
    }

    /// The earliest moment a build under way finishes, nil when none is under way. The app checks again then.
    public var nextBuildEnd: Date? {
        town.buildings.compactMap { $0.isFinished ? nil : $0.buildEndsAt }.min()
    }

    /// How long a builder takes for `building` if it starts now: its kind's build time, except the town's first cottage,
    /// which takes none so the first session still ends with a finished cottage (phase 3 spec section 4.2).
    public func buildSeconds(for building: Building) -> TimeInterval {
        building.kind == .cottage && finishedCottages == 0 ? 0 : building.spec.buildSeconds
    }

    /// Brings the town up to `now` (phase 3 spec section 4.2): every build that ended by `now` finishes at its own end
    /// moment, in time order; a builder that comes free starts the oldest waiting building at that same moment; then the
    /// milestones are checked. A finished building starts earning from its end moment, with its starting amount added.
    /// Nothing ever finishes before its end, so setting the clock back changes nothing.
    ///
    /// Safe to call any time; calling it twice with the same `now` finds nothing the second time. Every action that takes
    /// `now` calls it first; the app also calls it on its own and shows what it returns.
    @discardableResult
    public mutating func catchUp(now: Date) -> TownNews {
        var news = TownNews()
        // The moments at which a builder came free. Builders already free count from `now`: the only building that can
        // be waiting for one is a building whose last part just went in.
        var freeSince = Array(repeating: now, count: max(0, builderCount - buildersBusy))
        while true {
            let due = nextDueBuild(by: now)
            let waiting = town.buildings.indices
                .filter { town.buildings[$0].buildState == .waitingForBuilder }
                .min { town.buildings[$0].id < town.buildings[$1].id }
            // A start and a finish at the same moment: the finish goes first, so the build that starts sees it.
            if let w = waiting, let start = freeSince.min(), due.map({ start < $0.endsAt }) ?? true {
                freeSince.remove(at: freeSince.firstIndex(of: start)!)
                town.buildings[w].buildEndsAt = start.addingTimeInterval(buildSeconds(for: town.buildings[w]))
            } else if let (i, endsAt) = due {
                finishBuild(at: i, moment: endsAt)
                news.finished.append(town.buildings[i].id)
                let cameFree = builderCount - buildersBusy - freeSince.count
                freeSince += Array(repeating: endsAt, count: max(0, cameFree))
            } else {
                break
            }
        }
        news.milestones = reachMilestones()
        return news
    }

    /// The build under way that ends first, if it ends by `now`. Equal end moments go by id.
    private func nextDueBuild(by now: Date) -> (index: Int, endsAt: Date)? {
        town.buildings.indices
            .compactMap { i -> (index: Int, endsAt: Date)? in
                guard case .beingBuilt(let endsAt) = town.buildings[i].buildState, endsAt <= now else { return nil }
                return (i, endsAt)
            }
            .min { ($0.endsAt, town.buildings[$0.index].id) < ($1.endsAt, town.buildings[$1.index].id) }
    }

    private mutating func finishBuild(at i: Int, moment: Date) {
        town.buildings[i].isFinished = true
        town.buildings[i].buildEndsAt = nil
        town.buildings[i].bubble = town.buildings[i].spec.startingAmount
        town.buildings[i].earningSince = moment
    }
}
```

- [ ] **Step 4: Actions catch up first.** Add `catchUp(now: now)` as the first line of `placeProducer`, `addPart`, `moveBuilding`, `layRoad`, `liftRoad` and `collect` in `GameState+Town.swift`, and of `buyPiece` in `GameState+Shop.swift`. In `settleTown`'s doc comment, add: "Actions call `catchUp(now:)` before this, so a build that ended is finished and earning first."

- [ ] **Step 5: `reachMilestones` doc comment** in `GameState+Milestones.swift`: replace "Called after a building is finished and after a save is read." with "Called at the end of every `catchUp(now:)`."

- [ ] **Step 6: Run the core tests.** Old and new tests should pass. The one kind of old failure allowed: an action that takes `now` now runs `catchUp`, which hands out a milestone (the Flour sack, the Warehouse blueprint) that the test's hand-built state had not received yet, so a board, `pendingGenerators`, `ownedBlueprints` or whole-state check changes. Likely places: tests built on `GameStateTownTests.gameWithFinishedCottage`, `BakeryTests.gameWithCottage`, and `BlueprintTests.build`. Fix such a test by handing the milestone out in its setup (call `g.catchUp(now: <the setup time>)` after building the state), unless the test is about that milestone, in which case leave it to Task 4. Any other failure is a bug in the new code. Run the app tests too.

- [ ] **Step 7: Commit** `Core: catchUp finishes due builds in time order and starts waiting ones`.

---

## Task 4: The last part starts a build

**Files:**
- Modify: `GameState+Town.swift`, `App/Model/GameModel.swift`, `App/Views/TownToolRow.swift`
- Create: `App/Model/BuildTime.swift`, `AppTests/BuildTimeTests.swift`, `AppTests/GameModelBuildTests.swift`
- Test: `BuildTests.swift`; existing tests listed in step 6

- [ ] **Step 1: Write the failing core tests** (add to `BuildTests`):

```swift
    func testTheLastPartOfASecondCottageStartsAFifteenMinuteBuild() {
        var g = gameWithFinishedCottage()
        guard case .placed(let id) = g.placeBlueprint(.cottage, at: Coord(4, 0)) else { return XCTFail() }
        g.storage = cottageParts()
        for _ in 0..<3 { _ = g.addPart(fromStorage: 0, now: t0) }
        guard case .allPartsIn(let doneID, let news) = g.addPart(fromStorage: 0, now: t0) else {
            return XCTFail("the fourth part fills the blueprint")
        }
        XCTAssertEqual(doneID, id)
        XCTAssertEqual(news.finished, [])
        XCTAssertEqual(g.town.building(id: id)?.buildState, .beingBuilt(endsAt: t0.addingTimeInterval(900)))
        XCTAssertNil(g.town.blueprint)
        XCTAssertTrue(g.storage.isEmpty)
    }

    func testTheLastPartOfTheFirstCottageFinishesItAtOnce() {
        var g = GameState()
        guard case .placed(let id) = g.placeBlueprint(.cottage, at: Coord(4, 0)) else { return XCTFail() }
        g.storage = cottageParts()
        for _ in 0..<3 { _ = g.addPart(fromStorage: 0, now: t0) }
        guard case .allPartsIn(_, let news) = g.addPart(fromStorage: 0, now: t0) else { return XCTFail() }
        XCTAssertEqual(news.finished, [id])
        XCTAssertEqual(g.town.building(id: id)?.bubble, 20)
        XCTAssertEqual(news.milestones.landed.map(\.chain), [.bakery])
    }

    func testTheLastPartWhileTheBuilderIsBusyLeavesTheBuildingWaiting() {
        var g = gameWithFinishedCottage()
        addFull(.cottage, at: Coord(4, 0), to: &g)
        g.catchUp(now: t0)
        g.ownedBlueprints.insert(.warehouse)
        guard case .placed(let id) = g.placeBlueprint(.warehouse, at: Coord(0, 0)) else { return XCTFail() }
        g.storage = Catalog.building(.warehouse).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        var last: AddPartResult = .noSuchPart
        while !g.storage.isEmpty { last = g.addPart(fromStorage: 0, now: t0.addingTimeInterval(60)) }
        XCTAssertEqual(last, .allPartsIn(id: id, news: TownNews()))
        XCTAssertEqual(g.town.building(id: id)?.buildState, .waitingForBuilder)
    }
```

- [ ] **Step 2: Run the core tests and see them fail to compile.**

- [ ] **Step 3: Change `AddPartResult` and `addPart`** in `GameState+Town.swift`. Replace the `finished(id:)` case with:

```swift
    /// That part was the last one. `news` is what the catch-up after it found: the town's first cottage finishes at once
    /// (its id is in `news.finished`); any other building is now being built, or waits for a builder.
    case allPartsIn(id: Int, news: TownNews)
```

and the end of `addPart` (after `town.buildings[i].parts.append(item)`) with:

```swift
        guard town.buildings[i].hasAllParts else { return .added(item) }
        return .allPartsIn(id: blueprint.id, news: catchUp(now: now))
```

Its doc comment becomes: "Moves the stored part at `index` into the blueprint. With the last part in, a free builder starts at `now` (phase 3 spec section 4.2)."

- [ ] **Step 4: Fix the core tests that change.** Run the core tests. Only these failures are allowed, each with its fix; do not change what a test checks beyond that:
  - A switch or check on the old `.finished(id:)` case: match `.allPartsIn` instead.
  - A test that finishes a building other than the town's first cottage through `addPart` and expects it finished: call `g.catchUp(now:)` with a moment at least the build time later (for example `now.addingTimeInterval(86_400)`).
  - A test that builds through `addPart` and then calls `reachMilestones()` expecting news (for example `BlueprintTests.testTheThirdCottageMakesTheWarehouseFree` and `testABoughtWarehouseIsNotUnlockedAgain`, and the Flour sack tests in `BakeryTests` built on `gameWithCottage`): the milestone is now handed out by the catch-up inside `addPart` or by the `catchUp(now:)` that finished the building, so a later `reachMilestones()` finds nothing. Read the news those return instead. For example, `BlueprintTests.build` returns the `TownNews` of the build (the `.allPartsIn` news merged with the news of the `catchUp(now:)` that finished it), and the test checks `build(...).milestones.unlocked`. The "only once" checks keep calling `reachMilestones()` and expect it empty.
  - A test that fills the board after building the first cottage and then expects the Flour sack to wait (`BakeryTests.testOnAFullBoardTheFlourSackWaits`): fill the board before the last part goes in, and read `news.milestones.waiting` from the `.allPartsIn` result.

- [ ] **Step 5: Create `App/Model/BuildTime.swift`** and its tests. Rules (phase 3 spec section 4.4): time left is rounded up to the whole minute; under 60 seconds (or none) it is "under 1 min"; the minutes are capped at 99,999 before any whole number is made, so a bad saved time cannot crash.

```swift
import Foundation

/// The time left on a build, for the chip, the banner and VoiceOver (phase 3 spec section 4.4).
enum BuildTime {
    /// "under 1 min", "14 min", "1 h", "1 h 5 min".
    static func short(_ seconds: TimeInterval) -> String {
        guard let (h, m) = hoursAndMinutes(seconds) else { return "under 1 min" }
        switch (h, m) {
        case (0, _): return "\(m) min"
        case (_, 0): return "\(h) h"
        default: return "\(h) h \(m) min"
        }
    }

    /// "under 1 minute", "1 minute", "14 minutes", "1 hour", "1 hour 5 minutes", "4 hours".
    static func spoken(_ seconds: TimeInterval) -> String {
        guard let (h, m) = hoursAndMinutes(seconds) else { return "under 1 minute" }
        let hours = h == 1 ? "1 hour" : "\(h) hours"
        let minutes = m == 1 ? "1 minute" : "\(m) minutes"
        switch (h, m) {
        case (0, _): return minutes
        case (_, 0): return hours
        default: return "\(hours) \(minutes)"
        }
    }

    /// Whole hours and minutes, rounded up to the minute; nil under a minute.
    private static func hoursAndMinutes(_ seconds: TimeInterval) -> (Int, Int)? {
        guard seconds >= 60 else { return nil }
        let minutes = Int(min((seconds / 60).rounded(.up), 99_999))
        return (minutes / 60, minutes % 60)
    }
}
```

`AppTests/BuildTimeTests.swift` checks, for `short` and `spoken`: 0 and 59 give the "under" text; 60 gives "1 min" / "1 minute"; 61 gives "2 min" / "2 minutes"; 900 gives "15 min" / "15 minutes"; 3600 gives "1 h" / "1 hour"; 3900 gives "1 h 5 min" / "1 hour 5 minutes"; 14_400 gives "4 h" / "4 hours"; 1e300 does not crash.

- [ ] **Step 6: Change `GameModel`.**
  - `putPart`: replace the `.finished` case with `.allPartsIn(let id, let news)`, then save:
    - `news.finished.contains(id)` (the town's first cottage): show `.townNews` with `newsText(news)` (below). With the first cottage that reads "Cottage finished! The Flour sack has arrived."
    - the building is `.beingBuilt(let endsAt)`: show `.townNews` "The \(spec.nameInSentence) is being built. Ready in \(BuildTime.short(endsAt.timeIntervalSince(now)))." With a second cottage that reads "The cottage is being built. Ready in 15 min."
    - otherwise (waiting): show `.townNews` "All parts are in. The \(spec.nameInSentence) waits for a builder." With the Warehouse: "All parts are in. The Warehouse waits for a builder."
    - Use one `let now = clock()` for the `addPart` call and the time left.
  - Add `newsText(_ news: TownNews) -> String?`, nil when the news is empty (phase 3 spec section 4.3). The finished part, from the kinds of `news.finished` in order:
    - one: "\(name) finished!";
    - two of different kinds: "\(first) and \(second) finished!";
    - two of the same kind, or three or more: "\(count) buildings finished!".
    - When a Warehouse is among them, add " Storage holds \(state.storageCapacity)." (so one Warehouse alone reads "Warehouse finished! Storage holds 16.", as in 2B).
    - Then the milestone sentences from the existing `milestoneText(_:)`, joined with a space.
  - Add `catchUp()` (it goes here, not in Task 5, so each finished-banner test is changed once):

```swift
    /// Brings the town up to now (phase 3 spec section 4.3): builds that ended are finished, waiting ones start, and
    /// milestones are handed out. What happened becomes one banner; the game is saved when anything changed.
    func catchUp() {
        catchUp(at: clock())
    }

    /// The catch-up behind `catchUp()`. Returns the banner text it showed, nil when nothing happened.
    @discardableResult
    private func catchUp(at now: Date) -> String? {
        let before = state
        let news = state.catchUp(now: now)
        let text = newsText(news)
        if let text {
            show(.townNews, text)
        }
        if state != before {
            save()
        }
        return text
    }
```

  - The two part-target checks (in `tapTownTile` case `.part` and in `dropPart`) become `guard let target = state.town.building(at: c), target.buildState == .blueprint else { ... }`, keeping the banner "Tap the blueprint to put the part in." A part tapped onto a building that is waiting or being built must not go into the blueprint elsewhere.
- `TownToolRow`: the Remove button's condition becomes `b.buildState == .blueprint && b.parts.isEmpty`.

- [ ] **Step 7: App tests.** New `AppTests/GameModelBuildTests.swift`, reusing the model helpers (temporary save URL, fixed clock) from `GameModelTownTests.swift`:
  - the last part of a second cottage shows "The cottage is being built. Ready in 15 min.", leaves `state.town.blueprint` nil, and the save file reloads with the building's `buildEndsAt` 15 minutes after the clock;
  - the last part of the town's first cottage still shows "Cottage finished! The Flour sack has arrived.";
  - the last Warehouse part while a cottage is being built shows "All parts are in. The Warehouse waits for a builder.";
  - with a part picked, tapping a building that is being built shows "Tap the blueprint to put the part in." and changes nothing (storage and parts unchanged);
  - the Remove button rule: `TownToolRow` is a view, so test the model path instead: picking a building that is being built and calling `removePickedBlueprint()` leaves it in the town.

  - `catchUp()` with the test clock moved past the build shows "Cottage finished!" and saves the finished cottage.

  Existing app tests that change, and only these: the tests in `GameModelBakeryTests.swift` that finish a cottage after one or two others ("Cottage finished! The Warehouse blueprint is free to build.", "Cottage finished!") and the Warehouse ("Warehouse finished! Storage holds 16."), and any test in `GameModelTownTests.swift` that finishes a second cottage through the model. Each keeps its 2B finished banner: after the last part, move the test clock past the build time (`clock.now = clock.now.addingTimeInterval(86_400)`; both files have a `Clock` object whose `now` can move) and call `model.catchUp()`, then check the same text as before. Where the test also checks the banner right after the last part, it now expects the being-built or waiting banner there.

- [ ] **Step 8: Run both test suites.** All pass.

- [ ] **Step 9: Commit** `Core and app: the last part starts a build; banners for being built and waiting`.

---

## Task 5: Saves version 4, checked buildings, and catching up when a save is read

**Files:**
- Modify: `GameState.swift`, `Town.swift`, `App/Model/GameModel.swift`
- Test: `SaveUpgradeTests.swift`, `AppTests/GameModelBuildTests.swift`, the tests named in step 5

- [ ] **Step 1: Write the failing core tests** (in `SaveUpgradeTests.swift`). Build JSON by encoding a `GameState`, then editing it as a dictionary with `JSONSerialization` (see the file's existing helpers):
  - a version 3 save (an encoded state with `"version": 3`, a finished cottage and a cottage blueprint with 2 parts) reads as version 4 with the same buildings, and `buildState` is `.finished` and `.blueprint`;
  - a building being built round-trips with its `buildEndsAt`, and the JSON has the key `buildEndsAt`; a finished building's JSON has no `buildEndsAt` key;
  - reading a 2A save with a finished cottage and no Flour sack leaves the board without the Flour sack; `catchUp(now:)` then lands it and reports it (this replaces the Flour sack check in `testA2ASaveLoadsUnchangedPlusTheFlourSack`, which keeps its other checks);
  - `testASaveWithThreeFinishedCottagesGainsTheWarehouseWhenRead` becomes: the Warehouse is owned after `catchUp(now:)`, not after reading;
  - each of these makes `JSONDecoder().decode(GameState.self, from:)` throw: a building with origin (7, 9) that is 2 by 2 (part of it off the grid); origin (-1, 0); a cottage with bubble -1; a cottage with bubble 31; a cottage holding 3 Timber walls; a cottage holding a Bakery oven piece; a finished cottage with 3 of its 4 parts; a cottage with `buildEndsAt` and 3 of its 4 parts.

- [ ] **Step 2: Run the core tests and see the new ones fail.**

- [ ] **Step 3: `GameState.swift`:**
  - `currentVersion = 4`. Its doc comment adds: "4 is phase 3A (build timers)."
  - Remove the `reachMilestones()` call at the end of `init(from:)`. Its doc comment's last sentence becomes: "Milestones are not handed out here: the app runs `catchUp(now:)` after reading a save and shows what it finds."
  - The phase 1 Clay pit step stays as it is.
  - Any other core test that relied on reading a save to hand out milestones (for example in `CodingTests.swift` or `BakeryTests.swift`) changes the same way: call `catchUp(now:)` after reading. Change nothing else in it.

- [ ] **Step 4: Checked decoding for `Building`** in `Town.swift`. Give `Building` explicit coding keys (the same names as today, plus `buildEndsAt`) and its own `init(from:)`; encoding stays synthesized.

```swift
    private enum CodingKeys: String, CodingKey {
        case id, kind, origin, parts, isFinished, bubble, earningSince, buildEndsAt
    }

    /// Reads a building and checks it (phase 3 spec section 6): every tile on the grid, the bubble between 0 and its cap,
    /// no part it does not take or more than it needs, and all parts in when it is finished or being built. A building
    /// that fails makes the whole save unreadable, so the app keeps it as `.corrupt` and starts a new game.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        kind = try c.decode(BuildingKind.self, forKey: .kind)
        origin = try c.decode(Coord.self, forKey: .origin)
        parts = try c.decode([Item].self, forKey: .parts)
        isFinished = try c.decode(Bool.self, forKey: .isFinished)
        bubble = try c.decode(Int.self, forKey: .bubble)
        earningSince = try c.decodeIfPresent(Date.self, forKey: .earningSince)
        buildEndsAt = try c.decodeIfPresent(Date.self, forKey: .buildEndsAt)
        if let problem {
            throw DecodingError.dataCorruptedError(forKey: .id, in: c, debugDescription: "Building \(id): \(problem)")
        }
    }

    /// Why this building cannot be right, nil when it can.
    private var problem: String? {
        // The origin first, so working out the other tiles cannot overflow.
        guard Town.contains(origin), tiles.allSatisfy(Town.contains) else { return "not on the grid" }
        guard (0...spec.bubbleCap).contains(bubble) else { return "bubble out of range" }
        guard parts.allSatisfy({ spec.needed($0) > 0 }), spec.parts.allSatisfy({ stillNeeds($0.item) >= 0 }) else {
            return "parts it does not take"
        }
        if (isFinished || buildEndsAt != nil) && !hasAllParts { return "finished or being built without all its parts" }
        return nil
    }
```

  Check that every existing save test still reads (2A and 2B buildings always pass these checks).

- [ ] **Step 5: The app catches up when a save is read.**
  - In `GameModel`, call `catchUp()` (added in Task 4) at the end of `init`, after the state is loaded.
  - In `RootView`, the announcement becomes `.onChange(of: model.notice?.id, initial: true)`, so a banner set while the model is made (before any view exists) is read out by VoiceOver too. `NoticeBanner` already clears a banner that is there when it appears (`.task(id:)` runs for the first value).
  - Existing app tests that build a model from a seeded save with a finished cottage and no Flour sack now see the Flour sack banner after `init` (2B landed it silently while reading). Where such a test asserts no notice, seed the Flour sack on the board or expect "The Flour sack has arrived."; change nothing else.

- [ ] **Step 6: App tests** (add to `GameModelBuildTests.swift`):
  - opening a save whose cottage build ended while the app was closed shows "Cottage finished!", and the save file now holds the finished cottage;
  - opening a version 2 save with a finished cottage and no Flour sack shows "The Flour sack has arrived." and puts it on the board;
  - opening a save with a building off the grid starts a new game and keeps the file as `.corrupt`;
  - `catchUp()` past a cottage and the Warehouse behind it shows "Cottage and Warehouse finished! Storage holds 16."; past three cottage builds, "3 buildings finished!";
  - `catchUp()` with nothing due shows no notice and does not rewrite the save file (compare the file's bytes before and after).

- [ ] **Step 7: Run both test suites.** All pass.

- [ ] **Step 8: Commit** `Core and app: saves version 4, checked buildings, catching up when a save is read`.

---

## Task 6: Catching up while the app runs

**Files:**
- Modify: `App/Model/GameModel.swift`, `App/Views/RootView.swift`
- Test: `AppTests/GameModelBuildTests.swift`

- [ ] **Step 1: Write the failing tests:**
  - `model.nextBuildEnd` is the end of the build under way and nil with none;
  - `model.timeLeft(on: id)` is the end minus the clock for a building being built, and nil for a blueprint, a waiting building and a finished one;
  - an action reports a finish that is due first: with a cottage being built and the clock moved past its end, collecting another finished cottage leaves the notice "Cottage finished!" (collecting coins shows no banner of its own) and the being-built cottage is finished.

- [ ] **Step 2: Run the app tests and see them fail.**

- [ ] **Step 3: `GameModel`:**
  - `var nextBuildEnd: Date? { state.nextBuildEnd }`.
  - `func timeLeft(on id: Int) -> TimeInterval?`: for a building in `.beingBuilt(let endsAt)`, `max(0, endsAt.timeIntervalSince(clock()))`; otherwise nil.
  - Add `private func caughtUpNow() -> (now: Date, news: String?) { let now = clock(); return (now, catchUp(at: now)) }` and use its `now` in place of `clock()` in every action that changes the town or spends: `tapTownTile`, `putProducer`, `putPart`, `collect`, `buyPiece`, `moveBuilding`. Reads used while drawing (`amountWaiting`, `price(of:)`, `timeLeft`, `needsRoad`) keep `clock()` and never catch up, so drawing never changes the game.
  - `putPart` joins: when the catch-up found news and `putPart` then shows its own banner, the banner is the news text followed by the `putPart` text (with the existing `joined(_:_:)`), so milestone news, which is given only once, is never lost. In the other actions an own banner may replace a catch-up banner; the timer below normally reports a finish before the player taps.
  - Test for the join: with a cottage being built whose end has passed and the last part of the next cottage in storage, putting the part in shows "Cottage finished! The cottage is being built. Ready in 15 min." 

- [ ] **Step 4: `RootView`:**

```swift
    @Environment(\.scenePhase) private var scenePhase
```

and on the `TabView`, after the existing `.onChange(of: model.notice?.id)`:

```swift
        // Builds that ended while the app was in the background are reported when it comes back.
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { model.catchUp() }
        }
        // Wakes at the next build end. A new end restarts the task. The loop covers a wake before the end (the clock was
        // set back): it waits again. The wait is capped at an hour, so a bad saved end cannot overflow the sleep.
        .task(id: model.nextBuildEnd) {
            while let end = model.nextBuildEnd, !Task.isCancelled {
                let wait = min(max(0, end.timeIntervalSinceNow), 3600) + 0.5
                try? await Task.sleep(for: .seconds(wait))
                guard !Task.isCancelled else { return }
                model.catchUp()
            }
        }
```

- [ ] **Step 5: Run both test suites.** All pass.

- [ ] **Step 6: Commit** `App: catching up at the next build end, on return to the app, and before each action`.

---

## Task 7: Waiting and being-built buildings on the town

**Files:**
- Modify: `App/Views/TownGridView.swift`
- Test: `AppTests/TownGridLabelsTests.swift`, `AppTests/GameModelBuildTests.swift`

Behavior (phase 3 spec section 4.4):

- A building that is waiting or being built shows its finished picture at 50 percent opacity inside the dashed blueprint outline (the same outline `BlueprintView` draws), at the same size and offset as the finished picture.
- Where the coin bubble sits, a chip: `hammer.fill` and `BuildTime.short(timeLeft)` while being built; `hourglass` and "Waiting" while waiting. The chip copies the bubble's look (white capsule, shadow, `Typeface.fixed(Typeface.bold, size: 14)`, 18 point symbol, at least 44 by 44 points) and takes no taps (`allowsHitTesting(false)`). Tapping the building picks it to move, as now.
- The time left comes from `model.timeLeft(on:)`, so the chip follows the clock between catch-ups; the town's `TimelineView` (every 30 seconds) redraws it.
- VoiceOver: add `static func buildLabel(_ b: Building, timeLeft: TimeInterval?, place: String) -> String` beside `finishedLabel`: "Cottage, being built, ready in 14 minutes, column 2, row 7" (with `BuildTime.spoken`) and "Warehouse, all parts in, waiting for a builder, column 5, row 8". `tileLabel` uses it for those two states; the blueprint label and `finishedLabel` stay as they are.
- `needsRoad` already returns false for a building that is not finished; keep it so (no "No road" badge while waiting or being built).

- [ ] **Step 1: Write the failing tests:** `buildLabel` for a cottage with 840 seconds left and for a waiting Warehouse (the exact strings above); `needsRoad` is false for a cottage being built off the road.
- [ ] **Step 2: Run them and see them fail.**
- [ ] **Step 3: Write the view code.**
- [ ] **Step 4: Run both test suites.** All pass.
- [ ] **Step 5: Commit** `App: faded picture, countdown chip and VoiceOver text for buildings under way`.

---

## Task 8: Docs

**Files:**
- Modify: `README.md`, `docs/RELEASING.md`, `docs/superpowers/specs/2026-12-12-phase-3-builds-and-levels-design.md` (only if the build differs), this plan (a `## Status` section at the end)

- [ ] **Step 1: `README.md`:** a short "Builders (phase 3A)" section: a full blueprint is built by a builder (cottage 15 minutes, Warehouse 1 hour; the town's first cottage at once); one builder, so a second full blueprint waits; the next blueprint can be placed and filled meanwhile; builds that end while the app is closed are reported when it opens; the countdown chip and the faded picture. Fix any README line that says the last part finishes a building.
- [ ] **Step 2: `docs/RELEASING.md`:** a list "On the next tester build (after phase 3B), also try" with: fill a second cottage and watch the countdown; fill the Warehouse while the cottage builds and see "Waiting"; close the app past a build end and reopen. Keep the 0.2.0 sections as they are.
- [ ] **Step 3: The plan's `## Status` section:** what changed from this plan and what was left for later.
- [ ] **Step 4: Commit** `Docs: phase 3A builders in the README, RELEASING and plan status`.

---

## Task 9: Checks (run by the controller, not a subagent)

- Both suites green; counts recorded.
- A throwaway UI test from seeded saves on the iPhone 17e (never committed; the 2B method in `docs/RELEASING.md` and the 2B plan status): the last part of a second cottage shows the banner and a "15 min" chip; a seed whose build ended an hour ago opens with "Cottage finished!", and that banner is gone after about 4 seconds; a waiting Warehouse shows the "Waiting" chip; screenshots at large, xxxLarge and the largest text size (town tiles stay 44 points, the chip stays inside its building's column).
- The owner's save: back it up from the iPhone 17 simulator's data container without installing anything there, decode the copy with the new core in a test, and check it reads unchanged. Installing on the iPhone 17 waits for the 3B tester build.
- A whole-branch review by a fresh reviewer against the spec's sections 4, 6 and 9 (3A).

---

## Status

Built on `phase-3a`, 2026-12-12. Core tests 191 (157 before 3A), app tests 168 (129 before), all passing.

What changed from this plan:
- The save keeps the build's end (`buildEndsAt`), not its start; the spec was changed to match before Task 1.
- After the mid-branch review, the read checks were split: an impossible shape (a building or road off the grid, a part a blueprint cannot take, too many of a part, a build end without every part, a bad building id counter) makes the save unreadable, while amounts (a bubble over its cap, coins, road stock) are clamped and a finished building's parts are not checked. Caps and part lists are starting values to tune, so a later change to them must not throw saves away. Spec section 6 states this.
- Tests were added that fail if any action stops catching up first (lay or lift road, move, add a part, place the oven, buy a piece).
- Every app action joins the catch-up news it found in front of its own banner, not only putting a part in; sending to town, starting to place and buying a blueprint also catch up first. Buying a blueprint that the catch-up just made free spends nothing and goes on to placing.
- Banner wording beyond spec 4.3: two buildings of the same kind read "2 buildings finished!", and the second name is lowercase ("Warehouse and cottage finished! Storage holds 16.").
- The "under 1 min" chip is wider than a cottage (about 116 points against 88) and overlaps a neighbouring tile by about 14 points each side for that last minute. It takes no taps. Kept as is.
- The countdown rounds up, so it goes from "2 min" to "under 1 min" without showing "1 min", as the spec's wording allows.

Checks run:
- A throwaway UI test from seeded saves on the iPhone 17e (not committed): the last part of a second cottage shows "The cottage is being built. Ready in 15 min." and a 15 min chip; a cottage being built and a waiting Warehouse show "10 min" and "Waiting"; a seed whose build ended while the app was closed opens with "Cottage finished!", the banner clears, and the waiting Warehouse has started ("30 min"). Screenshots at large, xxxLarge and the largest text size: town tiles stay 44 points and the chips fit.
- The owner's save: the backup taken in 2B (`build/saves/flynn-iphone17-save-2026-12-12.json`, a phase 1 board) decodes with the 3A core unchanged, and its first catch-up finds nothing. Nothing was installed on the iPhone 17 simulator.
- Two reviews: one after Task 5 and a final whole-branch review. Both found no critical issues; every finding was fixed or is listed here.

Left for 3B:
- Catch-up banners arrive without a tap and can time out under the Shop sheet or the Build dialog; long joined banners can be cut at large text sizes (2 lines for 3 seconds).
- Milestone sentences put arrivals before freed blueprints; spec 5.3 wants the level first, then freed blueprints, then arrivals.
- The level must be saved (version 5) so "Town level N!" is told exactly once.
