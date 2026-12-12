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
