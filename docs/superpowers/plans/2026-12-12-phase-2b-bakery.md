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

---

## Group D: shop pieces with rising prices (core)

### Task D1: Prices and the day ledger

**Files:**
- Create: `Packages/MergevaleCore/Sources/MergevaleCore/Shop.swift`
- Create: `Packages/MergevaleCore/Tests/MergevaleCoreTests/ShopTests.swift`

- [ ] **Step 1: Failing tests** in `ShopTests.swift`:

```swift
import Foundation
import XCTest
@testable import MergevaleCore

final class ShopTests: XCTestCase {
    let brick = Item(chain: .stone, tier: 3)
    let gutter = Item(chain: .roofing, tier: 4)
    /// A fixed calendar, so the tests agree on Linux CI and on any Mac. Midnight is at multiples of 86400 seconds.
    var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(secondsFromGMT: 0)!
        return c
    }
    /// Noon on some day.
    let noon = Date(timeIntervalSince1970: 20_000 * 86_400 + 43_200)

    func testTheShopSellsTier3And4OfTheBuildingChains() {
        XCTAssertEqual(Shop.pieces, [
            Item(chain: .lumber, tier: 3), Item(chain: .lumber, tier: 4),
            Item(chain: .stone, tier: 3), Item(chain: .stone, tier: 4),
            Item(chain: .roofing, tier: 3), Item(chain: .roofing, tier: 4),
        ])
    }

    func testPricesRiseByHalfRoundedUpToFive() {
        XCTAssertEqual((0...4).map { Shop.price(of: brick, afterBuys: $0) }, [15, 25, 40, 60, 90])
        XCTAssertEqual((0...3).map { Shop.price(of: gutter, afterBuys: $0) }, [30, 45, 70, 105])
        XCTAssertNil(Shop.price(of: Item(chain: .stone, tier: 5), afterBuys: 0))
        XCTAssertNil(Shop.price(of: Item(chain: .bakery, tier: 3), afterBuys: 0))
    }

    func testEachPieceCountsItsOwnBuys() {
        var ledger = ShopLedger()
        ledger.record(brick, now: noon, calendar: calendar)
        ledger.record(brick, now: noon, calendar: calendar)
        XCTAssertEqual(ledger.buys(of: brick, now: noon, calendar: calendar), 2)
        XCTAssertEqual(ledger.buys(of: gutter, now: noon, calendar: calendar), 0)
    }

    func testCountsGoBackToZeroOnALaterDay() {
        var ledger = ShopLedger()
        ledger.record(brick, now: noon, calendar: calendar)
        let justBeforeMidnight = noon.addingTimeInterval(43_199)
        let justAfterMidnight = noon.addingTimeInterval(43_200)
        XCTAssertEqual(ledger.buys(of: brick, now: justBeforeMidnight, calendar: calendar), 1)
        XCTAssertEqual(ledger.buys(of: brick, now: justAfterMidnight, calendar: calendar), 0)
        ledger.record(brick, now: justAfterMidnight, calendar: calendar)
        XCTAssertEqual(ledger.buys(of: brick, now: justAfterMidnight, calendar: calendar), 1, "a new day starts from 0")
    }

    func testSettingTheClockBackKeepsTheCounts() {
        var ledger = ShopLedger()
        ledger.record(brick, now: noon, calendar: calendar)
        let yesterday = noon.addingTimeInterval(-86_400)
        XCTAssertEqual(ledger.buys(of: brick, now: yesterday, calendar: calendar), 1, "never cheaper by going back")
        ledger.record(brick, now: yesterday, calendar: calendar)
        XCTAssertEqual(ledger.buys(of: brick, now: noon, calendar: calendar), 2)
    }

    func testTheLedgerRoundTrips() throws {
        var ledger = ShopLedger()
        ledger.record(brick, now: noon, calendar: calendar)
        ledger.record(gutter, now: noon, calendar: calendar)
        let data = try JSONEncoder().encode(ledger)
        XCTAssertEqual(try JSONDecoder().decode(ShopLedger.self, from: data), ledger)
    }
}
```

- [ ] **Step 2: Run.** Expected: compile errors.
- [ ] **Step 3: Implement** `Shop.swift`:

```swift
import Foundation

/// The board pieces the shop sells and their prices (spec 2B section 4.7).
public enum Shop {
    /// In the order the sheet lists them: tier 3 and 4 of Lumber, Stone and Roofing.
    public static let pieces: [Item] = [
        Item(chain: .lumber, tier: 3), Item(chain: .lumber, tier: 4),
        Item(chain: .stone, tier: 3), Item(chain: .stone, tier: 4),
        Item(chain: .roofing, tier: 3), Item(chain: .roofing, tier: 4),
    ]

    /// The first price of the day: 15 coins for tier 3, 30 for tier 4. Nil for a piece the shop does not sell.
    public static func startPrice(of item: Item) -> Int? {
        guard pieces.contains(item) else { return nil }
        return item.tier == 3 ? 15 : 30
    }

    /// The price after `buys` buys today: each buy makes it 1.5 times the last price, rounded up to a multiple of 5
    /// (tier 3: 15, 25, 40, 60, 90). Nil for a piece the shop does not sell.
    public static func price(of item: Item, afterBuys buys: Int) -> Int? {
        guard var price = startPrice(of: item) else { return nil }
        for _ in 0..<max(0, buys) {
            price = (price * 3 + 9) / 10 * 5
        }
        return price
    }
}

/// What the shop sold on one day, per piece. Counts made on an earlier day than `now` do not count (spec 2B 4.7).
public struct ShopLedger: Hashable, Codable, Sendable {
    /// The start of the day the counts belong to. Nil before the first buy.
    public private(set) var day: Date?
    public private(set) var buys: [Item: Int]

    public init() {
        day = nil
        buys = [:]
    }

    /// How many of `item` were bought today. 0 once `now` is on a later day than the counts. A `now` on an earlier
    /// day (the clock was set back) keeps them, so going back never makes a piece cheaper.
    public func buys(of item: Item, now: Date, calendar: Calendar) -> Int {
        guard let day, calendar.startOfDay(for: now) <= day else { return 0 }
        return buys[item] ?? 0
    }

    /// Counts one buy of `item` at `now`, starting a new day's counts first when `now` is on a later day.
    public mutating func record(_ item: Item, now: Date, calendar: Calendar) {
        let today = calendar.startOfDay(for: now)
        if day == nil || today > day! {
            day = today
            buys = [:]
        }
        buys[item, default: 0] += 1
    }
}
```

Check the integer rounding against the test: `(p * 3 + 9) / 10 * 5` is `p * 1.5` rounded up to a multiple of 5 for these prices (15 gives 25, 25 gives 40, 40 gives 60, 30 gives 45, 45 gives 70, 70 gives 105).

- [ ] **Step 4: Run.** Expected: pass.
- [ ] **Step 5: Commit.** Message: `Core: shop pieces, rising prices and the day ledger`.

### Task D2: Buying a piece

**Files:**
- Create: `Packages/MergevaleCore/Sources/MergevaleCore/GameState+Shop.swift`
- Modify: `GameState.swift` (the `shop` key)
- Test: `ShopTests.swift`

- [ ] **Step 1: Failing tests** (add to `ShopTests`):

```swift
    func testBuyingAPiecePutsItNearTheMiddleAndRaisesItsPrice() {
        var g = GameState.newGame()
        g.coins = 100
        XCTAssertEqual(g.price(of: brick, now: noon, calendar: calendar), 15)
        XCTAssertEqual(g.buyPiece(brick, now: noon, calendar: calendar), .bought(at: Coord(3, 4)))
        XCTAssertEqual(g.board[Coord(3, 4)], .item(brick))
        XCTAssertEqual(g.coins, 85)
        XCTAssertTrue(g.discovered.contains(brick))
        XCTAssertEqual(g.price(of: brick, now: noon, calendar: calendar), 25)
        XCTAssertEqual(g.price(of: gutter, now: noon, calendar: calendar), 30)
    }

    func testTooFewCoinsOrAFullBoardBuysNothing() {
        var g = GameState.newGame()
        g.coins = 14
        let poor = g
        XCTAssertEqual(g.buyPiece(brick, now: noon, calendar: calendar), .notEnoughCoins(price: 15))
        XCTAssertEqual(g, poor)
        g.coins = 100
        for c in Board.allCoords where g.board[c] == nil { g.board[c] = .item(Item(chain: .stone, tier: 1)) }
        let full = g
        XCTAssertEqual(g.buyPiece(brick, now: noon, calendar: calendar), .boardFull)
        XCTAssertEqual(g, full)
    }

    func testAPieceTheShopDoesNotSellIsRefused() {
        var g = GameState.newGame()
        g.coins = 100
        XCTAssertEqual(g.buyPiece(Item(chain: .lumber, tier: 6), now: noon, calendar: calendar), .notSold)
        XCTAssertNil(g.price(of: Item(chain: .lumber, tier: 6), now: noon, calendar: calendar))
    }
```

- [ ] **Step 2: Run.** Expected: compile errors.
- [ ] **Step 3: Implement.** In `GameState.swift` add the stored property `public var shop: ShopLedger` (doc: "What the shop sold today, for the rising prices."), an init parameter `shop: ShopLedger = ShopLedger()`, the coding key `shop`, `shop = try container.decodeIfPresent(ShopLedger.self, forKey: .shop) ?? ShopLedger()` in the decoder and `try container.encode(shop, forKey: .shop)` in `encode`. (The version number changes in Group F, not here.)

`GameState+Shop.swift`:

```swift
import Foundation

/// What buying a shop piece did (spec 2B section 4.7).
public enum ShopBuyResult: Equatable, Sendable {
    case bought(at: Coord)
    /// The shop does not sell that piece. Nothing changed.
    case notSold
    /// Fewer coins than today's price. Nothing changed.
    case notEnoughCoins(price: Int)
    /// No empty cell for the piece. Nothing changed.
    case boardFull
}

extension GameState {
    /// Today's price of a shop piece, nil for a piece the shop does not sell. `calendar` sets when a day starts.
    public func price(of item: Item, now: Date, calendar: Calendar) -> Int? {
        Shop.price(of: item, afterBuys: shop.buys(of: item, now: now, calendar: calendar))
    }

    /// Buys one `item` at today's price and puts it on the board in the empty cell nearest the middle.
    public mutating func buyPiece(_ item: Item, now: Date, calendar: Calendar) -> ShopBuyResult {
        guard let price = price(of: item, now: now, calendar: calendar) else { return .notSold }
        guard coins >= price else { return .notEnoughCoins(price: price) }
        guard let spot = board.nearestEmpty(to: Economy.boardMiddle) else { return .boardFull }
        coins -= price
        board[spot] = .item(item)
        discovered.insert(item)
        shop.record(item, now: now, calendar: calendar)
        return .bought(at: spot)
    }
}
```

- [ ] **Step 4: Run.** Expected: pass.
- [ ] **Step 5: Commit.** Message: `Core: buying a shop piece`.

---

## Group E: blueprints and the Warehouse (core)

### Task E1: The Warehouse building and storage capacity

**Files:**
- Modify: `Buildings.swift`, `Economy.swift`, `GameState+Town.swift`, `GameState.swift` (doc of `storage`)
- Create: `Packages/MergevaleCore/Tests/MergevaleCoreTests/BlueprintTests.swift`
- Modify (tests): `CatalogTests.swift`, `GameStateTownTests.swift` and `AppTests/GameModelTownTests.swift` (their `Economy.storageSize` uses stay valid; nothing to change unless the compiler says so)

- [ ] **Step 1: Failing tests** in a new `BlueprintTests.swift`:

```swift
import Foundation
import XCTest
@testable import MergevaleCore

final class BlueprintTests: XCTestCase {
    let wall = Item(chain: .lumber, tier: 6)
    let foundation = Item(chain: .stone, tier: 6)
    let roof = Item(chain: .roofing, tier: 6)
    let start = Date(timeIntervalSince1970: 2_000_000)

    /// Finishes a building of `kind` at `origin` by filling it from storage. The blueprint must be allowed.
    func build(_ kind: BuildingKind, at origin: Coord, in g: inout GameState) {
        let spec = Catalog.building(kind)
        g.storage = spec.parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        let id = g.town.nextBuildingID
        XCTAssertEqual(g.placeBlueprint(kind, at: origin), .placed(id: id))
        for _ in 0..<spec.partCount { _ = g.addPart(fromStorage: 0, now: start) }
    }

    func testWarehouseSpecMatchesTheSpec() {
        let w = Catalog.building(.warehouse)
        XCTAssertEqual(w.name, "Warehouse")
        XCTAssertEqual(w.width, 3)
        XCTAssertEqual(w.height, 2)
        XCTAssertEqual(w.parts, [PartNeed(item: wall, count: 4), PartNeed(item: foundation, count: 2), PartNeed(item: roof, count: 1)])
        XCTAssertEqual(w.output, .nothing)
        XCTAssertFalse(w.makesSomething)
        XCTAssertEqual(Economy.warehouseStorage, 10)
    }

    func testAFinishedWarehouseRaisesStorageTo16() {
        var g = GameState.newGame()
        g.ownedBlueprints = [.warehouse]
        XCTAssertEqual(g.storageCapacity, 6)
        build(.warehouse, at: Coord(0, 0), in: &g)
        XCTAssertEqual(g.storageCapacity, 16)
        g.storage = Array(repeating: wall, count: 15)
        g.board[Coord(0, 0)] = .item(roof)
        XCTAssertEqual(g.sendToTown(from: Coord(0, 0)), .sent(roof))
        g.board[Coord(0, 0)] = .item(roof)
        XCTAssertEqual(g.sendToTown(from: Coord(0, 0)), .storageFull, "16 is the limit")
    }

    func testAWarehouseBlueprintDoesNotRaiseStorage() {
        var g = GameState.newGame()
        g.ownedBlueprints = [.warehouse]
        _ = g.placeBlueprint(.warehouse, at: Coord(0, 0))
        XCTAssertEqual(g.storageCapacity, 6)
    }

    func testAWarehouseMakesNothingOverTime() {
        var g = GameState.newGame()
        g.ownedBlueprints = [.warehouse]
        build(.warehouse, at: Coord(0, 0), in: &g)
        let id = g.town.buildings.last!.id
        XCTAssertEqual(g.amountWaiting(in: id, now: start.addingTimeInterval(99 * 3600)), 0)
        XCTAssertEqual(g.collect(from: id, now: start), .nothingToCollect)
    }
}
```

- [ ] **Step 2: Run.** Expected: compile errors.
- [ ] **Step 3: Implement.** `Buildings.swift`: `case warehouse` and

```swift
        case .warehouse:
            return BuildingSpec(
                kind: .warehouse,
                name: "Warehouse",
                width: 3,
                height: 2,
                parts: [
                    PartNeed(item: Item(chain: .lumber, tier: 6), count: 4),
                    PartNeed(item: Item(chain: .stone, tier: 6), count: 2),
                    PartNeed(item: Item(chain: .roofing, tier: 6), count: 1),
                ],
                output: .nothing
            )
```

Leave `Catalog.blueprintKinds` as `[.cottage]` in this task (E2 adds the Warehouse with its ownership rules). The tests set `ownedBlueprints`, so add it now. In `GameState.swift`: `public var ownedBlueprints: Set<BuildingKind>` (doc: "Blueprints earned or bought. The cottage is always available and never listed."), init parameter `ownedBlueprints: Set<BuildingKind> = []`, coding key `ownedBlueprints`, `decodeIfPresent(...) ?? []`, encoded. `placeBlueprint` does not check ownership yet (E2 does).

`Economy.swift`: `public static let warehouseStorage = 10` ("Storage spaces a finished Warehouse adds.").

`GameState+Town.swift`:

```swift
    /// How many town pieces storage holds: 6, plus 10 once a Warehouse is finished (spec 2B section 4.5).
    public var storageCapacity: Int {
        let hasWarehouse = town.buildings.contains { $0.kind == .warehouse && $0.isFinished }
        return Economy.storageSize + (hasWarehouse ? Economy.warehouseStorage : 0)
    }
```

and `sendToTown` checks `storage.count < storageCapacity`. Update the `storage` doc comment in `GameState.swift` to "At most `storageCapacity`."

App, same task: `ArtNames.building(.warehouse)` is `"building-warehouse"` through the default branch, and the art exists from A2, so `BundledArtTests` passes. `StorageRow` still shows `Economy.storageSize`; G2 changes it.

- [ ] **Step 4: Run** core and app tests. Expected: all pass.
- [ ] **Step 5: Commit.** Message: `Core: the Warehouse and storage capacity`.

### Task E2: Owning, buying and placing blueprints

**Files:**
- Create: `Packages/MergevaleCore/Sources/MergevaleCore/GameState+Blueprints.swift`
- Modify: `Buildings.swift` (`blueprintKinds`, unlocks, one per town), `GameState+Town.swift` (`PlaceResult`, `placeBlueprint`), `GameState+Milestones.swift` (Warehouse goal), `App/Model/GameModel.swift` (`tapTownTile` switch)
- Test: `BlueprintTests.swift`, `BakeryTests.testTheOvenIsNotABlueprint` (update)

- [ ] **Step 1: Failing tests** (add to `BlueprintTests`):

```swift
    func testTheBuildMenuOffersTheCottageAndTheWarehouse() {
        XCTAssertEqual(Catalog.blueprintKinds, [.cottage, .warehouse])
        XCTAssertNil(Catalog.unlock(.cottage))
        XCTAssertEqual(Catalog.unlock(.warehouse), BlueprintUnlock(cottagesNeeded: 3, price: 120))
        XCTAssertTrue(Catalog.isOnePerTown(.warehouse))
        XCTAssertFalse(Catalog.isOnePerTown(.cottage))
    }

    func testBlueprintStatus() {
        var g = GameState.newGame()
        XCTAssertEqual(g.blueprintStatus(.cottage), .ready)
        XCTAssertEqual(g.blueprintStatus(.warehouse), .toGet(price: 120, cottagesNeeded: 3, cottagesFinished: 0))
        g.ownedBlueprints = [.warehouse]
        XCTAssertEqual(g.blueprintStatus(.warehouse), .ready)
        _ = g.placeBlueprint(.warehouse, at: Coord(0, 0))
        XCTAssertEqual(g.blueprintStatus(.warehouse), .alreadyInTown)
    }

    func testBuyingTheWarehouseBlueprint() {
        var g = GameState.newGame()
        g.coins = 119
        XCTAssertEqual(g.buyBlueprint(.warehouse), .notEnoughCoins(price: 120))
        XCTAssertEqual(g.coins, 119)
        g.coins = 130
        XCTAssertEqual(g.buyBlueprint(.warehouse), .bought)
        XCTAssertEqual(g.coins, 10)
        XCTAssertTrue(g.owns(.warehouse))
        XCTAssertEqual(g.buyBlueprint(.warehouse), .alreadyOwned)
        XCTAssertEqual(g.buyBlueprint(.cottage), .alreadyOwned)
        XCTAssertEqual(g.coins, 10)
    }

    func testABlueprintNotOwnedCannotBePlaced() {
        var g = GameState.newGame()
        XCTAssertEqual(g.placeBlueprint(.warehouse, at: Coord(0, 0)), .notOwned)
        XCTAssertEqual(g.placeBlueprint(.oven, at: Coord(0, 0)), .notOwned, "the oven is never a blueprint")
        XCTAssertTrue(g.town.buildings.isEmpty)
    }

    func testOnlyOneWarehousePerTown() {
        var g = GameState.newGame()
        g.ownedBlueprints = [.warehouse]
        build(.warehouse, at: Coord(0, 0), in: &g)
        XCTAssertEqual(g.placeBlueprint(.warehouse, at: Coord(4, 0)), .alreadyInTown)
    }

    func testRemovingAnEmptyWarehouseBlueprintKeepsItOwned() {
        var g = GameState.newGame()
        g.ownedBlueprints = [.warehouse]
        guard case .placed(let id) = g.placeBlueprint(.warehouse, at: Coord(0, 0)) else { return XCTFail() }
        XCTAssertEqual(g.removeBlueprint(id), .removed)
        XCTAssertEqual(g.blueprintStatus(.warehouse), .ready)
    }

    func testTheThirdCottageMakesTheWarehouseFree() {
        var g = GameState.newGame()
        build(.cottage, at: Coord(1, 6), in: &g)
        build(.cottage, at: Coord(4, 6), in: &g)
        XCTAssertEqual(g.reachMilestones().unlocked, [])
        XCTAssertEqual(g.blueprintStatus(.warehouse), .toGet(price: 120, cottagesNeeded: 3, cottagesFinished: 2))
        build(.cottage, at: Coord(1, 8), in: &g)
        XCTAssertEqual(g.reachMilestones().unlocked, [.warehouse])
        XCTAssertTrue(g.owns(.warehouse))
        XCTAssertEqual(g.reachMilestones().unlocked, [], "only once")
    }

    func testABoughtWarehouseIsNotUnlockedAgain() {
        var g = GameState.newGame()
        g.ownedBlueprints = [.warehouse]
        for origin in [Coord(1, 6), Coord(4, 6), Coord(1, 8)] { build(.cottage, at: origin, in: &g) }
        XCTAssertEqual(g.reachMilestones().unlocked, [])
    }
```

Note `build(_:at:in:)` places a cottage while another cottage is finished; each is finished before the next is placed, so the one-blueprint rule holds. In `testTheThirdCottageMakesTheWarehouseFree` the first `reachMilestones()` also lands the Flour sack; only `unlocked` is checked.

Change `BakeryTests.testTheOvenIsNotABlueprint` to `XCTAssertFalse(Catalog.blueprintKinds.contains(.oven))`.

- [ ] **Step 2: Run.** Expected: compile errors.
- [ ] **Step 3: Implement.** `Buildings.swift`:

```swift
/// How a blueprint that is not there from the start is earned (spec 2B section 4.4): free once `cottagesNeeded`
/// cottages are finished, or bought sooner for `price` coins.
public struct BlueprintUnlock: Hashable, Sendable {
    public let cottagesNeeded: Int
    public let price: Int

    public init(cottagesNeeded: Int, price: Int) {
        self.cottagesNeeded = cottagesNeeded
        self.price = price
    }
}
```

and in `extension Catalog`: `blueprintKinds` becomes `[.cottage, .warehouse]`, plus

```swift
    /// The goal and price of a blueprint that must be earned, nil for one there from the start (the cottage).
    public static func unlock(_ kind: BuildingKind) -> BlueprintUnlock? {
        kind == .warehouse ? BlueprintUnlock(cottagesNeeded: 3, price: 120) : nil
    }

    /// True for a building the town may have only one of, blueprint or finished.
    public static func isOnePerTown(_ kind: BuildingKind) -> Bool {
        kind == .warehouse
    }
```

`GameState+Town.swift`, two new `PlaceResult` cases:

```swift
    /// The blueprint is not owned yet, or the kind is not a blueprint at all (the oven). Nothing changed.
    case notOwned
    /// The town already has its one building of this kind, as a blueprint or finished. Nothing changed.
    case alreadyInTown
```

and `placeBlueprint` checks, in this order: `Catalog.blueprintKinds.contains(kind) && owns(kind)` else `.notOwned`; one per town (`Catalog.isOnePerTown(kind) && town.buildings.contains { $0.kind == kind }`) else `.alreadyInTown`; then the existing blueprint and fit checks.

`GameState+Blueprints.swift`:

```swift
/// Where a blueprint stands for the Build menu (spec 2B section 4.4).
public enum BlueprintStatus: Equatable, Sendable {
    /// It can be placed now.
    case ready
    /// Not owned yet: free at `cottagesNeeded` finished cottages, or `price` coins now.
    case toGet(price: Int, cottagesNeeded: Int, cottagesFinished: Int)
    /// A one-per-town building that is already in the town, as a blueprint or finished.
    case alreadyInTown
}

public enum BlueprintBuyResult: Equatable, Sendable {
    case bought
    /// Owned already, or a blueprint that is never bought (the cottage). Nothing changed.
    case alreadyOwned
    case notEnoughCoins(price: Int)
}

extension GameState {
    /// True when the player may use the blueprint: the cottage always, others once earned or bought.
    public func owns(_ kind: BuildingKind) -> Bool {
        Catalog.unlock(kind) == nil || ownedBlueprints.contains(kind)
    }

    public func blueprintStatus(_ kind: BuildingKind) -> BlueprintStatus {
        if Catalog.isOnePerTown(kind), town.buildings.contains(where: { $0.kind == kind }) {
            return .alreadyInTown
        }
        if owns(kind) {
            return .ready
        }
        let unlock = Catalog.unlock(kind)!
        return .toGet(price: unlock.price, cottagesNeeded: unlock.cottagesNeeded, cottagesFinished: finishedCottages)
    }

    /// Buys blueprint `kind` for its price. It stays owned for good.
    public mutating func buyBlueprint(_ kind: BuildingKind) -> BlueprintBuyResult {
        guard !owns(kind), let unlock = Catalog.unlock(kind) else { return .alreadyOwned }
        guard coins >= unlock.price else { return .notEnoughCoins(price: unlock.price) }
        coins -= unlock.price
        ownedBlueprints.insert(kind)
        return .bought
    }
}
```

`GameState+Milestones.swift`, at the end of `reachMilestones()` before `return news`:

```swift
        for kind in Catalog.blueprintKinds {
            guard let unlock = Catalog.unlock(kind), !ownedBlueprints.contains(kind),
                  finishedCottages >= unlock.cottagesNeeded else { continue }
            ownedBlueprints.insert(kind)
            news.unlocked.append(kind)
        }
```

and its doc comment: "...the Flour sack once a cottage is finished, and each blueprint whose cottage goal is reached."

- [ ] **Step 4: Run** core tests. Expected: pass. The app fails to compile (`GameModel.tapTownTile` switches over `PlaceResult`).
- [ ] **Step 5: App, same task.** In `GameModel.tapTownTile`, case `.placing(let kind)`, add:

```swift
            case .notOwned, .alreadyInTown:
                townMode = .idle
```

(The Build menu in G4 never offers these, so no banner.) The Build menu still lists `Catalog.blueprintKinds`, which now includes the Warehouse; that is fixed in G4, and until then choosing it does nothing.

- [ ] **Step 6: Run** core and app tests. Expected: all pass.
- [ ] **Step 7: Commit.** Message: `Core: owning, buying and placing blueprints; the Warehouse goal`.

---

## Group F: saves

### Task F1: Version 3 and milestones after reading

**Files:**
- Modify: `GameState.swift`
- Test: `SaveUpgradeTests.swift`, `CodingTests.swift`

- [ ] **Step 1: Failing tests** in `SaveUpgradeTests`. Change the existing `XCTAssertEqual(game.version, 2)` to `XCTAssertEqual(game.version, 3)`. Add a version 2 fixture shaped like a real 2A save: build it by hand in the test as a JSON string (follow the file's `phase1Save` helper style; `Coord` encodes as `{"x":1,"y":6}`, a `Date` as seconds since 2001-01-01 by `JSONEncoder`'s default, `Set` as an array, enum cases with values as `{"item":{"_0":{...}}}`). It holds: version 2; the three starting generators at (2,8), (3,8), (4,8); a Twig at (2,4); town roads (3,7), (3,8), (3,9), road stock 2, a finished cottage id 1 at (1,6) with its 4 parts, bubble 12 and an `earningSince`, and a blueprint id 2 at (4,6) holding one Timber wall; `nextBuildingID` 3; storage one Roof; coins 35; `pendingGenerators` empty.

```swift
    func testA2ASaveLoadsUnchangedPlusTheFlourSack() throws {
        let game = try JSONDecoder().decode(GameState.self, from: phase2ASave())
        XCTAssertEqual(game.version, 3)
        XCTAssertEqual(game.coins, 35)
        XCTAssertEqual(game.storage, [Item(chain: .roofing, tier: 6)])
        XCTAssertEqual(game.town.roads, [Coord(3, 7), Coord(3, 8), Coord(3, 9)])
        XCTAssertEqual(game.town.roadStock, 2)
        XCTAssertEqual(game.town.buildings.map(\.id), [1, 2])
        XCTAssertEqual(game.town.building(id: 1)?.bubble, 12)
        XCTAssertEqual(game.town.building(id: 2)?.parts, [Item(chain: .lumber, tier: 6)])
        XCTAssertEqual(game.town.nextBuildingID, 3)
        XCTAssertEqual(game.board[Coord(2, 4)], .item(Item(chain: .lumber, tier: 1)))
        XCTAssertEqual(game.board[Coord(2, 7)], .generator(Generator(chain: .bakery)), "the Flour sack, nearest (3,8)")
        XCTAssertEqual(game.board.emptyCount, 63 - 5)
        XCTAssertTrue(game.ownedBlueprints.isEmpty)
        XCTAssertEqual(game.shop, ShopLedger())
    }

    func testA2ASaveWithNoCottageGainsNothing() throws {
        // the same fixture with no buildings (or a helper flag that leaves them out)
        let game = try JSONDecoder().decode(GameState.self, from: phase2ASave(withCottage: false))
        XCTAssertFalse(game.hasGenerator(.bakery))
        XCTAssertEqual(game.board.emptyCount, 63 - 4)
    }
```

Give `phase2ASave(withCottage: Bool = true)` a parameter that leaves out both buildings. Add to `CodingTests` a round trip of a 2B state: a basket on the board, an oven and a finished Warehouse in the town, `ownedBlueprints = [.warehouse]`, a shop ledger with one buy; encode, decode, `XCTAssertEqual`.
- [ ] **Step 2: Run.** Expected: FAIL (version 2, no Flour sack after reading).
- [ ] **Step 3: Implement** in `GameState.swift`: `currentVersion = 3`, its doc "1 was phase 1 (written without this key), 2 is phase 2A (the town), 3 is phase 2B (bakery, blueprints, shop)". At the end of `init(from:)`, after the Clay pit upgrade, call `reachMilestones()`. Update the decoder's doc comment: "...A 2A save gains the Flour sack if it has a finished cottage, and the Warehouse if it has 3 (milestones are checked after every read)."
- [ ] **Step 4: Run.** Expected: pass.
- [ ] **Step 5: Commit.** Message: `Core: save version 3; milestones after reading`.

---

## Group G: the app

Each task here changes `GameModel` and views. Read `App/Model/GameModel.swift`, the view named, and the matching tests in `AppTests/` first. Test model helpers (a model on a temporary save URL with a fixed clock) are in `AppTests/GameModelTownTests.swift`; reuse them in `GameModelBakeryTests.swift`. Banner texts must match the spec word for word.

### Task G1: The oven in storage and on the town

**Files:**
- Modify: `App/Model/TownMode.swift`, `App/Model/GameModel.swift`, `App/Views/TownToolRow.swift`
- Test: `AppTests/GameModelBakeryTests.swift`

Behavior (spec 2B sections 4.2 and 4.5):

- `TownMode` gains `case producer(index: Int)` ("A stored producer piece (the Bakery oven) is picked; tapping a tile puts it there.").
- `tapStorage(_:)`: when `Catalog.producerBuilding(for: state.storage[index]) != nil`, toggle `.producer(index:)` and never ask for a blueprint. Building parts keep the 2A path.
- `tapTownTile(_:)`, case `.producer(let index)`: call `state.placeProducer(fromStorage: index, at: c, now: clock())`; `.placed` sets the mode to idle and saves; `.doesNotFit` shows `.notAllowed` "The Bakery oven does not fit there." and keeps the mode; `.noSuchPiece` and `.notAProducer` set the mode to idle.
- `dropPart(_:on:)`: a producer piece is placed at `c` the same way (mode idle afterwards, same banner on a bad tile); a building part keeps the 2A path.
- `putPart`'s `.notNeeded` banner never fires for an oven now, since the oven never takes the part path.
- `needsRoad(_:)`: true only for a finished building whose `spec.makesSomething` is true and that touches no road. So the Warehouse never shows the badge.
- The storage full banner in `sendSelectedToTown` becomes "Storage is full. Use a piece from storage first."
- `TownToolRow.instruction` for `.producer`: "Tap where the Bakery oven goes."; its buttons for `.producer`: Cancel (join the `.placing, .part` case).

Tests (write first, see them fail): picking the oven in storage with no blueprint enters `.producer(index: 0)` and shows no banner; tapping a road tile shows the banner and keeps the mode; tapping a free tile places it (mode idle, the oven in `state.town.buildings`, storage empty, and the save file reloads with it); dragging the oven from storage onto a free tile places it; a picked Timber wall with no blueprint still shows "Place a blueprint first. Tap Build."; `needsRoad` is false for a finished Warehouse off the road and true for an oven off the road; the storage full banner text.

Commit message: `App: placing the Bakery oven from storage`.

### Task G2: Grouped storage up to 16

**Files:**
- Create: `App/Model/StorageGroups.swift`, `AppTests/StorageGroupsTests.swift`
- Modify: `App/Views/StorageRow.swift`

- [ ] **Step 1: Failing test:**

```swift
import MergevaleCore
import XCTest
@testable import Mergevale

final class StorageGroupsTests: XCTestCase {
    let wall = Item(chain: .lumber, tier: 6)
    let roof = Item(chain: .roofing, tier: 6)
    let oven = Item(chain: .bakery, tier: 6)

    func testPiecesGroupByKindInFirstArrivalOrderWithTheOldestIndex() {
        let groups = StorageGroups.make([wall, roof, wall, oven, roof, wall])
        XCTAssertEqual(groups, [
            StorageGroup(item: wall, count: 3, firstIndex: 0),
            StorageGroup(item: roof, count: 2, firstIndex: 1),
            StorageGroup(item: oven, count: 1, firstIndex: 3),
        ])
    }

    func testEmptyStorageHasNoGroups() {
        XCTAssertEqual(StorageGroups.make([]), [])
    }
}
```

- [ ] **Step 2: Implement** `StorageGroups.swift`:

```swift
import MergevaleCore

/// One storage slot on screen: every stored piece of one kind (spec 2B section 4.5).
struct StorageGroup: Equatable {
    let item: Item
    let count: Int
    /// The oldest piece of this kind in `GameState.storage`, the one a tap or drag takes.
    let firstIndex: Int
}

enum StorageGroups {
    /// Groups `storage` by kind, in the order each kind first arrived.
    static func make(_ storage: [Item]) -> [StorageGroup] {
        var order: [Item] = []
        var counts: [Item: Int] = [:]
        var first: [Item: Int] = [:]
        for (i, item) in storage.enumerated() {
            if counts[item] == nil {
                order.append(item)
                first[item] = i
            }
            counts[item, default: 0] += 1
        }
        return order.map { StorageGroup(item: $0, count: counts[$0]!, firstIndex: first[$0]!) }
    }
}
```

- [ ] **Step 3: The row.** `StorageRow` shows `StorageGroups.make(model.state.storage)` as slots, padded with empty slots up to 6, all 44 points as today. A slot with `count >= 2` wears a count badge (white circle, ink number, bottom right, like `CellView`'s badge). Tap and drag use `group.firstIndex`. A slot is highlighted when the picked index (`.part(index:)` or `.producer(index:)`) holds that slot's kind. The label is `"Storage \(storage.count) of \(model.state.storageCapacity)"`. VoiceOver: `"\(item.name), \(count) in storage"`. While a drag is in flight the indices do not change, so dragging by `firstIndex` is safe.
- [ ] **Step 4: Run** the app tests (`xcodegen generate` first). Expected: pass.
- [ ] **Step 5: Commit.** Message: `App: storage groups pieces by kind and holds 16 with a Warehouse`.

### Task G3: Town pictures by size, the basket bubble and the small badge

**Files:**
- Modify: `App/Model/ArtNames.swift`, `App/Views/TownGridView.swift`
- Test: `AppTests/ArtNamesTests.swift`

- `ArtNames` gains the picture size of each building, in points of the drawing, and where its front edge is:

```swift
    /// A building picture's drawing size and the y of its front edge (the bottom of its footprint) in the drawing.
    /// The picture is drawn as wide as the footprint; whatever is above the front edge's footprint rises over the row
    /// behind.
    struct BuildingPicture: Equatable {
        let width: CGFloat
        let height: CGFloat
        let frontEdge: CGFloat
    }

    static func buildingPicture(_ kind: BuildingKind) -> BuildingPicture {
        switch kind {
        case .cottage: return BuildingPicture(width: 128, height: 144, frontEdge: 134)
        case .warehouse: return BuildingPicture(width: 192, height: 144, frontEdge: 134)
        case .oven: return BuildingPicture(width: 64, height: 64, frontEdge: 57)
        }
    }
```

  (The A1 oven's stone base ends at y 57 of its 64 by 64 box; its firewood and ground shadow reach a little lower, which is fine. `import CoreGraphics` if needed.) Test: the cottage values are unchanged and the Warehouse is 192 wide.
- `TownGridView.building(_:side:)` draws a finished building with its picture: width `w`, height `w * height / width`, offset `y: w * (height - frontEdge) / width` in place of the cottage-only numbers, and the comment says so.
- The bubble: for an oven, the coin image becomes `ArtNames.basket` and the number is the baskets waiting; for the Warehouse there is never a bubble (its amount is always 0). Rename the helper `bubble(_ amount: Int, icon: String)`.
- The "No road" badge on a building 1 tile wide is the signpost alone in an 18 point dark circle in the bottom right corner of the tile (it was 22 points centered on the front edge, which hid the oven's mouth); 2 tiles or wider keeps the 2A capsule.
- `tileLabel`: an oven reads `"Bakery oven, \(n) bread baskets to collect\(road), \(place)"` with `road` = ", no road, not baking" (1 basket reads "1 bread basket"); the Warehouse reads `"Warehouse, storage for 10 more, \(place)"`; the cottage is unchanged.
- `BlueprintView`: the slots must fit any footprint. Use `columns = building.spec.width == 3 ? 4 : 2`, and a slot side of `min(side * 0.8, (footprintWidth - 12 - 4 * CGFloat(columns - 1)) / CGFloat(columns))`, so the Warehouse's 7 slots sit in 2 rows of 4 inside 3 by 2 tiles. Pass the footprint width in.
- The "+20" rising number stays coins only (it is driven by `collectFlash`, which only `.collected` sets).

App tests: existing ones pass; the art names test above. Then a look in the simulator is in H2.

Commit message: `App: town pictures by size, the basket bubble and the small No road badge`.

### Task G4: The Build menu and blueprint banners

**Files:**
- Modify: `App/Views/TownToolRow.swift`, `App/Model/GameModel.swift`, `App/Model/BuildingSpec+Offer.swift`
- Test: `AppTests/GameModelBakeryTests.swift`, `AppTests/GameModelNoticeTests.swift`

Behavior (spec 2B section 4.4):

- The menu lists, for each kind in `Catalog.blueprintKinds` by `state.blueprintStatus(kind)`: `.ready` gives a button with `offerTitle` ("Warehouse, 3 by 2") that calls `model.startPlacing(kind)`; `.toGet(price, ...)` gives "Buy Warehouse blueprint, 120 coins" calling `model.buyBlueprint(kind)`; `.alreadyInTown` gives nothing. The message lists `offerText` for each ready kind and, for each `.toGet`, "Warehouse: free once 3 cottages are finished (1 of 3 so far), or buy it now for 120 coins." Put that text in `BuildingSpec+Offer.swift` as `func unlockText(price:cottagesNeeded:cottagesFinished:) -> String` and test it.
- `GameModel.buyBlueprint(_ kind:)`: `.bought` saves and goes straight to `startPlacing(kind)`; `.notEnoughCoins(let price)` shows `.notAllowed` "The Warehouse blueprint costs \(price) coins." (with the building's name); `.alreadyOwned` does nothing.
- `startPlacing` refuses a kind whose status is not `.ready`.
- `milestoneText` (from B2) adds, for each unlocked kind, "The Warehouse blueprint is free to build." (with the name), after the arrival sentences.
- `putPart`'s finished banner for a Warehouse is "Warehouse finished! Storage holds 16." (use `state.storageCapacity`); the cottage keeps "Cottage finished!" plus milestones.

Tests (first): status-driven menu entries are hard to test through `confirmationDialog`, so test the model: `buyBlueprint` with 119 coins (banner, coins unchanged), with 130 (coins 10, mode `.placing(.warehouse)`, saved); the third cottage's banner is "Cottage finished! The Warehouse blueprint is free to build." (the Flour sack arrived with the first, so no arrival sentence); finishing a Warehouse shows "Warehouse finished! Storage holds 16."; `unlockText(price: 120, cottagesNeeded: 3, cottagesFinished: 1)` gives the sentence above.

Commit message: `App: the Build menu offers and sells blueprints`.

### Task G5: Shop pieces

**Files:**
- Modify: `App/Model/GameModel.swift`, `App/Views/ShopSheet.swift`
- Test: `AppTests/GameModelBakeryTests.swift`

- `GameModel.init` gains `calendar: Calendar = .autoupdatingCurrent` (so a time zone change while the app runs is followed), stored and passed to the core shop calls. Tests pass a calendar fixed to `TimeZone(secondsFromGMT: 0)`.
- `GameModel.price(of: Item) -> Int?` and `GameModel.buyPiece(_ item: Item)`: `.bought` shows `.townNews` "\(item.name) went to the board." and saves; `.notEnoughCoins(let price)` shows `.notAllowed` "\(item.name) costs \(price) coins."; `.boardFull` shows `.boardFull` "The board is full. Make room first."; `.notSold` does nothing.
- `ShopSheet`: wrap the content in a `ScrollView`; keep the road row; add a "Pieces" heading (bold, like the road title) and one row per `Shop.pieces` with the piece picture (44 points, on the cell fill), its name, the line "Lands on the board", and the buy button. The button reads "Buy, \(price) coins"; it is off and dimmed with too few coins; with a full board (`model.state.board.emptyCount == 0`) it reads "Board full" and is off. The sheet's detents become `[.medium, .large]` in `TownView`. Text sizes cap at xxxLarge as today.

Tests (first): buying a Brick with 100 coins puts it at (3,4), coins 85, banner "Brick went to the board.", price now 25; with 14 coins, banner "Brick costs 15 coins." and nothing changes; after midnight (advance the fixed clock past the next midnight of the fixed calendar) the price is 15 again.

Commit message: `App: the shop sells tier 3 and 4 pieces`.

### Task G6: The quarry scene

**Files:**
- Create: `App/Model/SceneKind.swift`
- Modify: `App/Model/ArtNames.swift`, `App/Model/GameModel.swift`, `App/Views/SceneBackground.swift`, `App/Views/ContentView.swift`, `App/Views/TownView.swift`
- Test: `AppTests/ArtNamesTests.swift`, `AppTests/BundledArtTests.swift`, `AppTests/GameModelBakeryTests.swift`

- `SceneKind.swift`:

```swift
import MergevaleCore

/// The picture behind both screens (spec 2B section 4.6): the quarry while the blueprint's next part is a Stone
/// foundation or a Roof, the lumberyard otherwise.
enum SceneKind: Equatable {
    case lumberyard
    case quarry

    init(nextPart: Item?) {
        switch nextPart?.chain {
        case .stone?, .roofing?: self = .quarry
        default: self = .lumberyard
        }
    }
}
```

- `ArtNames.scene` becomes `static func scene(_ kind: SceneKind) -> String` ("scene-lumberyard", "scene-quarry"). Update `testSceneName`, `testGeneratorNamesDifferFromPieceAndSceneNames` (seed `seen` with both scene names) and `BundledArtTests.testSceneIsBundled` (both scenes).
- `GameModel.scene: SceneKind { SceneKind(nextPart: state.nextNeededPart) }`.
- `SceneBackground` takes `let scene: SceneKind` and shows `Image(decorative: ArtNames.scene(scene))` with `.id(scene)` and `.transition(.opacity)` inside the overlay, animated by `.animation(reduceMotion ? nil : .easeInOut(duration: 0.4), value: scene)` (read `accessibilityReduceMotion` from the environment). `ContentView` and `TownView` pass `model.scene`.
- Tests (first): `SceneKind(nextPart:)` for nil, a Timber wall, a Stone foundation and a Roof; `model.scene` goes lumberyard (no blueprint), lumberyard (cottage blueprint, no parts), quarry (both walls in), lumberyard again after the cottage is finished.

Commit message: `App: the quarry scene follows the blueprint's next part`.

---

## Group H: docs, checks and the tester build

### Task H1: Docs and version

**Files:**
- Modify: `README.md`, `docs/superpowers/specs/2026-12-10-mergevale-design.md` (section 4), `docs/superpowers/specs/2026-12-11-phase-2a-town-design.md` (section 9), `project.yml`, `docs/RELEASING.md`

- README: the opening paragraph describes 2B (four chains with the Bakery; the oven and bread baskets; the Warehouse blueprint, earned or bought; tier 3 and 4 pieces in the shop with prices that rise each buy and reset at midnight; the quarry scene); link the 2B spec and plan; the Layout list names `bakery.svg`, the Warehouse in `town.svg` and the quarry in `scene.mjs`; the AppTests line mentions the bakery and storage tests.
- Main spec section 4: "2 board to town (split into 2A ..., and 2B, the bakery, the first blueprints (the Warehouse, earned or bought), shop pieces and the quarry scene in `2026-12-12-phase-2b-bakery-design.md`), 3 more blueprints and town levels, ...". Section 5's scene bullet: "(the phase 2B spec defines the rule: walls show the lumberyard, a foundation or a roof the quarry)" and drop "Until 2B the board shows the lumberyard and forest."
- 2A spec section 9: add one line under the 2B bullet: "Changed in 2B (`2026-12-12-phase-2b-bakery-design.md`): the Warehouse and blueprints that are earned or bought moved from Phase 3 into 2B."
- `project.yml`: `MARKETING_VERSION: 0.2.0`, `CURRENT_PROJECT_VERSION: 1`.
- `docs/RELEASING.md`: section 6 (what testers try) adds the bakery loop, the Warehouse and the shop pieces; the run log gets a 2B line once H2 archives.

Commit message: `Docs: phase 2B in the README and specs; version 0.2.0`.

### Task H2: Checks in the simulator and the archive

Done by the controller, not a subagent.

- Run core and app tests; record the counts.
- A throwaway UI test (not committed) on the iPhone 17e from a seeded save: finish the first cottage (Flour sack lands), place an oven from storage, collect its basket, tap the basket four times, buy a Brick (price rises), buy and build the Warehouse (storage 16), watch the scene switch to the quarry and back. Screenshot each step and look at them.
- Board and Town screens at the default, xxxLarge and largest accessibility text sizes on the 17e. Town tiles stay 44 points; storage stays one row.
- The owner's iPhone 17 save: the backup is in `build/saves/flynn-iphone17-save-2026-12-12.json` (git-ignored). Install 2B on the iPhone 17 only after the 17e passes; the board must load unchanged.
- Restore the 17e (real build installed, text size large, shut down).
- Archive `build/Mergevale.xcarchive` (Release, no `-allowProvisioningUpdates`), record it in `docs/RELEASING.md`. No upload without the owner's yes in chat.
- Update this plan's status section and commit.

## Status (2026-12-12)

Built on branch `phase-2b`, not pushed. Core 157 tests, app 129 tests, 0 failures. Every group was reviewed by a separate reviewer and the findings fixed; a final whole-branch review found nothing critical or important. H2 is done: the UI loop, the three text sizes, the owner's iPhone 17 save and the 0.2.0 (1) archive are recorded in `docs/RELEASING.md`.

Changed from the plan while building: the shop counts are keyed by calendar date (not a saved moment) so moving west keeps them; saved counts are checked and capped; the tuning numbers live in `Economy.swift`; the small No road badge is 18 points in the tile's bottom right corner; building names in sentences keep their capital except the cottage; the lumberyard stays under the quarry during the crossfade; an open shop follows midnight; a piece dropped beside the grid gets the does-not-fit banner.

Left for later (minor, no tester on a fresh install meets them): milestones reached while reading an older save show no banner (the Flour sack or Warehouse just appears); a hand-edited save with extreme numbers in a building can still crash the Town tab (true since 2A); the 0.4 second crossfade and Reduce Motion were not watched; VoiceOver was not run end to end; nothing was tried on a real phone.

