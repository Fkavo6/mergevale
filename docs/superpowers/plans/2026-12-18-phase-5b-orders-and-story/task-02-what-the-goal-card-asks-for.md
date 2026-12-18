### Task 2: What the Goal card asks for

**Files:**
- Create (tests): `Packages/MergevaleCore/Tests/MergevaleCoreTests/GoalTests.swift`
- Modify: `Packages/MergevaleCore/Sources/MergevaleCore/Board.swift`, `Packages/MergevaleCore/Sources/MergevaleCore/Poster.swift`

`GameState.goal` picks the poster line to show and what makes it true next, by the rules of spec 5.1 and 5.3: an open blueprint's own line first, then the first line in printed order that is not true, is not being built and can be worked on now; when nothing can be worked on, the line being built; with all eight true, the points left to level 3. `GoalStep.send` is beyond the spec (D7). The words come later, in Task 12.

- [ ] **Step 1: The tests first.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-02-what-the-goal-card-asks-for.md --tests`

**Create `Packages/MergevaleCore/Tests/MergevaleCoreTests/GoalTests.swift`:**

```swift
import Foundation
import MergevaleCore
import XCTest

/// What the Goal card asks for in each state of the town (phase 5 spec sections 5.1 and 5.3).
final class GoalTests: XCTestCase {
    private let t0 = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private let wall = Item(chain: .lumber, tier: 6)
    private let foundation = Item(chain: .stone, tier: 6)
    private let oven = Item(chain: .bakery, tier: 6)
    private let bed = Item(chain: .garden, tier: 6)

    /// A new game with these finished buildings, its milestones handed out, so the generators and free blueprints match.
    private func game(_ kinds: BuildingKind...) -> GameState {
        game(kinds)
    }

    private func game(_ kinds: [BuildingKind]) -> GameState {
        var g = GameState.newGame()
        for kind in kinds { add(kind, finished: true, to: &g) }
        g.catchUp(now: t0)
        return g
    }

    /// Adds a building that is finished, or that has all its parts and is being built. Tiles do not matter to the goal.
    private func add(_ kind: BuildingKind, finished: Bool, to g: inout GameState) {
        var b = Building(id: g.town.nextBuildingID, kind: kind, origin: Coord(0, 0))
        b.isFinished = finished
        if !finished {
            b.parts = b.spec.parts.flatMap { Array(repeating: $0.item, count: $0.count) }
            b.buildEndsAt = t0.addingTimeInterval(600)
        }
        g.town.nextBuildingID += 1
        g.town.buildings.append(b)
    }

    func testANewGameAsksForTheFirstCottage() {
        XCTAssertEqual(game().goal, Goal(line: .bakersCottage, step: .putDown(.cottage, cottage: 1)))
    }

    func testAnOpenBlueprintNamesItsNextPart() {
        var g = game()
        g.town.buildings = [Building(id: 1, kind: .cottage, origin: Coord(0, 0))]
        XCTAssertEqual(g.goal, Goal(line: .bakersCottage, step: .make(wall)))
        g.board[Coord(0, 0)] = .item(foundation)
        XCTAssertEqual(g.goal.step, .send(foundation), "a part on the board goes before one to make")
        g.storage = [wall]
        XCTAssertEqual(g.goal.step, .putIn(wall, .cottage), "a part in storage goes before one on the board")
        g.town.buildings[0].parts = [wall, wall]
        XCTAssertEqual(g.goal.step, .send(foundation), "a stored part the blueprint has enough of does not count")
    }

    func testEachCottageBlueprintShowsItsOwnLine() {
        for (finished, line) in [(0, PosterLine.bakersCottage), (1, .shopCottage), (2, .gardener)] {
            var g = game(Array(repeating: .cottage, count: finished))
            g.town.buildings.append(Building(id: 9, kind: .cottage, origin: Coord(0, 0)))
            XCTAssertEqual(g.goal.line, line)
        }
        var fourth = game(.cottage, .cottage, .cottage)
        fourth.town.buildings.append(Building(id: 9, kind: .cottage, origin: Coord(0, 0)))
        XCTAssertEqual(fourth.goal, Goal(line: nil, step: .make(wall)), "a fourth cottage keeps no line")
    }

    func testACottageBeingBuiltLeavesTheNextOneItsOwnLine() {
        var g = game(.cottage)
        add(.cottage, finished: false, to: &g)
        g.town.buildings.append(Building(id: 9, kind: .cottage, origin: Coord(0, 0)))
        XCTAssertEqual(g.goal.line, .gardener)
    }

    func testTheWarehouseAndTownHallBlueprintsShowTheirLines() {
        for (kind, line) in [(BuildingKind.warehouse, PosterLine.warehouse), (.townhall, .townHall)] {
            var g = game(.cottage)
            g.town.buildings.append(Building(id: 9, kind: kind, origin: Coord(0, 0)))
            XCTAssertEqual(g.goal, Goal(line: line, step: .make(wall)))
        }
    }

    func testLinesComeInPrintedOrderPastTheOnesBeingBuilt() {
        var g = game(.cottage)
        XCTAssertEqual(g.goal, Goal(line: .shopCottage, step: .putDown(.cottage, cottage: 2)))
        add(.cottage, finished: false, to: &g)
        XCTAssertEqual(g.goal, Goal(line: .bread, step: .make(oven)), "line 2 is being built, so line 3 is next")
        g.board[Coord(0, 0)] = .item(oven)
        XCTAssertEqual(g.goal.step, .send(oven))
        g.storage = [oven]
        XCTAssertEqual(g.goal.step, .place(oven))
    }

    func testBreadWaitsForTheFlourSackOnTheBoard() {
        var g = game(.cottage, .cottage)
        for c in Board.allCoords where g.board[c] == .generator(Generator(chain: .bakery)) { g.board[c] = nil }
        g.pendingGenerators = [.bakery]
        XCTAssertEqual(g.goal, Goal(line: .gardener, step: .putDown(.cottage, cottage: 3)))
    }

    func testTheWarehouseIsBoughtBeforeLevel2AndFreeAfter() {
        var early = game(.cottage, .cottage, .oven)
        add(.cottage, finished: false, to: &early)
        XCTAssertEqual(early.goal, Goal(line: .warehouse, step: .getBlueprint(.warehouse, price: 120, freeAtLevel: 2)))
        let later = game(.cottage, .cottage, .cottage, .oven, .parkbed)
        XCTAssertEqual(later.goal, Goal(line: .warehouse, step: .putDown(.warehouse, cottage: nil)))
    }

    func testAParkBedComesFromTheFlowerBasket() {
        XCTAssertEqual(game(.cottage, .cottage, .cottage, .oven).goal, Goal(line: .park, step: .make(bed)))
    }

    func testTheTownHallIsBoughtAtLevel2AndFreeAtLevel3() {
        let level2 = game(.cottage, .cottage, .cottage, .oven, .parkbed, .warehouse)
        XCTAssertEqual(level2.goal, Goal(line: .townHall, step: .getBlueprint(.townhall, price: 300, freeAtLevel: 3)))
        let level3 = game(.cottage, .cottage, .cottage, .oven, .parkbed, .parkbed, .warehouse)
        XCTAssertEqual(level3.goal, Goal(line: .townHall, step: .putDown(.townhall, cottage: nil)))
    }

    func testWithOnlyBuildsLeftTheCardWaitsForTheFirstOne() {
        var g = game(.cottage, .cottage, .cottage, .oven, .parkbed, .warehouse)
        add(.townhall, finished: false, to: &g)
        XCTAssertEqual(g.goal, Goal(line: .townHall, step: .wait(.townhall, endsAt: t0.addingTimeInterval(600))))
        g.town.buildings[g.town.buildings.count - 1].buildEndsAt = nil
        XCTAssertEqual(g.goal.step, .wait(.townhall, endsAt: nil), "waiting for a builder")
    }

    func testAllLinesTrueShowsThePointsThenPlainCottages() {
        let level2 = game(.cottage, .cottage, .cottage, .oven, .parkbed, .warehouse, .townhall)
        XCTAssertEqual(level2.goal, Goal(line: nil, step: .reachTopLevel(points: 5)))
        let level3 = game(.cottage, .cottage, .cottage, .oven, .parkbed, .parkbed, .warehouse, .townhall)
        XCTAssertEqual(level3.goal, Goal(line: nil, step: .putDown(.cottage, cottage: nil)))
    }

    func testTheGoalNamesAPieceWhenOnlyAWaitingGeneratorIsLeft() {
        var g = game(.cottage, .cottage, .cottage, .parkbed, .warehouse, .townhall)
        for c in Board.allCoords where g.board[c] == .generator(Generator(chain: .bakery)) { g.board[c] = nil }
        g.pendingGenerators = [.bakery]
        XCTAssertEqual(g.goal, Goal(line: .bread, step: .make(oven)))
    }
}
```

- [ ] **Step 2: See them fail.** `cd Packages/MergevaleCore && swift test --filter "GoalTests"`.

Expected: the build fails; one of the errors is `value of type 'GameState' has no member 'goal'`.

- [ ] **Step 3: The code.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-02-what-the-goal-card-asks-for.md --code`

**Edit `Packages/MergevaleCore/Sources/MergevaleCore/Board.swift`:**

```diff
--- a/Packages/MergevaleCore/Sources/MergevaleCore/Board.swift
+++ b/Packages/MergevaleCore/Sources/MergevaleCore/Board.swift
@@ -177,3 +177,16 @@ extension Board {
         return nil
     }
 }
+
+extension Board {
+    /// The first cell, in reading order, that holds `item`; nil when none does. An order takes the piece from here (phase 5
+    /// spec section 5.1).
+    public func firstCell(of item: Item) -> Coord? {
+        Board.allCoords.first { self[$0] == .item(item) }
+    }
+
+    /// True when the generator of `chain` is on the board. One that still waits for a free cell does not count.
+    public func hasGenerator(_ chain: ChainID) -> Bool {
+        cells.contains(.generator(Generator(chain: chain)))
+    }
+}
```

**Edit `Packages/MergevaleCore/Sources/MergevaleCore/Poster.swift`:**

```diff
--- a/Packages/MergevaleCore/Sources/MergevaleCore/Poster.swift
+++ b/Packages/MergevaleCore/Sources/MergevaleCore/Poster.swift
@@ -1,3 +1,5 @@
+import Foundation
+
 /// The eight lines of Tansy's poster, in printed order (phase 5 spec section 5.3). Whether a line is true is worked out from
 /// the town (`GameState.isTrue`), never saved. Finished buildings are never removed, so a true line stays true.
 public enum PosterLine: Int, CaseIterable, Sendable {
@@ -49,3 +51,149 @@ extension GameState {
         PosterLine.allCases.allSatisfy(isTrue)
     }
 }
+
+/// What the Goal card asks for next (phase 5 spec sections 5.1 and 5.3). The app turns it into words.
+public enum GoalStep: Equatable, Sendable {
+    /// Make this town piece on the board.
+    case make(Item)
+    /// The piece is made and still on the board: send it to the town.
+    case send(Item)
+    /// The piece is in storage and the open blueprint of this kind takes it.
+    case putIn(Item, BuildingKind)
+    /// The Bakery oven or a Park bed is in storage: place it on the town.
+    case place(Item)
+    /// A blueprint the player has can go down. `cottage` is 1, 2 or 3 for the cottage that keeps a poster line, nil for any
+    /// other blueprint.
+    case putDown(BuildingKind, cottage: Int?)
+    /// A blueprint that must be bought for `price` coins or waits for town level `freeAtLevel`.
+    case getBlueprint(BuildingKind, price: Int, freeAtLevel: Int)
+    /// Nothing can be worked on until this building is finished. `endsAt` is nil while it waits for a builder.
+    case wait(BuildingKind, endsAt: Date?)
+    /// Every line is true, and the town needs this many more points for the top level.
+    case reachTopLevel(points: Int)
+}
+
+/// The Goal card: a line of the poster that is not true yet, and what makes it true next.
+public struct Goal: Equatable, Sendable {
+    /// Nil for a building that keeps no line (a fourth cottage), and once every line is true.
+    public let line: PosterLine?
+    public let step: GoalStep
+
+    public init(line: PosterLine?, step: GoalStep) {
+        self.line = line
+        self.step = step
+    }
+}
+
+extension GameState {
+    /// What the Goal card shows now (phase 5 spec section 5.3): the open blueprint's own line and next part; otherwise the
+    /// first line, in printed order, that can be worked on; otherwise the first line being built; and once every line is
+    /// true, the points to the top level, then a plain cottage.
+    public var goal: Goal {
+        if let blueprint = town.blueprint {
+            return Goal(line: line(keptBy: blueprint), step: nextPartStep(for: blueprint))
+        }
+        let open = PosterLine.allCases.filter { !isTrue($0) }
+        for line in open {
+            if let step = workableStep(for: line) { return Goal(line: line, step: step) }
+        }
+        for line in open {
+            if let building = buildingUnderWay(for: line) {
+                return Goal(line: line, step: .wait(building.kind, endsAt: building.buildEndsAt))
+            }
+        }
+        // Only a line whose generator still waits for a free cell is left.
+        if let line = open.first { return Goal(line: line, step: .make(GameState.piece(for: line))) }
+        if let needed = townLevel.nextLevelPoints {
+            return Goal(line: nil, step: .reachTopLevel(points: needed - townLevel.points))
+        }
+        return Goal(line: nil, step: .putDown(.cottage, cottage: nil))
+    }
+
+    /// Cottages whose parts are all in, finished or not. The next cottage is this many plus one.
+    private var cottagesStarted: Int {
+        town.buildings.filter { $0.kind == .cottage && ($0.isFinished || $0.hasAllParts) }.count
+    }
+
+    /// The line that cottage number `n` keeps: 1, 2 and 4 for the first three, none after that.
+    private static func line(ofCottage n: Int) -> PosterLine? {
+        switch n {
+        case 1: return .bakersCottage
+        case 2: return .shopCottage
+        case 3: return .gardener
+        default: return nil
+        }
+    }
+
+    /// The line an open blueprint will make true, nil for a cottage past the third.
+    private func line(keptBy blueprint: Building) -> PosterLine? {
+        switch blueprint.kind {
+        case .cottage: return GameState.line(ofCottage: cottagesStarted + 1).flatMap { isTrue($0) ? nil : $0 }
+        case .warehouse: return .warehouse
+        case .townhall: return .townHall
+        case .oven, .parkbed: return nil
+        }
+    }
+
+    /// The next part of an open blueprint: one already in storage first, then one waiting on the board, then the first
+    /// missing one to make. Parts go in the blueprint's own order.
+    private func nextPartStep(for blueprint: Building) -> GoalStep {
+        let missing = blueprint.spec.parts.map(\.item).filter { blueprint.stillNeeds($0) > 0 }
+        if let stored = missing.first(where: storage.contains) { return .putIn(stored, blueprint.kind) }
+        if let made = missing.first(where: { board.firstCell(of: $0) != nil }) { return .send(made) }
+        // A blueprint always misses a part; once it has them all it is not a blueprint any more.
+        return .make(missing.first ?? blueprint.spec.parts[0].item)
+    }
+
+    /// The town piece that keeps line 3 or line 5; a Timber wall, the cottage's first part, for the others.
+    private static func piece(for line: PosterLine) -> Item {
+        switch line {
+        case .bread: return Item(chain: .bakery, tier: 6)
+        case .park: return Item(chain: .garden, tier: 6)
+        default: return Item(chain: .lumber, tier: 6)
+        }
+    }
+
+    /// What to do for `line` now, nil when it cannot be worked on: its building is already being built, its generator is
+    /// not on the board, or the town's level is too low.
+    private func workableStep(for line: PosterLine) -> GoalStep? {
+        switch line {
+        case .bakersCottage: return cottagesStarted < 1 ? .putDown(.cottage, cottage: 1) : nil
+        case .shopCottage: return cottagesStarted < 2 ? .putDown(.cottage, cottage: 2) : nil
+        case .gardener: return cottagesStarted < 3 ? .putDown(.cottage, cottage: 3) : nil
+        case .bread, .park:
+            let piece = GameState.piece(for: line)
+            guard board.hasGenerator(piece.chain) else { return nil }
+            if storage.contains(piece) { return .place(piece) }
+            return board.firstCell(of: piece) == nil ? .make(piece) : .send(piece)
+        case .warehouse: return blueprintStep(.warehouse)
+        case .townHall, .bell:
+            return townLevel.level >= Economy.townHallBuyableFromLevel ? blueprintStep(.townhall) : nil
+        }
+    }
+
+    /// Put blueprint `kind` down, or how to get it first. Nil when the town already has it.
+    private func blueprintStep(_ kind: BuildingKind) -> GoalStep? {
+        switch blueprintStatus(kind) {
+        case .ready: return .putDown(kind, cottage: nil)
+        case .toGet(let price, let levelNeeded, _, _):
+            return .getBlueprint(kind, price: price, freeAtLevel: levelNeeded)
+        case .alreadyInTown, .notABlueprint: return nil
+        }
+    }
+
+    /// The building that will make `line` true and has all its parts. For a cottage line it is the cottage with the lowest
+    /// id that is not finished.
+    private func buildingUnderWay(for line: PosterLine) -> Building? {
+        let kind: BuildingKind
+        switch line {
+        case .bakersCottage, .shopCottage, .gardener: kind = .cottage
+        case .warehouse: kind = .warehouse
+        case .townHall, .bell: kind = .townhall
+        case .bread, .park: return nil
+        }
+        return town.buildings
+            .filter { $0.kind == kind && !$0.isFinished && $0.hasAllParts }
+            .min { $0.id < $1.id }
+    }
+}
```

- [ ] **Step 4: The same tests pass.** Run Step 2's commands again.

Expected tests in each class, 0 failures: GoalTests 13.

- [ ] **Step 5: Everything passes.** All core tests and all app tests (they can run at the same time).

Expected: core 301, app 469, 0 failures.

- [ ] **Step 6: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git status --short
git add Packages/MergevaleCore/Sources/MergevaleCore/Board.swift \
  Packages/MergevaleCore/Sources/MergevaleCore/Poster.swift \
  Packages/MergevaleCore/Tests/MergevaleCoreTests/GoalTests.swift
git commit -m "The goal: which poster line, and what makes it true next"
git status --short
```

Expected: only the files of this task, then nothing. Add your harness's attribution lines to the commit.

