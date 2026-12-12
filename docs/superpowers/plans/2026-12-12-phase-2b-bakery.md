# Phase 2B (bakery, blueprints, shop pieces, quarry scene) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build phase 2B from `docs/superpowers/specs/2026-12-12-phase-2b-bakery-design.md`: the Bakery chain and Flour sack, the Bakery oven and bread baskets, the next-part rule and the quarry scene, tier 3 and 4 pieces in the shop with rising prices, and the Warehouse blueprint (earned or bought) that adds storage.

**Architecture:** Game rules go in the pure Swift package `Packages/MergevaleCore` as functions of `now` (and a `Calendar` for the shop), returning result enums like the 2A town actions. The SwiftUI app (`App/`) calls them through `GameModel`, which shows banners and saves. Art is SVG in `Art/` rendered to PNG by `tools/art/export.mjs`.

**Tech Stack:** Swift 5, SwiftUI (iOS 17), XCTest, XcodeGen, Node with headless Google Chrome for art.

---

## Ground rules for every task

- Branch `phase-2b`. Never push, merge or rebase. Commit at the end of each task with the message given, ending with these two lines:

```
Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01D2hRLBczL12cZMfq56vJcY
```

- Core tests: `cd Packages/MergevaleCore && swift test 2>&1 | tail -5` (expect `Executed N tests, with 0 failures`).
- App tests (after adding or renaming any file, run `xcodegen generate` first, or the new tests do not run):

```
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate -q && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=461422F8-FC96-45C1-B551-232ADC249BE9' -derivedDataPath /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/dd-2b test 2>&1 | grep -E "error:|Executed .* tests|TEST (SUCC|FAIL)" | tail -5
```

- Never install anything on the iPhone 17 simulator (UDID 60D753E3-1FFF-44B9-886C-5A5A48798B4B). It holds the owner's save.
- `Mergevale.xcodeproj` and `App/Info.plist` are generated. Never commit them, and never commit anything under `build/`.
- Docs and comments: plain words, no em or en dashes.
- Every commit leaves both test suites green. If a new enum case makes a `switch` elsewhere fail to compile, fix that `switch` in the same task (the task says where).
- Write the failing test first, run it and see it fail, then write the code.

## File map

Core (`Packages/MergevaleCore/Sources/MergevaleCore/`):

| File | Change |
| --- | --- |
| `Catalog.swift` | `ChainID.bakery`, its chain and the Flour sack |
| `Buildings.swift` | `BuildingOutput`; `BuildingKind.oven` and `.warehouse`; blueprint list, unlock goals, one per town, producer pieces |
| `Economy.swift` | board middle, basket size, Warehouse storage |
| `Board.swift` | `Basket`, `Occupant.basket` |
| `Earnings.swift` | settle by output; `amountWaiting` |
| `Shop.swift` (new) | shop pieces, price rule, `ShopLedger` |
| `GameState.swift` | version 3, `ownedBlueprints`, `shop`, milestones after reading, basket tap |
| `GameState+Town.swift` | storage capacity, oven placing, basket collecting, next part |
| `GameState+Milestones.swift` (new) | `MilestoneNews`, `reachMilestones()`, finished cottages |
| `GameState+Blueprints.swift` (new) | ownership, status, buying a blueprint |
| `GameState+Shop.swift` (new) | price today, buying a piece |

App (`App/`): `Model/GameModel.swift`, `Model/TownMode.swift`, `Model/ArtNames.swift`, `Model/StorageGroups.swift` (new), `Model/SceneKind.swift` (new), `Views/CellView.swift`, `Views/StorageRow.swift`, `Views/TownGridView.swift`, `Views/TownToolRow.swift`, `Views/ShopSheet.swift`, `Views/SceneBackground.swift`, `Views/ContentView.swift`, `Views/TownView.swift`.

Art: `Art/bakery.svg` (new), `Art/town.svg`, `tools/art/scene.mjs`, `tools/art/export.mjs`.

Tests: core `Packages/MergevaleCore/Tests/MergevaleCoreTests/` (new `BakeryTests.swift`, `ShopTests.swift`, `BlueprintTests.swift`; changes to `CatalogTests.swift`, `EarningsTests.swift`, `GameStateTownTests.swift`, `SaveUpgradeTests.swift`, `CodingTests.swift`); app `AppTests/` (`ArtNamesTests.swift`, `BundledArtTests.swift`, `GameModelTownTests.swift`, `GameModelNoticeTests.swift`, new `GameModelBakeryTests.swift`, `StorageGroupsTests.swift`).

Task order: art first (Group A), so that the art tests, which loop over every chain and building kind, pass the moment a new enum case appears in Group B or later.

---

## Group A: art

### Task A1: Bakery drawings

**Files:**
- Create: `Art/bakery.svg`
- Modify: `tools/art/export.mjs` (the `ART` list)

The drawings must match the existing Soft style. Read `Art/pieces.svg`, `Art/stone.svg` and `Art/roofing.svg` first: each file is one `<svg>` with a `<defs>` holding one `<symbol id="..." viewBox="0 0 64 64">` per drawing (generators and pieces in a 64 by 64 box) and the shared `#soft` filter lives in `pieces.svg`. Copy their conventions: flat fills in 2 or 3 tones per material, a darker tone for the shadow side, a light highlight, a soft ground shadow ellipse, the object filling about 80 percent of the box, centered, readable at 40 points. No outlines (the Soft style adds none). No text in drawings.

- [ ] **Step 1: Draw 8 symbols in `Art/bakery.svg`**, each `viewBox="0 0 64 64"`:
  - `wheat`: a small sheaf of 3 wheat stalks with golden ears, tied with a twine band.
  - `flour`: a small cloth flour bag, cream colored, top folded, a little flour dust at the base.
  - `dough`: a soft round ball of pale dough on a floured wooden board.
  - `loaf`: a golden brown bread loaf with 3 diagonal score marks.
  - `pastrytray`: a metal tray holding 3 pastries (a croissant, a round bun, a twist).
  - `oven`: the Bakery oven, the top tier piece: a brick dome oven on a stone base, a dark arched mouth with a warm orange glow inside, a short chimney. It must also read as a building when the town draws it on one 44 point tile.
  - `floursack`: the generator, bigger and bolder than the pieces like `toolshed` and `claypit`: a large burlap sack, open at the top with flour spilling, a wooden scoop leaning on it.
  - `breadbasket`: a woven wicker basket with a handle, holding 2 loaves and a bun.
- [ ] **Step 2: Add the export entries** in `tools/art/export.mjs`, after the Roofing entries and before `toolshed`:

```js
  ["wheat", "piece-bakery-1"], ["flour", "piece-bakery-2"], ["dough", "piece-bakery-3"],
  ["loaf", "piece-bakery-4"], ["pastrytray", "piece-bakery-5"], ["oven", "piece-bakery-6"],
```

and after `["claypit", "generator-roofing"],`:

```js
  ["floursack", "generator-bakery"], ["breadbasket", "basket-bread"],
```

- [ ] **Step 3: Export and keep the app icon untouched**

```
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && node tools/art/export.mjs && git checkout -- App/Resources/Assets.xcassets/AppIcon.appiconset
```

Expected: one line per picture, including `piece-bakery-1` to `piece-bakery-6`, `generator-bakery`, `basket-bread`, and no "Not drawn yet" line. The checkout keeps the icon byte-identical to the archived build (the export re-renders it every run).

- [ ] **Step 4: Look at them.** Build a contact sheet and view it with the Read tool:

```
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && A=App/Resources/Assets.xcassets/Art && mkdir -p build/art-check && printf '<html><body style="margin:0;background:#A9D47E;display:flex;flex-wrap:wrap;gap:12px;padding:12px">' > build/art-check/sheet.html && for n in piece-bakery-1 piece-bakery-2 piece-bakery-3 piece-bakery-4 piece-bakery-5 piece-bakery-6 generator-bakery basket-bread piece-lumber-2 generator-roofing; do printf '<div style="background:rgba(255,255,255,.75);border-radius:12px;padding:2px"><img src="file://%s/%s/%s.imageset/%s@3x.png" width="88"></div>' "$PWD" "$A" "$n" "$n" >> build/art-check/sheet.html; done && "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --headless=new --disable-gpu --hide-scrollbars --allow-file-access-from-files --user-data-dir=$PWD/build/art-check/prof --window-size=1100,260 --screenshot=$PWD/build/art-check/bakery.png file://$PWD/build/art-check/sheet.html >/dev/null 2>&1; echo done
```

Read `build/art-check/bakery.png`. Each piece must be recognisable at that size, in the same style as the Plank and Clay pit shown at the end. Redraw any that are not, and export again.

- [ ] **Step 5: Run the app tests** (they must still pass; nothing in Swift asks for the new pictures yet). Expected: `Executed 70 tests, with 0 failures`.
- [ ] **Step 6: Commit** `Art/bakery.svg`, `tools/art/export.mjs` and the new `App/Resources/Assets.xcassets/Art/*.imageset` folders. Message: `Art: Bakery pieces, Flour sack and bread basket`.

### Task A2: Warehouse drawing

**Files:**
- Modify: `Art/town.svg`, `tools/art/export.mjs`

The town draws a building picture as wide as its footprint, with the roof rising above it. The cottage is `viewBox="0 0 128 144"` for a 2 by 2 footprint (64 points per tile), and its foundation's front edge is at y 134. The Warehouse is 3 by 2 tiles, so its symbol is `viewBox="0 0 192 144"` with the foundation's front edge at y 134 too.

- [ ] **Step 1: Draw `<symbol id="warehouse" viewBox="0 0 192 144">`** in `Art/town.svg`, beside `cottage`, in the same style: a long timber storehouse built from the game's parts (timber plank walls like `timberwall`, a grey stone foundation band like `foundation`, a clay tile roof like `roof`), two big double barn doors in the middle, a small loft door above, a few crates by the doors. Front edge of the foundation at y 134; the roof may use the space above y 40.
- [ ] **Step 2: Export entry** after the cottage entry: `["warehouse", "building-warehouse", 192, 144],`
- [ ] **Step 3: Export** with the same command as A1 step 3 (including the icon checkout). Expected: a `building-warehouse` line.
- [ ] **Step 4: Look at it** next to the cottage: make a sheet like A1 step 4 with `building-cottage` at width 128 and `building-warehouse` at width 192 on a grass background, and Read it. It must read as the same town.
- [ ] **Step 5: Commit** `Art/town.svg`, `tools/art/export.mjs`, `App/Resources/Assets.xcassets/Art/building-warehouse.imageset`. Message: `Art: Warehouse`.

### Task A3: Quarry scene

**Files:**
- Modify: `tools/art/scene.mjs`, `tools/art/export.mjs`

`docs/design/quarry-preview.html` holds `quarrySVG(look)`, the inline SVG of the quarry scene for an iPhone screen (393 by 852 points), with look `"A"` (grey stone, the owner's pick) and `"B"`. `tools/art/scene.mjs` exports `sceneSVG(style)`, the lumberyard.

- [ ] **Step 1: Port look A** into `tools/art/scene.mjs` as `export function quarrySceneSVG(style)`, returning a full `<svg width="393" height="852" viewBox="0 0 393 852">` the same way `sceneSVG` does. Keep only look A (no clay band). Keep the green meadow floor colors from the preview (`#A9D47E` to `#86B95A`) so the board looks the same on both scenes. The `style` argument is accepted for symmetry with `sceneSVG`; if the preview draws nothing style dependent, ignore it.
- [ ] **Step 2: Export it** in `tools/art/export.mjs`: import `quarrySceneSVG` with `sceneSVG`, and after the lumberyard block render a second opaque scene the same way into `scene-quarry.imageset` (`scene-quarry@2x.png`, `scene-quarry@3x.png`), printing `scene-quarry`. Update the header comment: "The scenes (lumberyard and quarry) are one iPhone screen each".
- [ ] **Step 3: Export** with the A1 step 3 command. Expected: `scene-lumberyard` and `scene-quarry` lines.
- [ ] **Step 4: Compare** the new PNG with the preview: render `docs/design/quarry-preview.html` in headless Chrome at 1500 by 1260 (paths in it are relative to `docs/design`, so open the file in place with `--allow-file-access-from-files`) and Read both images. The quarry PNG must match look A.
- [ ] **Step 5: Commit** `tools/art/scene.mjs`, `tools/art/export.mjs`, `App/Resources/Assets.xcassets/Art/scene-quarry.imageset`. Message: `Art: quarry scene (look A)`.

---

## Group B: the Bakery chain and the Flour sack

### Task B1: Bakery chain and Flour sack in the catalog

**Files:**
- Modify: `Packages/MergevaleCore/Sources/MergevaleCore/Catalog.swift`
- Test: `Packages/MergevaleCore/Tests/MergevaleCoreTests/CatalogTests.swift`, `AppTests/ArtNamesTests.swift`

- [ ] **Step 1: Failing core test** (add to `CatalogTests`):

```swift
    func testBakeryChainMatchesTheSpec() {
        let bakery = Catalog.chain(.bakery)
        XCTAssertEqual(bakery.name, "Bakery")
        XCTAssertEqual(bakery.tierNames, ["Wheat", "Flour", "Dough", "Loaf", "Pastry tray", "Bakery oven"])
        XCTAssertEqual(bakery.townPieceKind, .producer)
        XCTAssertEqual(Catalog.generator(.bakery).name, "Flour sack")
        XCTAssertEqual(Catalog.generator(.bakery).dropWeights, [85, 15])
    }

    func testANewGameHasNoFlourSack() {
        let game = GameState.newGame()
        XCTAssertFalse(game.board.cells.contains(.generator(Generator(chain: .bakery))))
    }
```

- [ ] **Step 2: Run** core tests. Expected: compile error, `type 'ChainID' has no member 'bakery'`.
- [ ] **Step 3: Implement** in `Catalog.swift`: add `case bakery` to `ChainID` (after `roofing`), change its doc comment to "The merge chains in the game. Phase 2B ships four of the five in the spec (section 3).", and add the cases:

```swift
        case .bakery:
            return Chain(
                id: .bakery,
                name: "Bakery",
                tierNames: ["Wheat", "Flour", "Dough", "Loaf", "Pastry tray", "Bakery oven"],
                townPieceKind: .producer
            )
```

```swift
        case .bakery:
            return GeneratorSpec(chain: .bakery, name: "Flour sack", dropWeights: [85, 15])
```

- [ ] **Step 4: Run** core tests. Expected: all pass.
- [ ] **Step 5: App test** (add to `ArtNamesTests`):

```swift
    func testBakeryNames() {
        XCTAssertEqual(ArtNames.item(Item(chain: .bakery, tier: 1)), "piece-bakery-1")
        XCTAssertEqual(ArtNames.item(Item(chain: .bakery, tier: 6)), "piece-bakery-6")
        XCTAssertEqual(ArtNames.generator(Generator(chain: .bakery)), "generator-bakery")
    }
```

and in `BundledArtTests` add `func testBakeryPiecesAreBundled() { assertPieces(of: .bakery) }`. Run the app tests. Expected: all pass (the art exists from A1; `testGeneratorsAreBundled` now also checks `generator-bakery`).
- [ ] **Step 6: Commit.** Message: `Core: Bakery chain and Flour sack`.

### Task B2: The Flour sack arrives with the first cottage

**Files:**
- Create: `Packages/MergevaleCore/Sources/MergevaleCore/GameState+Milestones.swift`
- Create: `Packages/MergevaleCore/Tests/MergevaleCoreTests/BakeryTests.swift`
- Modify: `App/Model/GameModel.swift` (`putPart`)
- Test: `AppTests/GameModelNoticeTests.swift`

- [ ] **Step 1: Failing core tests** in a new `BakeryTests.swift`:

```swift
import Foundation
import XCTest
@testable import MergevaleCore

final class BakeryTests: XCTestCase {
    let wall = Item(chain: .lumber, tier: 6)
    let foundation = Item(chain: .stone, tier: 6)
    let roof = Item(chain: .roofing, tier: 6)
    let start = Date(timeIntervalSince1970: 2_000_000)
    let flourSack = Occupant.generator(Generator(chain: .bakery))

    func at(_ seconds: Double) -> Date { start.addingTimeInterval(seconds) }

    /// A new game with a finished cottage at (1,6), touching the starting road.
    func gameWithCottage() -> GameState {
        var g = GameState.newGame()
        g.storage = [wall, wall, foundation, roof]
        _ = g.placeBlueprint(.cottage, at: Coord(1, 6))
        for _ in 0..<4 { _ = g.addPart(fromStorage: 0, now: start) }
        return g
    }

    // MARK: Flour sack

    func testNoMilestoneBeforeTheFirstCottage() {
        var g = GameState.newGame()
        XCTAssertTrue(g.reachMilestones().isEmpty)
        XCTAssertFalse(g.hasGenerator(.bakery))
    }

    func testTheFirstCottageBringsTheFlourSackNearTheClayPitStart() {
        var g = gameWithCottage()
        let news = g.reachMilestones()
        XCTAssertEqual(news.landed.map(\.chain), [.bakery])
        let spot = news.landed[0].at
        XCTAssertEqual(g.board[spot], flourSack)
        XCTAssertEqual(spot, Coord(2, 7), "(3,8) holds the Clay pit; row 7 is nearest, smallest x first")
        XCTAssertTrue(g.hasGenerator(.bakery))
    }

    func testTheFlourSackComesOnlyOnce() {
        var g = gameWithCottage()
        g.reachMilestones()
        XCTAssertTrue(g.reachMilestones().isEmpty)
        XCTAssertEqual(g.board.cells.filter { $0 == flourSack }.count, 1)
    }

    func testOnAFullBoardTheFlourSackWaits() {
        var g = gameWithCottage()
        for c in Board.allCoords where g.board[c] == nil { g.board[c] = .item(Item(chain: .stone, tier: 1)) }
        let news = g.reachMilestones()
        XCTAssertEqual(news.landed, [])
        XCTAssertEqual(news.waiting, [.bakery])
        XCTAssertEqual(g.pendingGenerators, [.bakery])
        XCTAssertTrue(g.reachMilestones().isEmpty, "waiting counts as having it")
    }

    func testFinishedCottagesCountsOnlyFinishedOnes() {
        var g = gameWithCottage()
        XCTAssertEqual(g.finishedCottages, 1)
        _ = g.placeBlueprint(.cottage, at: Coord(4, 6))
        XCTAssertEqual(g.finishedCottages, 1)
    }
}
```

- [ ] **Step 2: Run** core tests. Expected: compile errors for `reachMilestones`, `hasGenerator`, `finishedCottages`.
- [ ] **Step 3: Implement** `GameState+Milestones.swift`:

```swift
/// What reaching a milestone just did (spec 2B sections 4.1 and 4.4), for the banner.
public struct MilestoneNews: Equatable, Sendable {
    /// Generators that arrived and found a cell, in landing order.
    public var landed: [GeneratorLanding] = []
    /// Generators that arrived but wait for a free cell.
    public var waiting: [ChainID] = []
    /// Blueprints that just became free to build.
    public var unlocked: [BuildingKind] = []

    public init() {}

    public var isEmpty: Bool { landed.isEmpty && waiting.isEmpty && unlocked.isEmpty }
}

extension GameState {
    /// Finished cottages in the town. Blueprints do not count.
    public var finishedCottages: Int {
        town.buildings.filter { $0.kind == .cottage && $0.isFinished }.count
    }

    /// True when the generator of `chain` is on the board or waiting for a cell. Generators never leave the board.
    public func hasGenerator(_ chain: ChainID) -> Bool {
        pendingGenerators.contains(chain) || board.cells.contains(.generator(Generator(chain: chain)))
    }

    /// Hands out what the town has earned so far: the Flour sack once a cottage is finished. Safe to call any time; a
    /// milestone already reached does nothing. Called after a building is finished and after a save is read.
    @discardableResult
    public mutating func reachMilestones() -> MilestoneNews {
        var news = MilestoneNews()
        if finishedCottages >= 1, !hasGenerator(.bakery) {
            pendingGenerators.append(.bakery)
            news.landed = landPendingGenerators()
            if !news.landed.contains(where: { $0.chain == .bakery }) {
                news.waiting.append(.bakery)
            }
        }
        return news
    }
}
```

- [ ] **Step 4: Run** core tests. Expected: all pass.
- [ ] **Step 5: Failing app test** in `GameModelNoticeTests` (read the file first and use its helpers for making a model with a fixed clock and a seeded state; the 2A tests there build a cottage the same way):

```swift
    func testTheFirstCottageBannerAlsoAnnouncesTheFlourSack() {
        // Make a model whose state has a cottage blueprint at (1,6) with 3 parts in and the 4th part (a Roof) in
        // storage, then put the Roof in.
        // ...build it with the file's existing helpers...
        XCTAssertEqual(model.notice?.text, "Cottage finished! The Flour sack has arrived.")
        XCTAssertTrue(model.state.hasGenerator(.bakery))
    }
```

Fill in the setup with the helpers the file already has; keep the two assertions exactly. Run the app tests. Expected: FAIL, the notice is "Cottage finished!".
- [ ] **Step 6: Implement** in `GameModel.putPart`, case `.finished(let id)`:

```swift
        case .finished(let id):
            let name = state.town.building(id: id)?.spec.name ?? "Building"
            show(.townNews, joined("\(name) finished!", milestoneText(state.reachMilestones())))
            save()
```

and add next to `landWaitingGenerators()`:

```swift
    /// What to tell the player about milestones just reached, nil when nothing happened. A generator that waits for a
    /// cell is announced when it lands.
    private func milestoneText(_ news: MilestoneNews) -> String? {
        let arrived = news.landed.map { "The \(Catalog.generator($0.chain).name) has arrived." }
        return arrived.isEmpty ? nil : arrived.joined(separator: " ")
    }
```

- [ ] **Step 7: Run** the app tests. Expected: all pass.
- [ ] **Step 8: Commit.** Message: `Core and app: the Flour sack arrives with the first cottage`.

---

## Group C: the oven and bread baskets

### Task C1: What a building makes (output), in place of the coin-only fields

**Files:**
- Modify: `Packages/MergevaleCore/Sources/MergevaleCore/Buildings.swift`, `Earnings.swift`, `GameState+Town.swift`
- Rename `coinsWaiting` to `amountWaiting` in: `Earnings.swift`, `GameState+Town.swift`, `App/Model/GameModel.swift`, `App/Views/TownGridView.swift`, `AppTests/GameModelTownTests.swift`, `Tests/.../GameStateTownTests.swift`, `Tests/.../EarningsTests.swift`
- Test: `CatalogTests.swift`

This is a refactor with no change in behavior for the cottage. The oven (C2) and the Warehouse (E1) need it.

- [ ] **Step 1: Change the cottage test** in `CatalogTests.testCottageSpec...` (the test ending with the four coin lines): replace

```swift
        XCTAssertEqual(cottage.coinsPerHour, 10)
        XCTAssertEqual(cottage.bubbleCap, 30)
        XCTAssertEqual(cottage.startingCoins, 20)
        XCTAssertEqual(cottage.secondsPerCoin, 360)
```

with

```swift
        XCTAssertEqual(cottage.output, .coins(perHour: 10, cap: 30, starting: 20))
        XCTAssertEqual(cottage.bubbleCap, 30)
        XCTAssertEqual(cottage.startingAmount, 20)
        XCTAssertEqual(cottage.secondsPerUnit, 360)
```

- [ ] **Step 2: Run** core tests. Expected: compile errors (`output`, `startingAmount`, `secondsPerUnit` unknown).
- [ ] **Step 3: Implement** in `Buildings.swift`. Add above `BuildingSpec`:

```swift
/// What a finished building makes over time into its bubble (spec 2B section 7).
public enum BuildingOutput: Hashable, Sendable {
    /// Coins: `perHour` while it touches a road, up to `cap`, with `starting` in the bubble when it is finished.
    case coins(perHour: Int, cap: Int, starting: Int)
    /// Bread baskets: one every `secondsEach` while it touches a road, up to `cap`, with `starting` ready when placed.
    case breadBaskets(secondsEach: Double, cap: Int, starting: Int)
    /// Nothing over time (the Warehouse gives storage instead).
    case nothing
}
```

In `BuildingSpec`, replace the stored `coinsPerHour`, `bubbleCap` and `startingCoins` with `public let output: BuildingOutput` and these computed properties, and remove `secondsPerCoin`:

```swift
    /// The most the bubble holds (coins or baskets), 0 for a building that makes nothing.
    public var bubbleCap: Int {
        switch output {
        case .coins(_, let cap, _), .breadBaskets(_, let cap, _): return cap
        case .nothing: return 0
        }
    }

    /// What is already in the bubble the moment the building is finished.
    public var startingAmount: Int {
        switch output {
        case .coins(_, _, let starting), .breadBaskets(_, _, let starting): return starting
        case .nothing: return 0
        }
    }

    /// Seconds of earning for one coin or one basket. Nil for a building that makes nothing.
    public var secondsPerUnit: Double? {
        switch output {
        case .coins(let perHour, _, _): return 3600 / Double(perHour)
        case .breadBaskets(let seconds, _, _): return seconds
        case .nothing: return nil
        }
    }

    /// True when the building makes coins or baskets, so it needs a road to work.
    public var makesSomething: Bool { output != .nothing }
```

The cottage becomes `output: .coins(perHour: 10, cap: 30, starting: 20)` in place of the three coin arguments. Update the `BuildingSpec` doc comment to "(spec 2A sections 3 and 4.5, 2B section 7)".

In `Earnings.swift`, `settle` reads the unit time from the spec and does nothing for a building that makes nothing; the rest is unchanged, with "coin" read as "coin or basket":

```swift
    /// Adds what the building made from `earningSince` up to `now` to the bubble: coins for a cottage, baskets for an
    /// oven (spec 2A section 4.7, 2B section 4.2).
    ///
    /// - Amounts are whole. Time already spent toward the next one is kept.
    /// - Time at the cap makes nothing: a full bubble restarts the earning time at `now`.
    /// - Off the road it makes nothing, and that time is never paid later.
    /// - A `now` before `earningSince` (the phone clock was set back) changes nothing, so nothing is paid twice.
    /// - A building that makes nothing (the Warehouse) never changes.
    public mutating func settle(now: Date, onRoad: Bool) {
        guard isFinished, let since = earningSince, now >= since, let perUnit = spec.secondsPerUnit else { return }
        guard onRoad, bubble < spec.bubbleCap else {
            earningSince = now
            return
        }
        let earned = Int((now.timeIntervalSince(since) / perUnit).rounded(.down))
        let room = spec.bubbleCap - bubble
        if earned >= room {
            bubble = spec.bubbleCap
            earningSince = now
        } else {
            bubble += earned
            earningSince = since.addingTimeInterval(Double(earned) * perUnit)
        }
    }
```

Rename `coinsWaiting(at:onRoad:)` to `amountWaiting(at:onRoad:)` ("What the bubble would hold at `now` (coins or baskets), without changing anything."). In `GameState+Town.swift` rename `coinsWaiting(in:now:)` to `amountWaiting(in:now:)` ("The coins or baskets building `id` would hand over at `now` ...") and change `addPart`'s `blueprint.spec.startingCoins` to `blueprint.spec.startingAmount`.

Then rename every other use (the files listed above): `GameModel.coinsWaiting(in:)` becomes `amountWaiting(in:)` and calls `state.amountWaiting`; the two `TownGridView` call sites and the tests follow. A plain search and replace of `coinsWaiting` with `amountWaiting` across those files does it.

- [ ] **Step 4: Run** core tests, then app tests. Expected: all pass, the same counts as before this task (core 86 after Group B, app 72; trust the run, not these numbers).
- [ ] **Step 5: Commit.** Message: `Core: buildings make coins, baskets or nothing (output)`.

### Task C2: The Bakery oven as a 1 by 1 building

**Files:**
- Modify: `Buildings.swift`, `App/Views/TownToolRow.swift`, `App/Model/ArtNames.swift`
- Test: `BakeryTests.swift`, `AppTests/ArtNamesTests.swift`

- [ ] **Step 1: Failing core tests** (add to `BakeryTests`):

```swift
    // MARK: The oven

    func testOvenSpecMatchesTheSpec() {
        let oven = Catalog.building(.oven)
        XCTAssertEqual(oven.name, "Bakery oven")
        XCTAssertEqual(oven.width, 1)
        XCTAssertEqual(oven.height, 1)
        XCTAssertEqual(oven.parts, [PartNeed(item: Item(chain: .bakery, tier: 6), count: 1)])
        XCTAssertEqual(oven.output, .breadBaskets(secondsEach: 4 * 3600, cap: 2, starting: 1))
    }

    func testOnlyTheBakeryOvenPieceBecomesABuildingByItself() {
        XCTAssertEqual(Catalog.producerBuilding(for: Item(chain: .bakery, tier: 6)), .oven)
        XCTAssertNil(Catalog.producerBuilding(for: wall))
        XCTAssertNil(Catalog.producerBuilding(for: Item(chain: .bakery, tier: 5)))
    }

    func testTheOvenIsNotABlueprint() {
        XCTAssertEqual(Catalog.blueprintKinds, [.cottage])
    }
```

- [ ] **Step 2: Run.** Expected: compile errors.
- [ ] **Step 3: Implement** in `Buildings.swift`: `case oven` in `BuildingKind` (doc comment: "A building the town can hold. Phase 2B adds the oven and, later in 2B, the Warehouse."), and:

```swift
        case .oven:
            return BuildingSpec(
                kind: .oven,
                name: "Bakery oven",
                width: 1,
                height: 1,
                parts: [PartNeed(item: Item(chain: .bakery, tier: 6), count: 1)],
                output: .breadBaskets(secondsEach: 4 * 3600, cap: 2, starting: 1)
            )
```

and in the same `extension Catalog`:

```swift
    /// The blueprints the Build menu can offer, in menu order. The oven is never a blueprint: its piece goes straight
    /// onto the town.
    public static let blueprintKinds: [BuildingKind] = [.cottage]

    /// The building a producer piece becomes when it is put on the town, nil for a building part.
    public static func producerBuilding(for item: Item) -> BuildingKind? {
        item == Item(chain: .bakery, tier: 6) ? .oven : nil
    }
```

- [ ] **Step 4: App changes in the same task** (adding the case would otherwise put the oven in the Build menu and fail the bundled art test):
  - `TownToolRow`: both `BuildingKind.allCases` become `Catalog.blueprintKinds`.
  - `ArtNames.building(_:)`: the oven uses the Bakery oven piece's picture:

```swift
    /// A building's picture. The oven on the town is the same drawing as the Bakery oven piece.
    static func building(_ kind: BuildingKind) -> String {
        switch kind {
        case .oven: return item(Item(chain: .bakery, tier: 6))
        default: return "building-\(kind.rawValue)"
        }
    }
```

  - `ArtNamesTests`: add `XCTAssertEqual(ArtNames.building(.oven), "piece-bakery-6")` to `testBakeryNames`.
- [ ] **Step 5: Run** core and app tests. Expected: all pass.
- [ ] **Step 6: Commit.** Message: `Core: the Bakery oven building`.

### Task C3: Placing an oven from storage

**Files:**
- Modify: `GameState+Town.swift`
- Test: `BakeryTests.swift`

- [ ] **Step 1: Failing tests** (add to `BakeryTests`):

```swift
    let ovenPiece = Item(chain: .bakery, tier: 6)

    func testPlacingAnOvenTakesItFromStorageFinishedWithOneBasket() {
        var g = GameState.newGame()
        g.storage = [wall, ovenPiece]
        guard case .placed(let id) = g.placeProducer(fromStorage: 1, at: Coord(2, 7), now: start) else {
            return XCTFail("not placed")
        }
        XCTAssertEqual(g.storage, [wall])
        let oven = g.town.building(id: id)!
        XCTAssertEqual(oven.kind, .oven)
        XCTAssertEqual(oven.origin, Coord(2, 7))
        XCTAssertTrue(oven.isFinished)
        XCTAssertEqual(oven.parts, [ovenPiece])
        XCTAssertEqual(oven.bubble, 1)
        XCTAssertEqual(oven.earningSince, start)
        XCTAssertNil(g.town.blueprint, "an oven is never the blueprint")
    }

    func testAnOvenCanBePlacedWhileABlueprintWaits() {
        var g = GameState.newGame()
        g.storage = [ovenPiece]
        _ = g.placeBlueprint(.cottage, at: Coord(1, 6))
        guard case .placed = g.placeProducer(fromStorage: 0, at: Coord(4, 7), now: start) else { return XCTFail() }
        XCTAssertEqual(g.town.blueprint?.kind, .cottage)
    }

    func testAnOvenIsRefusedOnRoadOnABuildingOrOffTheGrid() {
        var g = GameState.newGame()
        g.storage = [ovenPiece]
        _ = g.placeBlueprint(.cottage, at: Coord(1, 6))
        let before = g
        XCTAssertEqual(g.placeProducer(fromStorage: 0, at: Coord(3, 8), now: start), .doesNotFit, "road")
        XCTAssertEqual(g.placeProducer(fromStorage: 0, at: Coord(2, 7), now: start), .doesNotFit, "under the blueprint")
        XCTAssertEqual(g.placeProducer(fromStorage: 0, at: Coord(8, 0), now: start), .doesNotFit, "off the grid")
        XCTAssertEqual(g, before)
    }

    func testABuildingPartIsNotPlacedByItself() {
        var g = GameState.newGame()
        g.storage = [wall]
        XCTAssertEqual(g.placeProducer(fromStorage: 0, at: Coord(0, 0), now: start), .notAProducer)
        XCTAssertEqual(g.placeProducer(fromStorage: 3, at: Coord(0, 0), now: start), .noSuchPiece)
        XCTAssertEqual(g.storage, [wall])
    }

    func testABlueprintDoesNotTakeAnOven() {
        var g = GameState.newGame()
        g.storage = [ovenPiece]
        _ = g.placeBlueprint(.cottage, at: Coord(1, 6))
        XCTAssertEqual(g.addPart(fromStorage: 0, now: start), .notNeeded(ovenPiece))
    }
```

- [ ] **Step 2: Run.** Expected: compile error, no `placeProducer`.
- [ ] **Step 3: Implement** in `GameState+Town.swift`, a result enum next to `PlaceResult`:

```swift
/// What putting a producer piece (the Bakery oven) on the town did (spec 2B section 4.2).
public enum PlaceProducerResult: Equatable, Sendable {
    case placed(id: Int)
    case noSuchPiece
    /// The stored piece is a building part, which goes into a blueprint instead. Nothing changed.
    case notAProducer
    /// Off the grid, on a road or over a building. Nothing changed.
    case doesNotFit
}
```

and the action next to `placeBlueprint`:

```swift
    /// Puts the producer piece at storage `index` on the town with its top left corner on `origin`. It is finished at
    /// once and starts making at `now`, with its starting amount already waiting.
    public mutating func placeProducer(fromStorage index: Int, at origin: Coord, now: Date) -> PlaceProducerResult {
        guard storage.indices.contains(index) else { return .noSuchPiece }
        guard let kind = Catalog.producerBuilding(for: storage[index]) else { return .notAProducer }
        guard town.fits(kind, at: origin) else { return .doesNotFit }
        let piece = storage.remove(at: index)
        let id = town.nextBuildingID
        town.nextBuildingID += 1
        var building = Building(id: id, kind: kind, origin: origin)
        building.parts = [piece]
        building.isFinished = true
        building.bubble = building.spec.startingAmount
        building.earningSince = now
        town.buildings.append(building)
        return .placed(id: id)
    }
```

- [ ] **Step 4: Run.** Expected: all pass.
- [ ] **Step 5: Baking tests** (add to `BakeryTests`; they pass at once because C1 made `settle` read the output, so check they do and that each would fail if the oven used coin numbers):

```swift
    /// An oven at (2,7), touching the starting road at (3,7), placed at `start` with 1 basket.
    func gameWithOven() -> (GameState, Int) {
        var g = GameState.newGame()
        g.storage = [ovenPiece]
        guard case .placed(let id) = g.placeProducer(fromStorage: 0, at: Coord(2, 7), now: start) else { fatalError() }
        return (g, id)
    }

    func testAnOvenBakesOneBasketEveryFourHoursUpToTwo() {
        let (g, id) = gameWithOven()
        XCTAssertEqual(g.amountWaiting(in: id, now: at(4 * 3600 - 1)), 1)
        XCTAssertEqual(g.amountWaiting(in: id, now: at(4 * 3600)), 2)
        XCTAssertEqual(g.amountWaiting(in: id, now: at(40 * 3600)), 2, "it stops at 2")
    }

    func testAnOvenOffTheRoadBakesNothing() {
        var g = GameState.newGame()
        g.storage = [ovenPiece]
        guard case .placed(let id) = g.placeProducer(fromStorage: 0, at: Coord(0, 0), now: start) else { return XCTFail() }
        XCTAssertEqual(g.amountWaiting(in: id, now: at(9 * 3600)), 1, "only its starting basket")
    }
```

Run. Expected: pass.
- [ ] **Step 6: Commit.** Message: `Core: placing the Bakery oven from storage`.

### Task C4: The next part a blueprint needs

**Files:**
- Modify: `Town.swift`, `GameState+Town.swift`
- Test: `BakeryTests.swift`

- [ ] **Step 1: Failing tests:**

```swift
    // MARK: Next part

    func testTheNextPartFollowsWallsThenFoundationThenRoof() {
        var g = GameState.newGame()
        XCTAssertNil(g.nextNeededPart, "no blueprint")
        g.storage = [wall, roof, wall, foundation]
        _ = g.placeBlueprint(.cottage, at: Coord(1, 6))
        XCTAssertEqual(g.nextNeededPart, wall, "storage is not counted")
        _ = g.addPart(fromStorage: 0, now: start)          // wall
        XCTAssertEqual(g.nextNeededPart, wall)
        _ = g.addPart(fromStorage: 0, now: start)          // roof
        XCTAssertEqual(g.nextNeededPart, wall, "the roof is in, but a wall is still missing")
        _ = g.addPart(fromStorage: 0, now: start)          // wall
        XCTAssertEqual(g.nextNeededPart, foundation)
        _ = g.addPart(fromStorage: 0, now: start)          // foundation: finished
        XCTAssertNil(g.nextNeededPart)
    }
```

- [ ] **Step 2: Run.** Expected: compile error.
- [ ] **Step 3: Implement.** In `Town.swift`, on `Building`:

```swift
    /// The first part, in the blueprint's own order (walls, foundation, roof), that it is still missing. Nil once it
    /// is finished.
    public var nextMissingPart: Item? {
        guard !isFinished else { return nil }
        return spec.parts.first { stillNeeds($0.item) > 0 }?.item
    }
```

In `GameState+Town.swift`:

```swift
    /// The part the open blueprint needs next (spec 2B section 4.6). Nil with no blueprint. Storage is not counted.
    public var nextNeededPart: Item? {
        town.blueprint?.nextMissingPart
    }
```

- [ ] **Step 4: Run.** Expected: pass.
- [ ] **Step 5: Commit.** Message: `Core: the next part a blueprint needs`.

### Task C5: Bread baskets on the board

**Files:**
- Modify: `Board.swift`, `Economy.swift`, `GameState.swift` (`tap`), `App/Model/GameModel.swift` (`tapCell`), `App/Views/CellView.swift`, `App/Model/ArtNames.swift`
- Test: `BakeryTests.swift`, `CodingTests.swift`, `AppTests/ArtNamesTests.swift`, `AppTests/BundledArtTests.swift`, new `AppTests/GameModelBakeryTests.swift`

- [ ] **Step 1: Failing core tests** (add to `BakeryTests`):

```swift
    // MARK: Bread basket

    func testABasketTapDropsATier2PieceOfTheNextPartNearby() {
        var g = GameState.newGame()
        g.storage = [wall, wall]
        _ = g.placeBlueprint(.cottage, at: Coord(1, 6))
        g.board[Coord(0, 0)] = .basket(Basket())
        var rng = SeededRNG(seed: 1)
        XCTAssertEqual(g.tap(Coord(0, 0), rng: &rng), .spawned(at: Coord(1, 0), item: Item(chain: .lumber, tier: 2)))
        XCTAssertEqual(g.board[Coord(0, 0)], .basket(Basket(pieces: 3)))
        _ = g.addPart(fromStorage: 0, now: start)
        _ = g.addPart(fromStorage: 0, now: start)
        guard case .spawned(_, let next) = g.tap(Coord(0, 0), rng: &rng) else { return XCTFail() }
        XCTAssertEqual(next, Item(chain: .stone, tier: 2), "both walls are in, so the foundation is next")
    }

    func testTheLastBasketPieceLandsInTheBasketsOwnCell() {
        var g = GameState(board: Board())
        for c in Board.allCoords { g.board[c] = .item(Item(chain: .stone, tier: 1)) }
        g.board[Coord(3, 3)] = .basket(Basket(pieces: 1))
        var rng = SeededRNG(seed: 1)
        guard case .spawned(let at, let item) = g.tap(Coord(3, 3), rng: &rng) else { return XCTFail() }
        XCTAssertEqual(at, Coord(3, 3))
        XCTAssertEqual(g.board[Coord(3, 3)], .item(item))
        XCTAssertEqual(item.tier, 2)
    }

    func testABasketOnAFullBoardChangesNothingBeforeItsLastPiece() {
        var g = GameState(board: Board())
        for c in Board.allCoords { g.board[c] = .item(Item(chain: .stone, tier: 1)) }
        g.board[Coord(3, 3)] = .basket(Basket(pieces: 2))
        let before = g
        var rng = SeededRNG(seed: 1)
        XCTAssertEqual(g.tap(Coord(3, 3), rng: &rng), .boardFull)
        XCTAssertEqual(g, before)
    }

    func testWithNoBlueprintABasketPicksAmongTheBuildingChains() {
        var seen: Set<ChainID> = []
        for seed in 1...40 {
            var g = GameState(board: Board())
            g.board[Coord(0, 0)] = .basket(Basket())
            var rng = SeededRNG(seed: UInt64(seed))
            guard case .spawned(_, let item) = g.tap(Coord(0, 0), rng: &rng) else { return XCTFail() }
            XCTAssertEqual(item.tier, 2)
            seen.insert(item.chain)
        }
        XCTAssertEqual(seen, [.lumber, .stone, .roofing])
    }

    func testTwoBasketsDoNotMerge() {
        var g = GameState(board: Board())
        g.board[Coord(0, 0)] = .basket(Basket())
        g.board[Coord(1, 0)] = .basket(Basket(pieces: 2))
        XCTAssertEqual(g.move(from: Coord(0, 0), to: Coord(1, 0)), .swapped(Coord(0, 0), Coord(1, 0)))
    }

    func testABasketTapCountsThePieceAsDiscovered() {
        var g = GameState(board: Board())
        g.board[Coord(0, 0)] = .basket(Basket())
        var rng = SeededRNG(seed: 3)
        guard case .spawned(_, let item) = g.tap(Coord(0, 0), rng: &rng) else { return XCTFail() }
        XCTAssertTrue(g.discovered.contains(item))
    }
```

and in `CodingTests` (read it for its style):

```swift
    func testABasketRoundTripsAndABadCountIsRefused() throws {
        var board = Board()
        board[Coord(1, 1)] = .basket(Basket(pieces: 3))
        let data = try JSONEncoder().encode(board)
        XCTAssertEqual(try JSONDecoder().decode(Board.self, from: data), board)
        let bad = Data(#"{"pieces":9}"#.utf8)
        XCTAssertThrowsError(try JSONDecoder().decode(Basket.self, from: bad))
    }
```

- [ ] **Step 2: Run.** Expected: compile errors (`Basket`, `.basket`).
- [ ] **Step 3: Implement.** `Economy.swift`:

```swift
    /// Where shop pieces and bread baskets land: the empty cell nearest the middle of the board.
    public static let boardMiddle = Coord(3, 4)
    /// Pieces in a new bread basket.
    public static let basketPieces = 4
```

`Board.swift`, after `Generator`:

```swift
/// A bread basket from the Bakery oven (spec 2B section 4.3). Each tap drops one tier 2 piece; it is gone after the
/// last.
public struct Basket: Hashable, Codable, Sendable {
    /// Pieces still in it, from 1 to `Economy.basketPieces`.
    public let pieces: Int

    public init(pieces: Int = Economy.basketPieces) {
        precondition((1...Economy.basketPieces).contains(pieces), "basket count out of range")
        self.pieces = pieces
    }

    private enum CodingKeys: String, CodingKey {
        case pieces
    }

    /// Refuses a saved count outside the range instead of crashing later.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let pieces = try container.decode(Int.self, forKey: .pieces)
        guard (1...Economy.basketPieces).contains(pieces) else {
            throw DecodingError.dataCorruptedError(forKey: .pieces, in: container, debugDescription: "basket count out of range")
        }
        self.pieces = pieces
    }
}
```

and `case basket(Basket)` in `Occupant`.

`GameState.swift`: `tap` handles both generators and baskets:

```swift
    /// The chains a bread basket picks from when no blueprint is waiting.
    public static let basketChains: [ChainID] = [.lumber, .stone, .roofing]

    /// Taps the cell `c`. A generator drops one item into the nearest empty cell. A bread basket drops one tier 2
    /// piece of the next part's chain (random among the building chains with no blueprint); its last piece lands in
    /// its own cell.
    @discardableResult
    public mutating func tap(_ c: Coord, rng: inout SeededRNG) -> TapResult {
        guard Board.contains(c) else { return .notAGenerator }
        switch board[c] {
        case .generator(let generator)?:
            guard let spot = board.nearestEmpty(to: c) else { return .boardFull }
            let weights = Catalog.generator(generator.chain).dropWeights
            let item = Item(chain: generator.chain, tier: rng.pickWeighted(weights) + 1)
            board[spot] = .item(item)
            discovered.insert(item)
            return .spawned(at: spot, item: item)
        case .basket(let basket)?:
            let spot: Coord
            if basket.pieces == 1 {
                spot = c
            } else {
                guard let empty = board.nearestEmpty(to: c) else { return .boardFull }
                spot = empty
                board[c] = .basket(Basket(pieces: basket.pieces - 1))
            }
            let chain = nextNeededPart?.chain ?? (rng.pick(GameState.basketChains) ?? .lumber)
            let item = Item(chain: chain, tier: 2)
            board[spot] = .item(item)
            discovered.insert(item)
            return .spawned(at: spot, item: item)
        default:
            return .notAGenerator
        }
    }
```

Check `SeededRNG.pick` (line 56 of `SeededRNG.swift`) returns an optional element; the `?? .lumber` never happens for a non-empty list. If the seeds 1 to 40 in the test do not reach all three chains, raise the loop to 1...200 rather than changing the code.

- [ ] **Step 4: Run** core tests. Expected: all pass. The app no longer compiles (`switch` over `Occupant` in `GameModel.tapCell` and `CellView`); fix it in the next step before committing.
- [ ] **Step 5: App, same task.**
  - `ArtNames`: `static let basket = "basket-bread"`. `ArtNamesTests`: assert it. `BundledArtTests.testBuildingsAndCoinAreBundled`: also assert `UIImage(named: ArtNames.basket)` is not nil.
  - `GameModel.tapCell`: `case .some(.generator), .some(.basket):` takes the generator path (tap, board full banner, save).
  - `CellView`: draw `.basket` with `picture(ArtNames.basket, side:)` and the number badge showing `basket.pieces` (reuse `badge(tier:side:)`, renamed `badge(number:side:)`); the fill is the generator fill. The VoiceOver label: `"Bread basket, \(pieces) pieces left. Double tap for a \(name)."` where `name` is the tier 2 name of the next part's chain, or `"building piece"` with no next part; `pieces == 1` reads `"1 piece left"`. `CellView` gets the next part from its caller: add `let basketGives: Item?` to `CellView` (nil for every other occupant) and pass `model.state.nextNeededPart.map { Item(chain: $0.chain, tier: 2) }` from `BoardView`.
  - New `AppTests/GameModelBakeryTests.swift` (read `GameModelTownTests` for how a model is made with a fixed clock and a temporary save URL, and copy that helper):

```swift
    func testTappingABasketDropsAPieceAndSaves() {
        // model with an empty board except a basket at (0,0)
        model.tapCell(Coord(0, 0))
        XCTAssertEqual(model.state.board[Coord(0, 0)], .basket(Basket(pieces: 3)))
        XCTAssertEqual(model.state.board[Coord(1, 0)].map { if case .item(let i) = $0 { return i.tier } else { return 0 } }, 2)
        XCTAssertNil(model.selected, "a basket is tapped, not picked")
        // reload from the save URL and check the basket count survived
    }
```

  Fill in the setup and the reload with the helpers; keep the assertions.
- [ ] **Step 6: Run** core and app tests (run `xcodegen generate` first for the new test file). Expected: all pass.
- [ ] **Step 7: Commit.** Message: `Core and app: bread baskets on the board`.

### Task C6: Collecting an oven sends baskets to the board

**Files:**
- Modify: `GameState+Town.swift` (`CollectResult`, `collect`), `App/Model/GameModel.swift` (`collect`)
- Test: `BakeryTests.swift`, `AppTests/GameModelBakeryTests.swift`

- [ ] **Step 1: Failing core tests:**

```swift
    // MARK: Collecting baskets

    func testCollectingAnOvenPutsItsBasketsNearTheMiddle() {
        var (g, id) = gameWithOven()
        let result = g.collect(from: id, now: at(4 * 3600))
        XCTAssertEqual(result, .baskets(placed: [Coord(3, 4), Coord(2, 3)], left: 0))
        XCTAssertEqual(g.board[Coord(3, 4)], .basket(Basket()))
        XCTAssertEqual(g.town.building(id: id)?.bubble, 0)
        XCTAssertEqual(g.coins, 0, "baskets are not coins")
        XCTAssertEqual(g.amountWaiting(in: id, now: at(8 * 3600)), 1, "it was full, so baking restarted at the collect")
    }

    func testBasketsThatFindNoCellStayInTheOven() {
        var (g, id) = gameWithOven()
        for c in Board.allCoords where g.board[c] == nil { g.board[c] = .item(Item(chain: .stone, tier: 1)) }
        g.board[Coord(0, 0)] = nil
        XCTAssertEqual(g.collect(from: id, now: at(4 * 3600)), .baskets(placed: [Coord(0, 0)], left: 1))
        XCTAssertEqual(g.town.building(id: id)?.bubble, 1)
    }

    func testAFullBoardTakesNoBaskets() {
        var (g, id) = gameWithOven()
        for c in Board.allCoords where g.board[c] == nil { g.board[c] = .item(Item(chain: .stone, tier: 1)) }
        let before = g
        XCTAssertEqual(g.collect(from: id, now: start), .boardFull)
        XCTAssertEqual(g.board, before.board)
        XCTAssertEqual(g.town.building(id: id)?.bubble, 1)
    }
```

(The middle (3,4) is empty in a new game; the next nearest empty cell by the tie rule is (2,3). If the run shows a different second cell, check it against `Board.nearestEmpty`'s rule: nearest by king moves, then smallest row, then smallest column; (2,4) and (4,4) hold the starting Twigs.)

- [ ] **Step 2: Run.** Expected: compile error (`.baskets`, `.boardFull` unknown).
- [ ] **Step 3: Implement.** Add to `CollectResult`:

```swift
    /// Bread baskets went to the board, into `placed`; `left` stayed in the oven because the board filled up.
    case baskets(placed: [Coord], left: Int)
    /// Baskets are waiting but the board has no empty cell. Nothing moved.
    case boardFull
```

and make `collect` follow the output:

```swift
    /// Hands over what finished building `id` holds: coins go to the total; bread baskets go to the board, one per
    /// empty cell nearest the middle, and any that find no cell stay in the oven.
    public mutating func collect(from id: Int, now: Date) -> CollectResult {
        guard let i = town.index(of: id), town.buildings[i].isFinished else { return .noSuchBuilding }
        settleTown(now: now)
        let amount = town.buildings[i].bubble
        guard amount > 0 else { return .nothingToCollect }
        switch town.buildings[i].spec.output {
        case .coins:
            coins += amount
            town.buildings[i].bubble = 0
            return .collected(amount)
        case .breadBaskets:
            var placed: [Coord] = []
            while placed.count < amount, let spot = board.nearestEmpty(to: Economy.boardMiddle) {
                board[spot] = .basket(Basket())
                placed.append(spot)
            }
            guard !placed.isEmpty else { return .boardFull }
            town.buildings[i].bubble = amount - placed.count
            return .baskets(placed: placed, left: amount - placed.count)
        case .nothing:
            return .nothingToCollect
        }
    }
```

- [ ] **Step 4: Run** core tests. Expected: pass.
- [ ] **Step 5: App, same task.** `GameModel.collect(_:)` handles the new results (it must keep returning true when the tap was used, so `tapTownTile` does not pick the oven for moving):

```swift
    /// Collects building `id`. False when nothing was waiting.
    @discardableResult
    func collect(_ id: Int) -> Bool {
        switch state.collect(from: id, now: clock()) {
        case .collected(let amount):
            flashCount += 1
            collectFlash = CollectFlash(id: flashCount, buildingID: id, amount: amount)
            save()
            return true
        case .baskets(let placed, let left):
            let sent = placed.count == 1 ? "Bread basket went to the board." : "\(placed.count) bread baskets went to the board."
            show(.townNews, left > 0 ? "\(sent) The board is full." : sent)
            save()
            return true
        case .boardFull:
            show(.boardFull, "The board is full. Make room for the bread basket.")
            return true
        case .nothingToCollect, .noSuchBuilding:
            return false
        }
    }
```

App tests in `GameModelBakeryTests`: collecting an oven with 2 waiting shows "2 bread baskets went to the board." and puts 2 baskets on the board; with 1 waiting, "Bread basket went to the board."; with a full board, the board full banner and nothing moves; tapping the oven tile in idle mode with baskets waiting collects instead of picking it (`model.townMode == .idle` after).
- [ ] **Step 6: Run** core and app tests. Expected: all pass.
- [ ] **Step 7: Commit.** Message: `Core and app: collecting an oven sends its baskets to the board`.
