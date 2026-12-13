# Phase 3B (Garden, town levels and the Town Hall) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build part 3B of `docs/superpowers/specs/2026-12-12-phase-3-builds-and-levels-design.md` (sections 5, 6 and the 3B parts of 7 to 9). The fifth chain, Garden, arrives with its Flower basket at town level 2. Finished cottages bring residents and Park beds placed as decor bring Charm; together they make the town's points and level (2 at 6 points, 3 at 16), and each level is news exactly once. Blueprints are earned by level: the Warehouse at 2, the Town Hall at 3, or bought sooner. The Town Hall (3 by 3, its last part a Park bed) gives a second builder and a daily gift of 25 coins and a bread basket. The town shows its level under the title, and the meadow scene shows while the Town Hall needs its Park bed. Saves go to version 5.

**Architecture:** The rules stay in the pure Swift package `Packages/MergevaleCore`. `TownLevel` works out residents, Charm, points and level from the town and is never saved. `GameState.levelReached` (saved) only records which "Town level N!" news was given. `reachMilestones()` (run at the end of every `catchUp(now:)`, and by placing a Park bed) reports each level crossed, lands the Flower basket and frees blueprints by level. `builderCount` becomes computed, so `catchUp`, which reads it again after every finish, gives the second builder from the Town Hall's finish moment with no loop change. The gift reuses the shop's calendar date key. The app (`App/`) turns the news into banners, routes a stored Park bed by the tile tapped, shows the gift bubble, the level line and a three blueprint Build menu, and holds catch-up news while a sheet or dialog covers the screen.

**Tech Stack:** Swift 5, SwiftUI (iOS 17), XCTest, XcodeGen.

---

## Ground rules for every task

- Branch `phase-3b`. It already exists, made from `phase-3a`, and already holds the art and the spec note. Before Task 1, check all three:
  - `git -C /Users/flynnkavanaugh/Documents/GitHub/mergevale branch --show-current` prints `phase-3b`.
  - `git -C /Users/flynnkavanaugh/Documents/GitHub/mergevale log --oneline` lists `8ca0749 Art: Garden pieces, Flower basket, Town Hall and the meadow scene` and `14d96d4 Docs: phase 3B saves keep the highest level already told`.
  - `ls /Users/flynnkavanaugh/Documents/GitHub/mergevale/App/Resources/Assets.xcassets/Art` lists `piece-garden-1.imageset` to `piece-garden-6.imageset`, `generator-garden.imageset`, `building-townhall.imageset` and `scene-meadow.imageset`.
  If any check fails, stop and tell the controller. No task draws or exports art.
- Never push, merge or rebase. Commit where a task says, with the message given, ending with these two lines:

```
Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01D2hRLBczL12cZMfq56vJcY
```

- Core tests: `cd /Users/flynnkavanaugh/Documents/GitHub/mergevale/Packages/MergevaleCore && swift test 2>&1 | grep -E "error:|failed|Executed .* tests" | tail -8` (expect `Executed N tests, with 0 failures`).
- App tests (after adding or renaming any file, run `xcodegen generate` first, or the new file is not built):

```
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate -q && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=461422F8-FC96-45C1-B551-232ADC249BE9' -derivedDataPath /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/dd-3b test 2>&1 | grep -E "error:|failed|Executed .* tests|TEST (SUCC|FAIL)" | tail -8
```

- Never install anything on the iPhone 17 simulator (UDID 60D753E3-1FFF-44B9-886C-5A5A48798B4B). It holds the owner's save.
- `Mergevale.xcodeproj` and `App/Info.plist` are generated. Never commit them, and never commit anything under `build/`.
- Docs and comments: plain words, no em or en dashes.
- Every commit leaves both test suites green. When a change makes an existing test fail, the task names that test and says how it changes. Only the existing tests a task names may change, and only as it says. Any other failure is a bug in the new code.
- Write the failing test first, run it and see it fail, then write the code. Where a new test passes at once, the task says so and why (it pins behavior an earlier task already gives).
- Edits are written as "In `file`, replace:" followed by the exact old text and the new text, "In `file`, add before the last closing brace:" (the closing brace of the file's last type, for a test class), or "Create `file`:" with the whole file. Each old text appears exactly once in its file.
- Test counts: core 191 and app 168 before Task 1. Each task gives the counts after it.

## File map

Core (`Packages/MergevaleCore/Sources/MergevaleCore/`):

| File | Change |
| --- | --- |
| `Catalog.swift` | `ChainID.garden`, the Garden chain (decor), the Flower basket |
| `Buildings.swift` | `BuildingKind.parkbed` and `.townhall` with their specs; `BlueprintUnlock` by level; three blueprints; the Park bed is placed like the oven |
| `Economy.swift` | the 3B numbers; `warehouseCottageGoal` goes |
| `TownLevel.swift` (new) | residents, Charm, points, level, points to the next level |
| `GameState.swift` | version 5, `levelReached`, `lastGiftDay` |
| `GameState+Milestones.swift` | levels in `MilestoneNews`; the Flower basket at level 2; blueprints freed by level |
| `GameState+Blueprints.swift` | `BlueprintStatus.toGet` carries the levels; `BlueprintBuyResult.notYet` |
| `GameState+Builds.swift` | `builderCount` computed from a finished Town Hall |
| `GameState+Town.swift` | `PlaceProducerResult.decorPlaced`; placing a Park bed hands out milestones |
| `Shop.swift` | the date key becomes internal, for the gift |
| `GameState+Gift.swift` (new) | `giftIsReady`, `collectGift` |

App (`App/`):

| File | Change |
| --- | --- |
| `Model/ArtNames.swift` | the Park bed and Town Hall pictures, the meadow scene |
| `Model/SceneKind.swift` | `.meadow` while the next part is a Park bed |
| `Model/BuildingSpec+Offer.swift` | the Build menu line by level |
| `Model/GameModel.swift` | level sentences in order; Park bed routing; "You have a second builder."; the gift; banner time by length; news held under a cover |
| `Model/TownMode.swift` | doc comment only (`.producer` also carries a Park bed) |
| `Views/SceneBackground.swift` | the meadow fades in like the quarry |
| `Views/TownGridView.swift` | VoiceOver for the new buildings; the gift bubble |
| `Views/TownToolRow.swift` | the Build menu for three blueprints |
| `Views/TownView.swift` | the level line; held news under the Shop |
| `Views/NoticeBanner.swift` | 3 lines; time by length |
| `Views/ContentView.swift` | held news under the Start over question |
| `Model/Notice.swift` | doc comment only |

Tests: core `Packages/MergevaleCore/Tests/MergevaleCoreTests/` (new `TownLevelTests.swift`, `TownHallTests.swift`, `ParkBedTests.swift`, `GiftTests.swift`; additions and named changes in `CatalogTests.swift`, `BlueprintTests.swift`, `SaveUpgradeTests.swift`, `GameStateTownTests.swift`); app `AppTests/` (new `GameModelGardenTests.swift`; additions and named changes in `ArtNamesTests.swift`, `BundledArtTests.swift`, `TownGridLabelsTests.swift`, `GameModelBuildTests.swift`, `GameModelBakeryTests.swift`, `GameModelNoticeTests.swift`, `ViewTextTests.swift`).

Docs: `README.md`, `docs/RELEASING.md`, this plan's status. The spec already records `levelReached` (commit 14d96d4); no spec edit is planned.

---

## Task 1: The Garden chain, the Park bed and the Town Hall in the catalog; their pictures and the meadow scene

**Files:**
- Modify: `Packages/MergevaleCore/Sources/MergevaleCore/Catalog.swift`, `Buildings.swift`, `Economy.swift`
- Modify: `App/Model/ArtNames.swift`, `App/Model/SceneKind.swift`, `App/Views/SceneBackground.swift`, `App/Views/TownGridView.swift`
- Test: `Packages/MergevaleCore/Tests/MergevaleCoreTests/CatalogTests.swift`, `AppTests/ArtNamesTests.swift`, `AppTests/BundledArtTests.swift`, `AppTests/TownGridLabelsTests.swift`

Why together: the two new `BuildingKind` cases break two exhaustive switches in the app (`ArtNames.buildingPicture`, `TownGridView.finishedLabel`), and `BundledArtTests` checks a picture for every case. The art is already in the asset catalog, so the app's names, pictures and the meadow scene are wired here too (decision 1). The Park bed and the Town Hall exist in the catalog but nothing can place them yet: the Town Hall is not in the Build menu until Task 4, and a Park bed piece cannot reach the town until Task 6.

Existing tests that change (only these):
- `ArtNamesTests.testGeneratorNamesDifferFromPieceAndSceneNames`: it lists the scene names by hand; it starts from every `SceneKind` instead, so the meadow is checked too.
- `BundledArtTests.testSceneIsBundled`: it lists the scenes by hand; it loops over `SceneKind.allCases`, so `scene-meadow` is checked.

- [ ] **Step 1: Write the failing tests.**

In `Packages/MergevaleCore/Tests/MergevaleCoreTests/CatalogTests.swift`, add before the last closing brace:

```swift

    // MARK: Phase 3B

    func testGardenChainMatchesTheSpec() {
        let garden = Catalog.chain(.garden)
        XCTAssertEqual(garden.name, "Garden")
        XCTAssertEqual(garden.tierNames, ["Bud", "Flower", "Bouquet", "Planter", "Flower bed", "Park bed"])
        XCTAssertEqual(garden.townPieceKind, .decor)
        XCTAssertEqual(Catalog.generator(.garden).name, "Flower basket")
        XCTAssertEqual(Catalog.generator(.garden).dropWeights, [85, 15])
    }

    func testParkBedSpec() {
        let bed = Catalog.building(.parkbed)
        XCTAssertEqual(bed.name, "Park bed")
        XCTAssertEqual(bed.width, 1)
        XCTAssertEqual(bed.height, 1)
        XCTAssertEqual(bed.parts, [PartNeed(item: Item(chain: .garden, tier: 6), count: 1)])
        XCTAssertEqual(bed.output, .nothing)
        XCTAssertFalse(bed.makesSomething, "it needs no road")
        XCTAssertEqual(bed.buildSeconds, 0)
        XCTAssertFalse(Catalog.isOnePerTown(.parkbed), "any number")
    }

    func testTownHallSpec() {
        let hall = Catalog.building(.townhall)
        XCTAssertEqual(hall.name, "Town Hall")
        XCTAssertEqual(hall.width, 3)
        XCTAssertEqual(hall.height, 3)
        XCTAssertEqual(hall.parts, [
            PartNeed(item: Item(chain: .lumber, tier: 6), count: 4),
            PartNeed(item: Item(chain: .stone, tier: 6), count: 3),
            PartNeed(item: Item(chain: .roofing, tier: 6), count: 2),
            PartNeed(item: Item(chain: .garden, tier: 6), count: 1),
        ], "walls, foundations, roofs, then the Park bed")
        XCTAssertEqual(hall.partCount, 10)
        XCTAssertEqual(hall.output, .nothing)
        XCTAssertFalse(hall.makesSomething, "it works with or without a road")
        XCTAssertEqual(hall.buildSeconds, 4 * 3600)
        XCTAssertTrue(Catalog.isOnePerTown(.townhall))
    }

    func testPhase3BNumbers() {
        XCTAssertEqual(Economy.townHallBuildSeconds, 14_400)
        XCTAssertEqual(Economy.townHallBuilders, 1)
        XCTAssertEqual(Economy.residentsPerCottage, 2)
        XCTAssertEqual(Economy.charmPerParkBed, 5)
        XCTAssertEqual(Economy.levelPoints, [6, 16])
        XCTAssertEqual(Economy.flowerBasketLevel, 2)
        XCTAssertEqual(Economy.warehouseLevel, 2)
        XCTAssertEqual(Economy.townHallLevel, 3)
        XCTAssertEqual(Economy.townHallBuyableFromLevel, 2)
        XCTAssertEqual(Economy.townHallBlueprintPrice, 300)
        XCTAssertEqual(Economy.giftCoins, 25)
    }
```

In `AppTests/ArtNamesTests.swift`, replace:

```swift
        var seen: Set<String> = [ArtNames.scene(.lumberyard), ArtNames.scene(.quarry)]
```

with:

```swift
        var seen = Set(SceneKind.allCases.map(ArtNames.scene))
```

In `AppTests/ArtNamesTests.swift`, add before the last closing brace:

```swift

    // MARK: Phase 3B

    func testGardenTownHallAndMeadowNames() {
        XCTAssertEqual(ArtNames.item(Item(chain: .garden, tier: 1)), "piece-garden-1")
        XCTAssertEqual(ArtNames.item(Item(chain: .garden, tier: 6)), "piece-garden-6")
        XCTAssertEqual(ArtNames.generator(Generator(chain: .garden)), "generator-garden")
        XCTAssertEqual(ArtNames.building(.parkbed), "piece-garden-6", "a Park bed on the town is its piece")
        XCTAssertEqual(ArtNames.building(.townhall), "building-townhall")
        XCTAssertEqual(ArtNames.scene(.meadow), "scene-meadow")
    }

    func testTheParkBedAndTownHallPictures() {
        XCTAssertEqual(
            ArtNames.buildingPicture(.parkbed),
            ArtNames.BuildingPicture(width: 64, height: 64, frontEdge: 57),
            "drawn like the oven, one tile"
        )
        XCTAssertEqual(
            ArtNames.buildingPicture(.townhall),
            ArtNames.BuildingPicture(width: 192, height: 208, frontEdge: 198),
            "3 tiles wide; it rises over the row behind"
        )
    }

    func testTheSceneIsTheMeadowWhileTheNextPartIsAParkBed() {
        XCTAssertEqual(SceneKind(nextPart: Item(chain: .garden, tier: 6)), .meadow)
        XCTAssertEqual(SceneKind(nextPart: Item(chain: .lumber, tier: 6)), .lumberyard)
        XCTAssertEqual(SceneKind(nextPart: Item(chain: .roofing, tier: 6)), .quarry)
        XCTAssertEqual(SceneKind(nextPart: nil), .lumberyard)
    }
```

In `AppTests/BundledArtTests.swift`, replace:

```swift
    func testBakeryPiecesAreBundled() {
        assertPieces(of: .bakery)
    }
```

with:

```swift
    func testBakeryPiecesAreBundled() {
        assertPieces(of: .bakery)
    }

    func testGardenPiecesAreBundled() {
        assertPieces(of: .garden)
    }
```

In `AppTests/BundledArtTests.swift`, replace:

```swift
        for kind in [SceneKind.lumberyard, .quarry] {
```

with:

```swift
        for kind in SceneKind.allCases {
```

In `AppTests/TownGridLabelsTests.swift`, replace:

```swift
    func testTheWarehouseReadsItsStorage() {
        XCTAssertEqual(label(.warehouse, waiting: 0), "Warehouse, storage for 10 more, column 3, row 8")
    }
```

with:

```swift
    func testTheWarehouseReadsItsStorage() {
        XCTAssertEqual(label(.warehouse, waiting: 0), "Warehouse, storage for 10 more, column 3, row 8")
    }

    func testAParkBedReadsItsCharm() {
        XCTAssertEqual(label(.parkbed, waiting: 0), "Park bed, 5 Charm, column 3, row 8")
    }

    func testTheTownHallReadsItsName() {
        XCTAssertEqual(label(.townhall, waiting: 0), "Town Hall, column 3, row 8")
    }
```

- [ ] **Step 2: Run the core tests and see them fail.** They do not compile: `ChainID` has no member `garden`, `BuildingKind` has no `parkbed` or `townhall`, `Economy` has no `townHallBuildSeconds`.

- [ ] **Step 3: Add the Garden chain.**

In `Packages/MergevaleCore/Sources/MergevaleCore/Catalog.swift`, replace:

```swift
/// The merge chains in the game. Phase 2B ships four of the five in the spec (section 3).
public enum ChainID: String, Codable, CaseIterable, Sendable {
    case lumber
    case stone
    case roofing
    case bakery
}
```

with:

```swift
/// The merge chains in the game: all five in the spec (section 3) from phase 3B.
public enum ChainID: String, Codable, CaseIterable, Sendable {
    case lumber
    case stone
    case roofing
    case bakery
    case garden
}
```

In `Packages/MergevaleCore/Sources/MergevaleCore/Catalog.swift`, replace:

```swift
                tierNames: ["Wheat", "Flour", "Dough", "Loaf", "Pastry tray", "Bakery oven"],
                townPieceKind: .producer
            )
        }
```

with:

```swift
                tierNames: ["Wheat", "Flour", "Dough", "Loaf", "Pastry tray", "Bakery oven"],
                townPieceKind: .producer
            )
        case .garden:
            return Chain(
                id: .garden,
                name: "Garden",
                tierNames: ["Bud", "Flower", "Bouquet", "Planter", "Flower bed", "Park bed"],
                townPieceKind: .decor
            )
        }
```

In `Packages/MergevaleCore/Sources/MergevaleCore/Catalog.swift`, replace:

```swift
            return GeneratorSpec(chain: .bakery, name: "Flour sack", dropWeights: [85, 15])
        }
```

with:

```swift
            return GeneratorSpec(chain: .bakery, name: "Flour sack", dropWeights: [85, 15])
        case .garden:
            return GeneratorSpec(chain: .garden, name: "Flower basket", dropWeights: [85, 15])
        }
```

- [ ] **Step 4: Add the two buildings.**

In `Packages/MergevaleCore/Sources/MergevaleCore/Buildings.swift`, replace:

```swift
/// A building the town can hold. Phase 2B adds the oven and the Warehouse.
public enum BuildingKind: String, Codable, CaseIterable, Sendable {
    case cottage
    case oven
    case warehouse
}
```

with:

```swift
/// A building the town can hold. Phase 2B adds the oven and the Warehouse; phase 3B the Park bed and the Town Hall.
public enum BuildingKind: String, Codable, CaseIterable, Sendable {
    case cottage
    case oven
    case warehouse
    /// A Park bed placed on the town as decor. It raises Town Charm (phase 3 spec section 5.1).
    case parkbed
    case townhall
}
```

In `Packages/MergevaleCore/Sources/MergevaleCore/Buildings.swift`, replace:

```swift
                output: .nothing,
                buildSeconds: Economy.warehouseBuildSeconds
            )
        }
    }
```

with:

```swift
                output: .nothing,
                buildSeconds: Economy.warehouseBuildSeconds
            )
        case .parkbed:
            return BuildingSpec(
                kind: .parkbed,
                name: "Park bed",
                width: 1,
                height: 1,
                parts: [PartNeed(item: Item(chain: .garden, tier: 6), count: 1)],
                output: .nothing,
                buildSeconds: 0
            )
        case .townhall:
            return BuildingSpec(
                kind: .townhall,
                name: "Town Hall",
                width: 3,
                height: 3,
                parts: [
                    PartNeed(item: Item(chain: .lumber, tier: 6), count: 4),
                    PartNeed(item: Item(chain: .stone, tier: 6), count: 3),
                    PartNeed(item: Item(chain: .roofing, tier: 6), count: 2),
                    PartNeed(item: Item(chain: .garden, tier: 6), count: 1),
                ],
                output: .nothing,
                buildSeconds: Economy.townHallBuildSeconds
            )
        }
    }
```

In `Packages/MergevaleCore/Sources/MergevaleCore/Buildings.swift`, replace:

```swift
    public static func isOnePerTown(_ kind: BuildingKind) -> Bool {
        kind == .warehouse
    }
```

with:

```swift
    public static func isOnePerTown(_ kind: BuildingKind) -> Bool {
        kind == .warehouse || kind == .townhall
    }
```

In `Packages/MergevaleCore/Sources/MergevaleCore/Buildings.swift`, replace:

```swift
        case .lumber, .stone, .roofing: return nil
```

with:

```swift
        case .lumber, .stone, .roofing, .garden: return nil
```

(The Garden's top piece is decor, so the `townPieceKind == .producer` guard already returns nil for it; Task 6 makes it a Park bed.)

- [ ] **Step 5: Add the numbers.** The Warehouse's cottage goal stays until Task 4.

In `Packages/MergevaleCore/Sources/MergevaleCore/Economy.swift`, replace:

```swift
    /// Seconds a builder takes for the Warehouse.
    public static let warehouseBuildSeconds: TimeInterval = 60 * 60
}
```

with:

```swift
    /// Seconds a builder takes for the Warehouse.
    public static let warehouseBuildSeconds: TimeInterval = 60 * 60
    /// Seconds a builder takes for the Town Hall (phase 3 spec section 3).
    public static let townHallBuildSeconds: TimeInterval = 4 * 60 * 60
    /// Builders a finished Town Hall adds.
    public static let townHallBuilders = 1
    /// Residents each finished cottage brings (phase 3 spec section 5.3).
    public static let residentsPerCottage = 2
    /// Town Charm each Park bed placed as decor brings.
    public static let charmPerParkBed = 5
    /// Town points that reach level 2 and level 3. Level 1 needs none; level 3 is the top level in phase 3.
    public static let levelPoints = [6, 16]
    /// The town level at which the Flower basket arrives on the board.
    public static let flowerBasketLevel = 2
    /// The town level that makes the Warehouse blueprint free.
    public static let warehouseLevel = 2
    /// The town level that makes the Town Hall blueprint free.
    public static let townHallLevel = 3
    /// The town level from which the Town Hall blueprint can be bought. It needs a Park bed, which needs the Garden.
    public static let townHallBuyableFromLevel = 2
    /// Coins that buy the Town Hall blueprint before its level is reached.
    public static let townHallBlueprintPrice = 300
    /// Coins in the Town Hall's daily gift. The gift also drops one bread basket.
    public static let giftCoins = 25
}
```

- [ ] **Step 6: Run the core tests.** All pass (195 tests).

- [ ] **Step 7: Run the app tests and see them fail.** They do not compile: `ArtNames.buildingPicture` and `TownGridView.finishedLabel` do not handle `.parkbed` and `.townhall`, and `SceneKind` has no `meadow` or `allCases`.

- [ ] **Step 8: Wire the pictures, the meadow and the VoiceOver text.**

In `App/Model/ArtNames.swift`, replace:

```swift
/// A piece is `piece-<chain>-<tier>`, a generator is `generator-<chain>`, a building is `building-<kind>`, there is one
/// `coin` and one bread basket, and the board and the town share one scene, the lumberyard or the quarry.
```

with:

```swift
/// A piece is `piece-<chain>-<tier>`, a generator is `generator-<chain>`, a building is `building-<kind>`, there is one
/// `coin` and one bread basket, and the board and the town share one scene, the lumberyard, the quarry or the meadow.
```

In `App/Model/ArtNames.swift`, replace:

```swift
    /// A building's picture. The oven on the town is the same drawing as the Bakery oven piece.
    static func building(_ kind: BuildingKind) -> String {
        switch kind {
        case .oven: return item(Item(chain: .bakery, tier: 6))
        default: return "building-\(kind.rawValue)"
        }
    }
```

with:

```swift
    /// A building's picture. The oven and the Park bed on the town are the same drawings as their top tier pieces.
    static func building(_ kind: BuildingKind) -> String {
        switch kind {
        case .oven: return item(Item(chain: .bakery, tier: 6))
        case .parkbed: return item(Item(chain: .garden, tier: 6))
        case .cottage, .warehouse, .townhall: return "building-\(kind.rawValue)"
        }
    }
```

(The old `default` would have named a `building-parkbed` picture that does not exist; listing every case makes a later kind fail to compile here instead.)

In `App/Model/ArtNames.swift`, replace:

```swift
        case .oven: return BuildingPicture(width: 64, height: 64, frontEdge: 57)
        }
```

with:

```swift
        case .oven, .parkbed: return BuildingPicture(width: 64, height: 64, frontEdge: 57)
        case .townhall: return BuildingPicture(width: 192, height: 208, frontEdge: 198)
        }
```

In `App/Model/ArtNames.swift`, replace:

```swift
        case .quarry: return "scene-quarry"
        }
```

with:

```swift
        case .quarry: return "scene-quarry"
        case .meadow: return "scene-meadow"
        }
```

In `App/Model/SceneKind.swift`, replace:

```swift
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

with:

```swift
/// The picture behind both screens (spec 2B section 4.6, phase 3 spec section 5.6): the quarry while the blueprint's next
/// part is a Stone foundation or a Roof, the meadow while it is a Park bed, the lumberyard otherwise.
enum SceneKind: Equatable, CaseIterable {
    case lumberyard
    case quarry
    case meadow

    init(nextPart: Item?) {
        switch nextPart?.chain {
        case .stone?, .roofing?: self = .quarry
        case .garden?: self = .meadow
        case .lumber?, .bakery?, nil: self = .lumberyard
        }
    }
}
```

In `App/Views/SceneBackground.swift`, replace:

```swift
/// The scene picture behind a whole screen, the lumberyard or the quarry. It sits in the background, so its size never
/// changes the layout, and the paper color shows if the picture is missing. The lumberyard always stays underneath at
/// full opacity and only the quarry fades in over it, so the screen never dips halfway through the change. Under Reduce
/// Motion the quarry comes and goes at once.
```

with:

```swift
/// The scene picture behind a whole screen, the lumberyard, the quarry or the meadow. It sits in the background, so its
/// size never changes the layout, and the paper color shows if the picture is missing. The lumberyard always stays
/// underneath at full opacity and only the quarry or the meadow fades in over it, so the screen never dips halfway through
/// the change. Under Reduce Motion they come and go at once.
```

In `App/Views/SceneBackground.swift`, replace:

```swift
                    picture(.quarry)
                        .opacity(scene == .quarry ? 1 : 0)
```

with:

```swift
                    picture(.quarry)
                        .opacity(scene == .quarry ? 1 : 0)
                    picture(.meadow)
                        .opacity(scene == .meadow ? 1 : 0)
```

In `App/Views/TownGridView.swift`, replace:

```swift
    /// What VoiceOver reads for a finished building: the cottage's coins, the oven's bread baskets, or the Warehouse's
    /// storage.
```

with:

```swift
    /// What VoiceOver reads for a finished building: the cottage's coins, the oven's bread baskets, the Warehouse's
    /// storage, a Park bed's Charm, or the Town Hall.
```

In `App/Views/TownGridView.swift`, replace:

```swift
        case .warehouse:
            return "\(b.spec.name), storage for \(Economy.warehouseStorage) more, \(place)"
        }
```

with:

```swift
        case .warehouse:
            return "\(b.spec.name), storage for \(Economy.warehouseStorage) more, \(place)"
        case .parkbed:
            return "\(b.spec.name), \(Economy.charmPerParkBed) Charm, \(place)"
        case .townhall:
            return "\(b.spec.name), \(place)"
        }
```

(The Park bed and the Town Hall make nothing, so `needsRoad` is already false for them and neither shows the "No road" sign. `BlueprintView` lays out 4 slots to a row in any footprint 3 tiles wide, so the Town Hall's 10 slots take 3 rows inside its 3 tile height; Task 12's screenshots check it.)

- [ ] **Step 9: Run both test suites.** All pass (core 195, app 174).

- [ ] **Step 10: Commit** `Catalog: the Garden chain, the Park bed and the Town Hall; the app shows their pictures and the meadow scene`.

---

## Task 2: Residents, Charm, points and the town level

**Files:**
- Create: `Packages/MergevaleCore/Sources/MergevaleCore/TownLevel.swift`, `Packages/MergevaleCore/Tests/MergevaleCoreTests/TownLevelTests.swift`

Spec 5.3. Worked out from the town each time; nothing is saved here. No existing test changes.

- [ ] **Step 1: Write the failing tests.**

Create `Packages/MergevaleCore/Tests/MergevaleCoreTests/TownLevelTests.swift`:

```swift
import XCTest
@testable import MergevaleCore

final class TownLevelTests: XCTestCase {
    /// A finished building of `kind` at `origin`, with every part in.
    func finished(_ kind: BuildingKind, id: Int, at origin: Coord) -> Building {
        var b = Building(id: id, kind: kind, origin: origin)
        b.parts = Catalog.building(kind).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        b.isFinished = true
        return b
    }

    /// A town with `cottages` finished cottages along the top rows and `parkBeds` Park beds placed as decor on row 9.
    func town(cottages: Int, parkBeds: Int = 0) -> Town {
        var buildings: [Building] = []
        for i in 0..<cottages {
            buildings.append(finished(.cottage, id: buildings.count + 1, at: Coord((i % 4) * 2, (i / 4) * 2)))
        }
        for i in 0..<parkBeds {
            buildings.append(finished(.parkbed, id: buildings.count + 1, at: Coord(i, 9)))
        }
        return Town(roads: [], buildings: buildings, nextBuildingID: buildings.count + 1)
    }

    func testANewTownIsLevel1WithNoPoints() {
        let level = TownLevel(town: Town())
        XCTAssertEqual(level.residents, 0)
        XCTAssertEqual(level.charm, 0)
        XCTAssertEqual(level.points, 0)
        XCTAssertEqual(level.level, 1)
        XCTAssertEqual(level.nextLevelPoints, 6)
        XCTAssertEqual(TownLevel.topLevel, 3)
    }

    func testEachFinishedCottageBringsTwoResidents() {
        let level = TownLevel(town: town(cottages: 2))
        XCTAssertEqual(level.residents, 4)
        XCTAssertEqual(level.points, 4)
        XCTAssertEqual(level.level, 1)
    }

    func testEachParkBedBringsFiveCharm() {
        let level = TownLevel(town: town(cottages: 1, parkBeds: 2))
        XCTAssertEqual(level.charm, 10)
        XCTAssertEqual(level.points, 12)
    }

    func testLevelsStartAt6And16Points() {
        XCTAssertEqual(TownLevel(town: town(cottages: 2, parkBeds: 0)).level, 1, "4 points")
        XCTAssertEqual(TownLevel(town: town(cottages: 3)).level, 2, "6 points")
        XCTAssertEqual(TownLevel(town: town(cottages: 3)).nextLevelPoints, 16)
        XCTAssertEqual(TownLevel(town: town(cottages: 3, parkBeds: 1)).level, 2, "11 points")
        XCTAssertEqual(TownLevel(town: town(cottages: 3, parkBeds: 2)).level, 3, "16 points")
        XCTAssertNil(TownLevel(town: town(cottages: 3, parkBeds: 2)).nextLevelPoints, "the top level")
        XCTAssertEqual(TownLevel(town: town(cottages: 8)).level, 3, "16 points from cottages alone")
    }

    func testOnlyFinishedCottagesCount() {
        var t = town(cottages: 1)
        var blueprint = Building(id: 2, kind: .cottage, origin: Coord(4, 4))
        blueprint.parts = [Item(chain: .lumber, tier: 6)]
        var full = Building(id: 3, kind: .cottage, origin: Coord(4, 6))
        full.parts = Catalog.building(.cottage).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        full.buildEndsAt = Date(timeIntervalSinceReferenceDate: 800_000_000)
        t.buildings += [blueprint, full]
        XCTAssertEqual(TownLevel(town: t).residents, 2, "a blueprint and a cottage being built have no residents yet")
    }

    func testAParkBedInsideATownHallIsAPartNotCharm() {
        var t = town(cottages: 0)
        t.buildings.append(finished(.townhall, id: 1, at: Coord(0, 0)))
        t.nextBuildingID = 2
        XCTAssertEqual(TownLevel(town: t).charm, 0)
    }

    func testTheGameStateReadsItsTownsLevel() {
        var g = GameState()
        g.town = town(cottages: 3)
        XCTAssertEqual(g.townLevel.level, 2)
        XCTAssertEqual(g.townLevel, TownLevel(town: g.town))
    }
}
```

- [ ] **Step 2: Run the core tests and see them fail.** They do not compile: `TownLevel` is not defined.

- [ ] **Step 3: Write the type.**

Create `Packages/MergevaleCore/Sources/MergevaleCore/TownLevel.swift`:

```swift
/// The town's residents, Charm, points and level (phase 3 spec section 5.3). Worked out from the town each time, never
/// saved: finished buildings and decor are never removed, so the points and the level never drop. Which level's news was
/// already given is saved apart, in `GameState.levelReached`.
public struct TownLevel: Equatable, Sendable {
    /// 2 for each finished cottage.
    public let residents: Int
    /// 5 for each Park bed placed as decor. A Park bed inside a Town Hall is a part, not Charm.
    public let charm: Int

    /// The top level in phase 3.
    public static let topLevel = Economy.levelPoints.count + 1

    public init(town: Town) {
        residents = town.buildings.filter { $0.kind == .cottage && $0.isFinished }.count * Economy.residentsPerCottage
        charm = town.buildings.filter { $0.kind == .parkbed && $0.isFinished }.count * Economy.charmPerParkBed
    }

    /// Residents plus Charm.
    public var points: Int { residents + charm }

    /// 1 at the start, 2 from 6 points, 3 from 16 points.
    public var level: Int {
        1 + Economy.levelPoints.filter { points >= $0 }.count
    }

    /// The points that reach the next level, nil at the top level.
    public var nextLevelPoints: Int? {
        Economy.levelPoints.first { points < $0 }
    }
}

extension GameState {
    /// The town's residents, Charm, points and level right now.
    public var townLevel: TownLevel { TownLevel(town: town) }
}
```

- [ ] **Step 4: Run the core tests.** All pass (202 tests). The app is unchanged (174).

- [ ] **Step 5: Commit** `Core: residents, Charm, points and the town level`.

---

## Task 3: Town levels are news once, the Flower basket arrives at level 2, and saves are version 5

**Files:**
- Modify: `Packages/MergevaleCore/Sources/MergevaleCore/GameState+Milestones.swift`, `GameState.swift`
- Modify: `App/Model/GameModel.swift`
- Test: `Packages/MergevaleCore/Tests/MergevaleCoreTests/TownLevelTests.swift`, `SaveUpgradeTests.swift`, `GameStateTownTests.swift`; `AppTests/GameModelBuildTests.swift`, `AppTests/GameModelBakeryTests.swift`

Spec 5.1, 5.3 and 6. Blueprints are still freed by finished cottages until Task 4; with cottages only, level 2 and the Warehouse's 3 cottages come at the same moment, so the banners below already read as they will at the end.

This task has two commits: first the order of the milestone sentences (spec 5.3 wants the level first, then freed blueprints, then generators that arrived; today `milestoneText` puts arrivals first), then the levels.

Existing tests that change (only these):
- `GameStateTownTests.testNewGameHasAnEmptyTownAndNoCoins`, `SaveUpgradeTests.testPhase1SaveLoadsWithItsBoardAndAddsTheClayPit`, `SaveUpgradeTests.testA2ASaveLoadsUnchanged`: the version they expect goes from 4 to 5.
- `SaveUpgradeTests.testAVersion3SaveLoadsAsVersion4WithEveryBuildingAsItWas`: renamed `testAVersion3SaveLoadsWithEveryBuildingAsItWas`, and its two version checks expect 5.
- App banners, because 3 finished cottages are now town level 2, which also brings the Flower basket:
  - `GameModelBuildTests.testCatchUpPastTwoBuildsOfTheSameKindCountsThem`: "2 buildings finished! Town level 2! The Flower basket has arrived." (and its comment).
  - `GameModelBuildTests.testCatchUpPastThreeBuildsCountsThem`: "3 buildings finished! Town level 2! The Flower basket has arrived."
  - `GameModelBuildTests.testAMilestoneFoundBeforeAPartGoesInIsNotLost`: "2 buildings finished! Town level 2! The Warehouse blueprint is free to build. The Flower basket has arrived. The cottage is being built. Ready in 15 min." (and its comment).
  - `GameModelBuildTests.testBuyingTheWarehouseBlueprintSpendsNothingWhenTheLastCottageFreedIt`: "2 buildings finished! Town level 2! The Warehouse blueprint is free to build. The Flower basket has arrived."
  - `GameModelBakeryTests.testTheThirdCottageBannerSaysTheWarehouseBlueprintIsFree`: "Cottage finished! Town level 2! The Warehouse blueprint is free to build. The Flower basket has arrived."
  - `GameModelBuildTests.testMilestoneSentencesTellTheLevelThenFreedBlueprintsThenArrivals`, written in Step 1 of this task, gains the level and the Flower basket in Step 11.

Where the Flower basket lands: nearest the Clay pit's start (3,8), like the Flour sack. On a new game (3,8) holds the Clay pit and (2,7) the Flour sack, so it lands at (3,7).

- [ ] **Step 1: Write the failing test for the sentence order.**

In `AppTests/GameModelBuildTests.swift`, add before the last closing brace:

```swift

    // MARK: Milestone sentences

    func testMilestoneSentencesTellTheLevelThenFreedBlueprintsThenArrivals() throws {
        // Like a 2A save: three finished cottages, no Flour sack, and the Warehouse not owned yet.
        var g = GameState.newGame()
        for (i, origin) in [Coord(0, 0), Coord(2, 0), Coord(4, 0)].enumerated() {
            var b = Building(id: i + 1, kind: .cottage, origin: origin)
            b.parts = parts(.cottage)
            b.isFinished = true
            b.earningSince = clock.now
            g.town.buildings.append(b)
        }
        g.town.nextBuildingID = 4
        let model = try makeModel(g)
        XCTAssertEqual(model.notice?.text, "The Warehouse blueprint is free to build. The Flour sack has arrived.")
    }
```

- [ ] **Step 2: Run the app tests and see it fail.** The banner reads "The Flour sack has arrived. The Warehouse blueprint is free to build."

- [ ] **Step 3: Put freed blueprints before arrivals.**

In `App/Model/GameModel.swift`, replace:

```swift
    /// What to tell the player about milestones just reached, nil when nothing happened: the generators that arrived,
    /// then the blueprints that are free now. A generator that waits for a cell is announced when it lands.
    private func milestoneText(_ news: MilestoneNews) -> String? {
        let arrived = news.landed.map { "The \(Catalog.generator($0.chain).name) has arrived." }
        let free = news.unlocked.map { "The \(Catalog.building($0).name) blueprint is free to build." }
        let sentences = arrived + free
        return sentences.isEmpty ? nil : sentences.joined(separator: " ")
    }
```

with:

```swift
    /// What to tell the player about milestones just reached, nil when nothing happened (phase 3 spec section 5.3): the
    /// blueprints that are free now, then the generators that arrived. A generator that waits for a cell is announced
    /// when it lands.
    private func milestoneText(_ news: MilestoneNews) -> String? {
        let free = news.unlocked.map { "The \(Catalog.building($0).name) blueprint is free to build." }
        let arrived = news.landed.map { "The \(Catalog.generator($0.chain).name) has arrived." }
        let sentences = free + arrived
        return sentences.isEmpty ? nil : sentences.joined(separator: " ")
    }
```

- [ ] **Step 4: Run both test suites.** All pass (core 202, app 175).

- [ ] **Step 5: Commit** `App: milestone sentences tell freed blueprints before the generators that arrived`.

- [ ] **Step 6: Write the failing core tests for levels and version 5.**

In `Packages/MergevaleCore/Tests/MergevaleCoreTests/TownLevelTests.swift`, add before the last closing brace:

```swift

    // MARK: Level news

    let t0 = Date(timeIntervalSinceReferenceDate: 800_000_000)
    let flowerBasket = Occupant.generator(Generator(chain: .garden))

    /// A new game with the Flour sack already on the board at (2,7) and `cottages` finished cottages along the top rows.
    func game(cottages: Int) -> GameState {
        var g = GameState.newGame()
        g.board[Coord(2, 7)] = .generator(Generator(chain: .bakery))
        g.town = town(cottages: cottages)
        g.town.roads = Economy.startingRoad
        return g
    }

    func testReachingLevel2IsToldOnceAndBringsTheFlowerBasket() {
        var g = game(cottages: 3)
        XCTAssertEqual(g.levelReached, 1)
        let news = g.catchUp(now: t0)
        XCTAssertEqual(news.milestones.levels, [2])
        XCTAssertEqual(g.levelReached, 2)
        XCTAssertEqual(news.milestones.landed, [GeneratorLanding(chain: .garden, at: Coord(3, 7))],
                       "nearest (3,8), which holds the Clay pit; (2,7) holds the Flour sack")
        XCTAssertEqual(g.board[Coord(3, 7)], flowerBasket)
        XCTAssertTrue(g.catchUp(now: t0).isEmpty, "only once")
    }

    func testBelowLevel2ThereIsNoLevelNewsAndNoFlowerBasket() {
        var g = game(cottages: 2)
        XCTAssertTrue(g.catchUp(now: t0).isEmpty)
        XCTAssertFalse(g.hasGenerator(.garden))
        XCTAssertEqual(g.levelReached, 1)
    }

    func testOneCatchUpCanCrossTwoLevels() {
        var g = game(cottages: 8)
        let news = g.catchUp(now: t0)
        XCTAssertEqual(news.milestones.levels, [2, 3], "each level crossed, lowest first")
        XCTAssertEqual(g.levelReached, 3)
        XCTAssertEqual(news.milestones.landed.map(\.chain), [.garden])
    }

    func testOnAFullBoardTheFlowerBasketWaits() {
        var g = game(cottages: 3)
        for c in Board.allCoords where g.board[c] == nil { g.board[c] = .item(Item(chain: .stone, tier: 1)) }
        let news = g.catchUp(now: t0)
        XCTAssertEqual(news.milestones.levels, [2])
        XCTAssertEqual(news.milestones.landed, [])
        XCTAssertEqual(news.milestones.waiting, [.garden])
        XCTAssertEqual(g.pendingGenerators, [.garden])
        XCTAssertTrue(g.catchUp(now: t0).isEmpty, "waiting counts as having it")
    }

    func testTheFlourSackAndTheFlowerBasketCanArriveTogether() {
        var g = game(cottages: 3)
        g.board[Coord(2, 7)] = nil  // like a 2A save: finished cottages and no Flour sack yet
        let news = g.catchUp(now: t0)
        XCTAssertEqual(news.milestones.landed, [
            GeneratorLanding(chain: .bakery, at: Coord(2, 7)),
            GeneratorLanding(chain: .garden, at: Coord(3, 7)),
        ])
    }
```

In `Packages/MergevaleCore/Tests/MergevaleCoreTests/SaveUpgradeTests.swift`, replace:

```swift
        XCTAssertTrue(game.pendingGenerators.isEmpty)
        XCTAssertEqual(game.version, 4)
```

with:

```swift
        XCTAssertTrue(game.pendingGenerators.isEmpty)
        XCTAssertEqual(game.version, 5)
```

In `Packages/MergevaleCore/Tests/MergevaleCoreTests/SaveUpgradeTests.swift`, replace:

```swift
        let game = try JSONDecoder().decode(GameState.self, from: phase2ASave())
        XCTAssertEqual(game.version, 4)
```

with:

```swift
        let game = try JSONDecoder().decode(GameState.self, from: phase2ASave())
        XCTAssertEqual(game.version, 5)
```

In `Packages/MergevaleCore/Tests/MergevaleCoreTests/SaveUpgradeTests.swift`, replace:

```swift
    func testAVersion3SaveLoadsAsVersion4WithEveryBuildingAsItWas() throws {
```

with:

```swift
    func testAVersion3SaveLoadsWithEveryBuildingAsItWas() throws {
```

In `Packages/MergevaleCore/Tests/MergevaleCoreTests/SaveUpgradeTests.swift`, replace:

```swift
        XCTAssertEqual(decoded.version, 4)
        XCTAssertEqual(GameState.currentVersion, 4)
```

with:

```swift
        XCTAssertEqual(decoded.version, 5)
        XCTAssertEqual(GameState.currentVersion, 5)
```

In `Packages/MergevaleCore/Tests/MergevaleCoreTests/SaveUpgradeTests.swift`, add before the last closing brace:

```swift

    // MARK: Version 5 (town levels)

    /// A new game with the Flour sack on the board and three finished cottages: 6 points, so the town is level 2.
    private func gameAtLevel2() -> GameState {
        var game = GameState.newGame()
        game.board[Coord(2, 7)] = .generator(Generator(chain: .bakery))
        for (i, origin) in [Coord(1, 4), Coord(4, 4), Coord(0, 0)].enumerated() {
            game.town.buildings.append(finishedCottage(id: i + 1, at: origin))
        }
        game.town.nextBuildingID = 4
        return game
    }

    func testAVersion4SaveReadsLevelReachedAs1AndTheFirstCatchUpTellsLevel2Once() throws {
        var game = gameAtLevel2()
        game.ownedBlueprints = [.warehouse]
        let data = try json(of: game) {
            $0["version"] = 4
            $0["levelReached"] = nil
        }
        var decoded = try JSONDecoder().decode(GameState.self, from: data)
        XCTAssertEqual(decoded.version, 5)
        XCTAssertEqual(decoded.levelReached, 1)
        XCTAssertFalse(decoded.hasGenerator(.garden), "reading a save hands out nothing")
        let news = decoded.catchUp(now: Date(timeIntervalSinceReferenceDate: 800_000_000))
        XCTAssertEqual(news.milestones.levels, [2])
        XCTAssertEqual(news.milestones.unlocked, [], "the Warehouse was owned already, so it is not news")
        XCTAssertEqual(news.milestones.landed.map(\.chain), [.garden])
        XCTAssertTrue(decoded.catchUp(now: Date(timeIntervalSinceReferenceDate: 800_000_000)).isEmpty, "once")
    }

    func testTheLevelReachedRoundTrips() throws {
        var game = gameAtLevel2()
        game.levelReached = 2
        let data = try JSONEncoder().encode(game)
        XCTAssertEqual(try JSONDecoder().decode(GameState.self, from: data), game)
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(object["levelReached"] as? Int, 2)
        XCTAssertEqual(object["version"] as? Int, 5)
    }

    func testASavedLevelOutsideTheLevelsIsHeldInRange() throws {
        for (saved, read) in [(0, 1), (-5, 1), (3, 3), (99, 3)] {
            let data = try json(of: gameAtLevel2()) { $0["levelReached"] = saved }
            XCTAssertEqual(try JSONDecoder().decode(GameState.self, from: data).levelReached, read, "saved \(saved)")
        }
    }
```

In `Packages/MergevaleCore/Tests/MergevaleCoreTests/GameStateTownTests.swift`, replace:

```swift
        XCTAssertEqual(GameState.currentVersion, 4)
```

with:

```swift
        XCTAssertEqual(GameState.currentVersion, 5)
```

- [ ] **Step 7: Run the core tests and see them fail.** They do not compile: `GameState` has no `levelReached`, `MilestoneNews` has no `levels`.

- [ ] **Step 8: Report levels and land the Flower basket.**

In `Packages/MergevaleCore/Sources/MergevaleCore/GameState+Milestones.swift`, replace:

```swift
/// What reaching a milestone just did (spec 2B sections 4.1 and 4.4), for the banner.
public struct MilestoneNews: Equatable, Sendable {
    /// Generators that arrived and found a cell, in landing order.
```

with:

```swift
/// What reaching a milestone just did (spec 2B sections 4.1 and 4.4, phase 3 spec section 5.3), for the banner.
public struct MilestoneNews: Equatable, Sendable {
    /// Town levels just reached, lowest first. Two when one catch-up crosses both.
    public var levels: [Int] = []
    /// Generators that arrived and found a cell, in landing order.
```

In `Packages/MergevaleCore/Sources/MergevaleCore/GameState+Milestones.swift`, replace:

```swift
    public var isEmpty: Bool { landed.isEmpty && waiting.isEmpty && unlocked.isEmpty }
```

with:

```swift
    public var isEmpty: Bool { levels.isEmpty && landed.isEmpty && waiting.isEmpty && unlocked.isEmpty }
```

In `Packages/MergevaleCore/Sources/MergevaleCore/GameState+Milestones.swift`, replace:

```swift
    /// Hands out what the town has earned so far: the Flour sack once a cottage is finished, and each blueprint whose
    /// cottage goal is reached. Safe to call any time; a milestone already reached does nothing. Called at the end of
    /// every `catchUp(now:)`.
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
```

with:

```swift
    /// Hands out what the town has earned so far: each town level reached since the last call (phase 3 spec section 5.3),
    /// the Flour sack once a cottage is finished, the Flower basket at level 2, and each blueprint whose cottage goal is
    /// reached. Safe to call any time; a milestone already reached does nothing. Called at the end of every
    /// `catchUp(now:)`.
    @discardableResult
    public mutating func reachMilestones() -> MilestoneNews {
        var news = MilestoneNews()
        let level = townLevel.level
        if level > levelReached {
            news.levels = Array((levelReached + 1)...level)
            levelReached = level
        }
        if finishedCottages >= 1 {
            arrive(.bakery, news: &news)
        }
        if level >= Economy.flowerBasketLevel {
            arrive(.garden, news: &news)
        }
```

In `Packages/MergevaleCore/Sources/MergevaleCore/GameState+Milestones.swift`, replace:

```swift
            ownedBlueprints.insert(kind)
            news.unlocked.append(kind)
        }
        return news
    }
}
```

with:

```swift
            ownedBlueprints.insert(kind)
            news.unlocked.append(kind)
        }
        return news
    }

    /// Sends the generator of `chain` to the board the first time: it lands in the empty cell nearest the Clay pit's start,
    /// or waits for a free cell, as the Flour sack always has.
    private mutating func arrive(_ chain: ChainID, news: inout MilestoneNews) {
        guard !hasGenerator(chain) else { return }
        pendingGenerators.append(chain)
        news.landed += landPendingGenerators()
        if !news.landed.contains(where: { $0.chain == chain }) {
            news.waiting.append(chain)
        }
    }
}
```

- [ ] **Step 9: Save the level reached; version 5.**

In `Packages/MergevaleCore/Sources/MergevaleCore/GameState.swift`, replace:

```swift
    /// blueprints, shop). 4 is phase 3A (build timers).
    public static let currentVersion = 4
```

with:

```swift
    /// blueprints, shop), 4 was phase 3A (build timers). 5 is phase 3B (town levels and the daily gift).
    public static let currentVersion = 5
```

In `Packages/MergevaleCore/Sources/MergevaleCore/GameState.swift`, replace:

```swift
    public var shop: ShopLedger

    public init(
```

with:

```swift
    public var shop: ShopLedger
    /// The highest town level whose news was given (phase 3 spec sections 5.3 and 6). The level itself is worked out from
    /// the town (`townLevel`); this only remembers what the player was told, so each level's news comes once.
    public var levelReached: Int

    public init(
```

In `Packages/MergevaleCore/Sources/MergevaleCore/GameState.swift`, replace:

```swift
        shop: ShopLedger = ShopLedger()
    ) {
```

with:

```swift
        shop: ShopLedger = ShopLedger(),
        levelReached: Int = 1
    ) {
```

In `Packages/MergevaleCore/Sources/MergevaleCore/GameState.swift`, replace:

```swift
        self.shop = shop
    }
```

with:

```swift
        self.shop = shop
        self.levelReached = levelReached
    }
```

In `Packages/MergevaleCore/Sources/MergevaleCore/GameState.swift`, replace:

```swift
        case version, board, discovered, town, storage, coins, pendingGenerators, ownedBlueprints, shop
    }
```

with:

```swift
        case version, board, discovered, town, storage, coins, pendingGenerators, ownedBlueprints, shop, levelReached
    }
```

In `Packages/MergevaleCore/Sources/MergevaleCore/GameState.swift`, replace:

```swift
    /// with its board and discovered pieces unchanged, a new town, and the Clay pit added to the board. Milestones (the
    /// Flour sack, the Warehouse blueprint) are not handed out here: the app runs `catchUp(now:)` after reading a save and
    /// shows what it finds.
```

with:

```swift
    /// with its board and discovered pieces unchanged, a new town, and the Clay pit added to the board. A save before
    /// version 5 has no `levelReached` and reads it as 1, so a town that already has the points hears its level news once,
    /// from the first catch-up. A saved level outside 1 to the top level is held in range. Milestones (the Flour sack, the
    /// Flower basket, levels, blueprints) are not handed out here: the app runs `catchUp(now:)` after reading a save and
    /// shows what it finds.
```

In `Packages/MergevaleCore/Sources/MergevaleCore/GameState.swift`, replace:

```swift
        shop = try container.decodeIfPresent(ShopLedger.self, forKey: .shop) ?? ShopLedger()
```

with:

```swift
        shop = try container.decodeIfPresent(ShopLedger.self, forKey: .shop) ?? ShopLedger()
        let savedLevel = try container.decodeIfPresent(Int.self, forKey: .levelReached) ?? 1
        levelReached = min(max(savedLevel, 1), TownLevel.topLevel)
```

In `Packages/MergevaleCore/Sources/MergevaleCore/GameState.swift`, replace:

```swift
        try container.encode(shop, forKey: .shop)
```

with:

```swift
        try container.encode(shop, forKey: .shop)
        try container.encode(levelReached, forKey: .levelReached)
```

- [ ] **Step 10: Run the core tests.** All pass (210 tests). Do not commit yet: the app's banners now gain the Flower basket without the level.

- [ ] **Step 11: Write the failing app tests for the level sentence.**

In `AppTests/GameModelBuildTests.swift`, replace:

```swift
        g.ownedBlueprints = [.warehouse]  // already owned, so no milestone sentence follows
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        addBlueprint(.cottage, at: Coord(0, 0), partsIn: 4, to: &g)
        let model = try makeModel(g)
        clock.now = clock.now.addingTimeInterval(86_400)
        model.catchUp()
        XCTAssertEqual(model.notice?.text, "2 buildings finished!")
```

with:

```swift
        g.ownedBlueprints = [.warehouse]  // already owned, so only the level and the Flower basket follow
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        addBlueprint(.cottage, at: Coord(0, 0), partsIn: 4, to: &g)
        let model = try makeModel(g)
        clock.now = clock.now.addingTimeInterval(86_400)
        model.catchUp()
        XCTAssertEqual(model.notice?.text, "2 buildings finished! Town level 2! The Flower basket has arrived.")
```

In `AppTests/GameModelBuildTests.swift`, replace:

```swift
        XCTAssertEqual(model.notice?.text, "3 buildings finished!")
```

with:

```swift
        XCTAssertEqual(model.notice?.text, "3 buildings finished! Town level 2! The Flower basket has arrived.")
```

In `AppTests/GameModelBuildTests.swift`, replace:

```swift
        // Two cottages one after the other make three finished cottages, which frees the Warehouse blueprint. That news is
        // given once, so the banner for the part that goes in next carries it.
```

with:

```swift
        // Two cottages one after the other make three finished cottages: town level 2, which frees the Warehouse blueprint
        // and brings the Flower basket. That news is given once, so the banner for the part that goes in next carries it.
```

In `AppTests/GameModelBuildTests.swift`, replace:

```swift
            "2 buildings finished! The Warehouse blueprint is free to build. The cottage is being built. Ready in 15 min."
```

with:

```swift
            "2 buildings finished! Town level 2! The Warehouse blueprint is free to build. The Flower basket has arrived. The cottage is being built. Ready in 15 min."
```

In `AppTests/GameModelBuildTests.swift`, replace:

```swift
        XCTAssertEqual(model.notice?.text, "2 buildings finished! The Warehouse blueprint is free to build.")
```

with:

```swift
        XCTAssertEqual(
            model.notice?.text,
            "2 buildings finished! Town level 2! The Warehouse blueprint is free to build. The Flower basket has arrived."
        )
```

In `AppTests/GameModelBuildTests.swift`, replace:

```swift
        XCTAssertEqual(model.notice?.text, "The Warehouse blueprint is free to build. The Flour sack has arrived.")
```

with:

```swift
        XCTAssertEqual(
            model.notice?.text,
            "Town level 2! The Warehouse blueprint is free to build. The Flour sack has arrived. The Flower basket has arrived."
        )
```

In `AppTests/GameModelBuildTests.swift`, add before the last closing brace:

```swift

    // MARK: Saves from 3A

    func testAVersion4SaveTellsItsTownLevelOnce() throws {
        // Three finished cottages with their milestones handed out in 3A: the Flour sack is on the board and the Warehouse
        // is owned, but 3A had no levels.
        var g = GameState.newGame()
        for (i, origin) in [Coord(0, 0), Coord(2, 0), Coord(4, 0)].enumerated() {
            var b = Building(id: i + 1, kind: .cottage, origin: origin)
            b.parts = parts(.cottage)
            b.isFinished = true
            b.earningSince = clock.now
            g.town.buildings.append(b)
        }
        g.town.nextBuildingID = 4
        g.board[Coord(2, 7)] = .generator(Generator(chain: .bakery))
        g.ownedBlueprints = [.warehouse]
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(g)) as? [String: Any])
        object["version"] = 4
        object["levelReached"] = nil
        try JSONSerialization.data(withJSONObject: object).write(to: saveURL)
        let clock = self.clock
        let first = GameModel(saveURL: saveURL, clock: { clock.now })
        XCTAssertEqual(first.notice?.text, "Town level 2! The Flower basket has arrived.", "the Warehouse is owned already")
        XCTAssertEqual(try saved().version, 5)
        XCTAssertEqual(try saved().levelReached, 2)
        let second = GameModel(saveURL: saveURL, clock: { clock.now })
        XCTAssertNil(second.notice, "told once")
    }
```

In `AppTests/GameModelBakeryTests.swift`, replace:

```swift
        XCTAssertEqual(model.notice?.text, "Cottage finished! The Warehouse blueprint is free to build.")
```

with:

```swift
        XCTAssertEqual(
            model.notice?.text,
            "Cottage finished! Town level 2! The Warehouse blueprint is free to build. The Flower basket has arrived."
        )
```

- [ ] **Step 12: Run the app tests and see them fail.** The banners have no "Town level 2!".

- [ ] **Step 13: Tell the level first.**

In `App/Model/GameModel.swift`, replace:

```swift
    /// What to tell the player about milestones just reached, nil when nothing happened (phase 3 spec section 5.3): the
    /// blueprints that are free now, then the generators that arrived. A generator that waits for a cell is announced
    /// when it lands.
    private func milestoneText(_ news: MilestoneNews) -> String? {
        let free = news.unlocked.map { "The \(Catalog.building($0).name) blueprint is free to build." }
        let arrived = news.landed.map { "The \(Catalog.generator($0.chain).name) has arrived." }
        let sentences = free + arrived
        return sentences.isEmpty ? nil : sentences.joined(separator: " ")
    }
```

with:

```swift
    /// What to tell the player about milestones just reached, nil when nothing happened (phase 3 spec section 5.3): each
    /// town level reached, then the blueprints that are free now, then the generators that arrived, as in "Town level 2!
    /// The Warehouse blueprint is free to build. The Flower basket has arrived." A generator that waits for a cell is
    /// announced when it lands.
    private func milestoneText(_ news: MilestoneNews) -> String? {
        let levels = news.levels.map { "Town level \($0)!" }
        let free = news.unlocked.map { "The \(Catalog.building($0).name) blueprint is free to build." }
        let arrived = news.landed.map { "The \(Catalog.generator($0.chain).name) has arrived." }
        let sentences = levels + free + arrived
        return sentences.isEmpty ? nil : sentences.joined(separator: " ")
    }
```

- [ ] **Step 14: Run both test suites.** All pass (core 210, app 176).

- [ ] **Step 15: Commit** `Core and app: each town level is news once, the Flower basket arrives at level 2, saves are version 5`.

---

## Task 4: Blueprints earned by level, and the Build menu for three blueprints

**Files:**
- Modify: `Packages/MergevaleCore/Sources/MergevaleCore/Buildings.swift`, `Economy.swift`, `GameState+Blueprints.swift`, `GameState+Milestones.swift`
- Modify: `App/Model/BuildingSpec+Offer.swift`, `App/Views/TownToolRow.swift`, `App/Model/GameModel.swift`
- Test: `Packages/MergevaleCore/Tests/MergevaleCoreTests/BlueprintTests.swift`; `AppTests/GameModelBakeryTests.swift`, `AppTests/ViewTextTests.swift`
- Create: `AppTests/GameModelGardenTests.swift`

Spec 5.4. The Warehouse is free at level 2 or 120 coins sooner (from level 1); the Town Hall is free at level 3 or 300 coins from level 2. At level 1 the menu shows the Town Hall line with no buy button. Core and app change together because the shape of `BlueprintStatus.toGet` and the new `BlueprintBuyResult.notYet` break `TownToolRow`, `BuildingSpec.unlockText` and `GameModel.buyBlueprint`.

Existing tests that change (only these):
- `BlueprintTests.testTheBuildMenuOffersTheCottageAndTheWarehouse`: renamed `testTheBuildMenuOffersTheCottageTheWarehouseAndTheTownHall`; the menu lists three kinds and the Warehouse's unlock is by level.
- `BlueprintTests.testTheWarehouseGoalAndPriceComeFromEconomy`: the goal is `Economy.warehouseLevel`, since `warehouseCottageGoal` goes.
- `BlueprintTests.testBlueprintStatus` and `BlueprintTests.testTheThirdCottageMakesTheWarehouseFree`: `.toGet` carries `levelNeeded`, `buyableFromLevel` and `level` instead of the cottage counts.
- `GameModelBakeryTests.testTheLockedBlueprintLineSaysTheGoalAndThePrice`: the line says the level (the spec 5.4 texts).

- [ ] **Step 1: Write the failing core tests.**

In `Packages/MergevaleCore/Tests/MergevaleCoreTests/BlueprintTests.swift`, replace:

```swift
    func testTheBuildMenuOffersTheCottageAndTheWarehouse() {
        XCTAssertEqual(Catalog.blueprintKinds, [.cottage, .warehouse])
        XCTAssertNil(Catalog.unlock(.cottage))
        XCTAssertEqual(Catalog.unlock(.warehouse), BlueprintUnlock(cottagesNeeded: 3, price: 120))
```

with:

```swift
    func testTheBuildMenuOffersTheCottageTheWarehouseAndTheTownHall() {
        XCTAssertEqual(Catalog.blueprintKinds, [.cottage, .warehouse, .townhall])
        XCTAssertNil(Catalog.unlock(.cottage))
        XCTAssertEqual(Catalog.unlock(.warehouse), BlueprintUnlock(levelNeeded: 2, price: 120, buyableFromLevel: 1))
```

In `Packages/MergevaleCore/Tests/MergevaleCoreTests/BlueprintTests.swift`, replace:

```swift
        XCTAssertEqual(Economy.warehouseCottageGoal, 3)
        XCTAssertEqual(Economy.warehouseBlueprintPrice, 120)
        XCTAssertEqual(Catalog.unlock(.warehouse), BlueprintUnlock(cottagesNeeded: Economy.warehouseCottageGoal, price: Economy.warehouseBlueprintPrice))
```

with:

```swift
        XCTAssertEqual(Economy.warehouseLevel, 2)
        XCTAssertEqual(Economy.warehouseBlueprintPrice, 120)
        XCTAssertEqual(Catalog.unlock(.warehouse), BlueprintUnlock(levelNeeded: Economy.warehouseLevel, price: Economy.warehouseBlueprintPrice, buyableFromLevel: 1))
```

In `Packages/MergevaleCore/Tests/MergevaleCoreTests/BlueprintTests.swift`, replace:

```swift
        XCTAssertEqual(g.blueprintStatus(.warehouse), .toGet(price: 120, cottagesNeeded: 3, cottagesFinished: 0))
```

with:

```swift
        XCTAssertEqual(g.blueprintStatus(.warehouse), .toGet(price: 120, levelNeeded: 2, buyableFromLevel: 1, level: 1))
```

In `Packages/MergevaleCore/Tests/MergevaleCoreTests/BlueprintTests.swift`, replace:

```swift
        XCTAssertEqual(g.blueprintStatus(.warehouse), .toGet(price: 120, cottagesNeeded: 3, cottagesFinished: 2))
```

with:

```swift
        XCTAssertEqual(g.blueprintStatus(.warehouse), .toGet(price: 120, levelNeeded: 2, buyableFromLevel: 1, level: 1))
```

In `Packages/MergevaleCore/Tests/MergevaleCoreTests/BlueprintTests.swift`, add before the last closing brace:

```swift

    // MARK: Unlocks by town level (phase 3B)

    /// `count` finished cottages along the top rows, ids from 1.
    func cottages(_ count: Int) -> [Building] {
        (0..<count).map { i in
            var b = Building(id: i + 1, kind: .cottage, origin: Coord((i % 4) * 2, (i / 4) * 2))
            b.parts = Catalog.building(.cottage).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
            b.isFinished = true
            b.earningSince = start
            return b
        }
    }

    /// A new game with `count` finished cottages, its milestones handed out.
    func game(cottages count: Int) -> GameState {
        var g = GameState.newGame()
        g.town.buildings = cottages(count)
        g.town.nextBuildingID = count + 1
        g.catchUp(now: start)
        return g
    }

    func testTheTownHallIsFreeAtLevel3OrBoughtFromLevel2() {
        XCTAssertEqual(Catalog.unlock(.townhall), BlueprintUnlock(levelNeeded: 3, price: 300, buyableFromLevel: 2))
        XCTAssertNil(Catalog.unlock(.parkbed), "a Park bed is never a blueprint")
        XCTAssertFalse(Catalog.blueprintKinds.contains(.parkbed))
    }

    func testTheBlueprintStatusCarriesTheLevelsTheMenuNeeds() {
        let level1 = game(cottages: 0)
        XCTAssertEqual(level1.blueprintStatus(.townhall), .toGet(price: 300, levelNeeded: 3, buyableFromLevel: 2, level: 1))
        let level2 = game(cottages: 3)
        XCTAssertEqual(level2.blueprintStatus(.warehouse), .ready, "free at level 2")
        XCTAssertEqual(level2.blueprintStatus(.townhall), .toGet(price: 300, levelNeeded: 3, buyableFromLevel: 2, level: 2))
    }

    func testTheTownHallCannotBeBoughtAtLevel1() {
        var g = game(cottages: 0)
        g.coins = 1_000
        XCTAssertEqual(g.buyBlueprint(.townhall), .notYet(fromLevel: 2))
        XCTAssertEqual(g.coins, 1_000)
        XCTAssertFalse(g.owns(.townhall))
        XCTAssertEqual(g.placeBlueprint(.townhall, at: Coord(0, 4)), .notOwned)
    }

    func testTheTownHallIsBoughtFromLevel2() {
        var g = game(cottages: 3)
        g.coins = 299
        XCTAssertEqual(g.buyBlueprint(.townhall), .notEnoughCoins(price: 300))
        g.coins = 300
        XCTAssertEqual(g.buyBlueprint(.townhall), .bought)
        XCTAssertEqual(g.coins, 0)
        XCTAssertTrue(g.owns(.townhall))
        XCTAssertEqual(g.placeBlueprint(.townhall, at: Coord(0, 4)), .placed(id: 4))
        XCTAssertEqual(g.blueprintStatus(.townhall), .alreadyInTown)
        XCTAssertEqual(g.placeBlueprint(.townhall, at: Coord(4, 4)), .alreadyInTown, "one per town")
    }

    func testTheWarehouseCanStillBeBoughtAtLevel1() {
        var g = game(cottages: 0)
        g.coins = 120
        XCTAssertEqual(g.buyBlueprint(.warehouse), .bought)
    }

    func testLevel3MakesTheTownHallFreeAndABoughtOneIsNotNewsAgain() {
        var free = game(cottages: 7)  // 14 points: level 2
        XCTAssertFalse(free.owns(.townhall))
        free.town.buildings = cottages(8)  // the eighth is finished too
        free.town.nextBuildingID = 9
        let news = free.catchUp(now: start)
        XCTAssertEqual(news.milestones.levels, [3])
        XCTAssertEqual(news.milestones.unlocked, [.townhall])

        var bought = game(cottages: 7)
        bought.coins = 300
        XCTAssertEqual(bought.buyBlueprint(.townhall), .bought)
        bought.town.buildings = cottages(8)
        bought.town.nextBuildingID = 9
        let later = bought.catchUp(now: start)
        XCTAssertEqual(later.milestones.levels, [3], "the level is still news")
        XCTAssertEqual(later.milestones.unlocked, [], "but the blueprint is owned already")
    }

    func testCrossingBothLevelsFreesBothBlueprints() {
        var g = GameState.newGame()
        g.town.buildings = cottages(8)
        g.town.nextBuildingID = 9
        let news = g.catchUp(now: start)
        XCTAssertEqual(news.milestones.levels, [2, 3])
        XCTAssertEqual(news.milestones.unlocked, [.warehouse, .townhall])
    }
```

- [ ] **Step 2: Run the core tests and see them fail.** They do not compile: `BlueprintUnlock` has no `levelNeeded`, `BlueprintStatus.toGet` has other labels, `BlueprintBuyResult` has no `notYet`.

- [ ] **Step 3: Unlocks by level in the catalog.**

In `Packages/MergevaleCore/Sources/MergevaleCore/Buildings.swift`, replace:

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

with:

```swift
/// How a blueprint that is not there from the start is earned (phase 3 spec section 5.4): free once the town reaches
/// level `levelNeeded`, or bought sooner for `price` coins from level `buyableFromLevel`.
public struct BlueprintUnlock: Hashable, Sendable {
    public let levelNeeded: Int
    public let price: Int
    public let buyableFromLevel: Int

    public init(levelNeeded: Int, price: Int, buyableFromLevel: Int) {
        self.levelNeeded = levelNeeded
        self.price = price
        self.buyableFromLevel = buyableFromLevel
    }
}
```

In `Packages/MergevaleCore/Sources/MergevaleCore/Buildings.swift`, replace:

```swift
    /// The blueprints the Build menu can offer, in menu order. The oven is never a blueprint: its piece goes straight
    /// onto the town.
    public static let blueprintKinds: [BuildingKind] = [.cottage, .warehouse]

    /// The goal and price of a blueprint that must be earned, nil for one there from the start (the cottage).
    public static func unlock(_ kind: BuildingKind) -> BlueprintUnlock? {
        kind == .warehouse
            ? BlueprintUnlock(cottagesNeeded: Economy.warehouseCottageGoal, price: Economy.warehouseBlueprintPrice)
            : nil
    }
```

with:

```swift
    /// The blueprints the Build menu can offer, in menu order. The oven and the Park bed are never blueprints: their
    /// pieces go straight onto the town.
    public static let blueprintKinds: [BuildingKind] = [.cottage, .warehouse, .townhall]

    /// The level and price of a blueprint that must be earned, nil for one there from the start (the cottage) and for a
    /// kind that is not a blueprint.
    public static func unlock(_ kind: BuildingKind) -> BlueprintUnlock? {
        switch kind {
        case .warehouse:
            return BlueprintUnlock(levelNeeded: Economy.warehouseLevel, price: Economy.warehouseBlueprintPrice, buyableFromLevel: 1)
        case .townhall:
            return BlueprintUnlock(
                levelNeeded: Economy.townHallLevel,
                price: Economy.townHallBlueprintPrice,
                buyableFromLevel: Economy.townHallBuyableFromLevel
            )
        case .cottage, .oven, .parkbed:
            return nil
        }
    }
```

In `Packages/MergevaleCore/Sources/MergevaleCore/Economy.swift`, replace:

```swift
    /// Coins that buy the Warehouse blueprint before its goal is reached.
    public static let warehouseBlueprintPrice = 120
    /// Finished cottages that make the Warehouse blueprint free.
    public static let warehouseCottageGoal = 3
```

with:

```swift
    /// Coins that buy the Warehouse blueprint before its level is reached.
    public static let warehouseBlueprintPrice = 120
```

- [ ] **Step 4: The Build menu's status, buying, and freeing by level.**

In `Packages/MergevaleCore/Sources/MergevaleCore/GameState+Blueprints.swift`, replace:

```swift
    /// Not owned yet: free at `cottagesNeeded` finished cottages, or `price` coins now.
    case toGet(price: Int, cottagesNeeded: Int, cottagesFinished: Int)
    /// A one-per-town building that is already in the town, as a blueprint or finished.
    case alreadyInTown
    /// The kind is not a blueprint at all (the oven): it has no place in the Build menu.
    case notABlueprint
}
```

with:

```swift
    /// Not owned yet: free at town level `levelNeeded`, or `price` coins from level `buyableFromLevel`. `level` is the
    /// town's level now, so the menu offers the buy only when `level >= buyableFromLevel`.
    case toGet(price: Int, levelNeeded: Int, buyableFromLevel: Int, level: Int)
    /// A one-per-town building that is already in the town, as a blueprint or finished.
    case alreadyInTown
    /// The kind is not a blueprint at all (the oven, the Park bed): it has no place in the Build menu.
    case notABlueprint
}
```

In `Packages/MergevaleCore/Sources/MergevaleCore/GameState+Blueprints.swift`, replace:

```swift
    case notEnoughCoins(price: Int)
}
```

with:

```swift
    case notEnoughCoins(price: Int)
    /// The town is below the level from which it can be bought (the Town Hall before level 2). Nothing changed.
    case notYet(fromLevel: Int)
}
```

In `Packages/MergevaleCore/Sources/MergevaleCore/GameState+Blueprints.swift`, replace:

```swift
        return .toGet(price: unlock.price, cottagesNeeded: unlock.cottagesNeeded, cottagesFinished: finishedCottages)
    }

    /// Buys blueprint `kind` for its price. It stays owned for good.
    public mutating func buyBlueprint(_ kind: BuildingKind) -> BlueprintBuyResult {
        guard !owns(kind), let unlock = Catalog.unlock(kind) else { return .alreadyOwned }
        guard coins >= unlock.price else { return .notEnoughCoins(price: unlock.price) }
```

with:

```swift
        return .toGet(
            price: unlock.price, levelNeeded: unlock.levelNeeded, buyableFromLevel: unlock.buyableFromLevel, level: townLevel.level
        )
    }

    /// Buys blueprint `kind` for its price, once the town has reached the level it can be bought from. It stays owned for
    /// good.
    public mutating func buyBlueprint(_ kind: BuildingKind) -> BlueprintBuyResult {
        guard !owns(kind), let unlock = Catalog.unlock(kind) else { return .alreadyOwned }
        guard townLevel.level >= unlock.buyableFromLevel else { return .notYet(fromLevel: unlock.buyableFromLevel) }
        guard coins >= unlock.price else { return .notEnoughCoins(price: unlock.price) }
```

In `Packages/MergevaleCore/Sources/MergevaleCore/GameState+Milestones.swift`, replace:

```swift
    /// the Flour sack once a cottage is finished, the Flower basket at level 2, and each blueprint whose cottage goal is
    /// reached. Safe to call any time; a milestone already reached does nothing. Called at the end of every
    /// `catchUp(now:)`.
```

with:

```swift
    /// the Flour sack once a cottage is finished, the Flower basket at level 2, and each blueprint whose level is reached
    /// (the Warehouse at 2, the Town Hall at 3). Safe to call any time; a milestone already reached does nothing. Called at
    /// the end of every `catchUp(now:)`.
```

In `Packages/MergevaleCore/Sources/MergevaleCore/GameState+Milestones.swift`, replace:

```swift
            guard let unlock = Catalog.unlock(kind), !ownedBlueprints.contains(kind),
                  finishedCottages >= unlock.cottagesNeeded else { continue }
```

with:

```swift
            guard let unlock = Catalog.unlock(kind), !ownedBlueprints.contains(kind), level >= unlock.levelNeeded else {
                continue
            }
```

- [ ] **Step 5: Run the core tests.** All pass (217 tests).

- [ ] **Step 6: Write the failing app tests.**

In `AppTests/GameModelBakeryTests.swift`, replace:

```swift
        XCTAssertEqual(
            Catalog.building(.warehouse).unlockText(price: 120, cottagesNeeded: 3, cottagesFinished: 1),
            "Warehouse: free once 3 cottages are finished (1 of 3 so far), or buy it now for 120 coins."
        )
        XCTAssertEqual(
            Catalog.building(.warehouse).unlockText(price: 120, cottagesNeeded: 1, cottagesFinished: 0),
            "Warehouse: free once 1 cottage is finished (0 of 1 so far), or buy it now for 120 coins."
        )
```

with:

```swift
        XCTAssertEqual(
            Catalog.building(.warehouse).unlockText(price: 120, levelNeeded: 2, buyableFromLevel: 1, level: 1),
            "Warehouse: free at town level 2 (you are level 1), or buy it now for 120 coins."
        )
        XCTAssertEqual(
            Catalog.building(.townhall).unlockText(price: 300, levelNeeded: 3, buyableFromLevel: 2, level: 1),
            "Town Hall: free at town level 3 (you are level 1). It can be bought from level 2."
        )
        XCTAssertEqual(
            Catalog.building(.townhall).unlockText(price: 300, levelNeeded: 3, buyableFromLevel: 2, level: 2),
            "Town Hall: free at town level 3 (you are level 2), or buy it now for 300 coins."
        )
```

In `AppTests/ViewTextTests.swift`, replace:

```swift
    // MARK: Tool row
```

with:

```swift
    /// A new game with `cottages` finished cottages and `parkBeds` Park beds placed as decor, its milestones handed out.
    private func town(cottages: Int, parkBeds: Int = 0) -> GameState {
        var g = GameState.newGame()
        for i in 0..<cottages {
            var b = Building(id: i + 1, kind: .cottage, origin: Coord((i % 4) * 2, (i / 4) * 2))
            b.parts = Catalog.building(.cottage).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
            b.isFinished = true
            g.town.buildings.append(b)
        }
        for j in 0..<parkBeds {
            var bed = Building(id: cottages + j + 1, kind: .parkbed, origin: Coord(7, 9 - j))
            bed.parts = [Item(chain: .garden, tier: 6)]
            bed.isFinished = true
            g.town.buildings.append(bed)
        }
        g.town.nextBuildingID = cottages + parkBeds + 1
        g.catchUp(now: Date(timeIntervalSince1970: 3_000_000))
        return g
    }

    func testAtLevel1TheMenuOffersTheCottageAndTheWarehouseAndSaysWhenTheTownHallCanBeBought() {
        let g = town(cottages: 0)
        XCTAssertEqual(
            TownToolRow.menuButtons(in: g).map(\.title),
            ["Cottage, 2 by 2", "Buy Warehouse blueprint, 120 coins"],
            "no Town Hall button below level 2"
        )
        XCTAssertEqual(TownToolRow.menuMessage(in: g), [
            "Cottage, 2 by 2: needs 2 Timber walls, 1 Stone foundation, 1 Roof",
            "Warehouse: free at town level 2 (you are level 1), or buy it now for 120 coins.",
            "Town Hall: free at town level 3 (you are level 1). It can be bought from level 2.",
        ].joined(separator: "\n"))
    }

    func testAtLevel2TheMenuOffersToBuyTheTownHall() {
        let g = town(cottages: 3)
        XCTAssertEqual(
            TownToolRow.menuButtons(in: g),
            [
                TownToolRow.MenuButton(title: "Cottage, 2 by 2", kind: .cottage, buys: false),
                TownToolRow.MenuButton(title: "Warehouse, 3 by 2", kind: .warehouse, buys: false),
                TownToolRow.MenuButton(title: "Buy Town Hall blueprint, 300 coins", kind: .townhall, buys: true),
            ]
        )
        XCTAssertEqual(TownToolRow.menuMessage(in: g), [
            "Cottage, 2 by 2: needs 2 Timber walls, 1 Stone foundation, 1 Roof",
            "Warehouse, 3 by 2: needs 4 Timber walls, 2 Stone foundations, 1 Roof",
            "Town Hall: free at town level 3 (you are level 2), or buy it now for 300 coins.",
        ].joined(separator: "\n"))
    }

    func testAtLevel3TheMenuOffersAllThreeBlueprints() {
        let g = town(cottages: 8)
        XCTAssertEqual(
            TownToolRow.menuButtons(in: g).map(\.title),
            ["Cottage, 2 by 2", "Warehouse, 3 by 2", "Town Hall, 3 by 3"]
        )
        XCTAssertTrue(
            TownToolRow.menuMessage(in: g).hasSuffix("Town Hall, 3 by 3: needs 4 Timber walls, 3 Stone foundations, 2 Roofs, 1 Park bed")
        )
    }

    // MARK: Tool row
```

Create `AppTests/GameModelGardenTests.swift` (the helpers serve Tasks 5, 6 and 8 too):

```swift
import MergevaleCore
import XCTest
@testable import Mergevale

/// Phase 3B through the model: the Town Hall blueprint, its second builder and its daily gift, and where a Park bed goes.
@MainActor
final class GameModelGardenTests: XCTestCase {
    private var folder: URL!
    private final class Clock {
        var now = Date(timeIntervalSince1970: 3_000_000)
    }
    private let clock = Clock()
    private let parkBed = Item(chain: .garden, tier: 6)
    /// Where the tests put the Town Hall: 3 by 3 from (0,4), clear of the cottages and the road.
    private let hallTile = Coord(0, 4)

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: folder)
    }

    // MARK: Helpers

    private var saveURL: URL { folder.appendingPathComponent("save.json") }

    /// Days start at midnight in GMT+14, as in `GameModelBakeryTests`: the clock's 3,000,000 seconds is 07:20 on 5 Feb
    /// 1970 there, and the next midnight is at 3,060,000.
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 14 * 3600) ?? .gmt
        return calendar
    }

    private func makeModel(_ state: GameState) throws -> GameModel {
        try JSONEncoder().encode(state).write(to: saveURL)
        let clock = self.clock
        return GameModel(saveURL: saveURL, clock: { clock.now }, calendar: calendar)
    }

    private func saved() throws -> GameState {
        try JSONDecoder().decode(GameState.self, from: Data(contentsOf: saveURL))
    }

    private func parts(_ kind: BuildingKind) -> [Item] {
        Catalog.building(kind).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
    }

    private func finished(_ kind: BuildingKind, id: Int, at origin: Coord) -> Building {
        var b = Building(id: id, kind: kind, origin: origin)
        b.parts = parts(kind)
        b.isFinished = true
        b.earningSince = clock.now
        return b
    }

    /// A new game with `cottages` finished cottages along the top rows (ids from 1), its milestones handed out, so a model
    /// made from it opens with no banner; then `storage` goes into storage.
    private func town(cottages: Int, storage: [Item] = []) -> GameState {
        var g = GameState.newGame()
        for i in 0..<cottages {
            g.town.buildings.append(finished(.cottage, id: i + 1, at: Coord((i % 4) * 2, (i / 4) * 2)))
        }
        g.town.nextBuildingID = cottages + 1
        g.catchUp(now: clock.now)
        g.storage = storage
        return g
    }

    /// Puts a blueprint of `kind` at `origin` and fills it through the core, leaving out the parts in `missing`. Storage is
    /// kept as it was. Returns the blueprint's id.
    @discardableResult
    private func addBlueprint(_ kind: BuildingKind, at origin: Coord, missing: [Item] = [], to g: inout GameState) -> Int {
        let kept = g.storage
        g.ownedBlueprints.insert(kind)
        guard case .placed(let id) = g.placeBlueprint(kind, at: origin) else {
            XCTFail("the \(kind) blueprint did not fit")
            return 0
        }
        var partsIn = parts(kind)
        for item in missing {
            partsIn.remove(at: partsIn.firstIndex(of: item)!)
        }
        g.storage = partsIn
        while !g.storage.isEmpty {
            _ = g.addPart(fromStorage: 0, now: clock.now)
        }
        g.storage = kept
        return id
    }

    /// A level 2 town (3 cottages) with a finished Town Hall at (0,4).
    private func townWithFinishedHall() -> (GameState, Int) {
        var g = town(cottages: 3)
        let id = g.town.nextBuildingID
        g.town.buildings.append(finished(.townhall, id: id, at: hallTile))
        g.town.nextBuildingID += 1
        return (g, id)
    }

    // MARK: Level 3 and the Town Hall blueprint

    func testLevel3FreesTheTownHallBlueprint() throws {
        var g = town(cottages: 7)  // 14 points: level 2
        addBlueprint(.cottage, at: Coord(6, 2), to: &g)  // the eighth, ready in 15 minutes
        let model = try makeModel(g)
        XCTAssertNil(model.notice)
        clock.now = clock.now.addingTimeInterval(901)
        model.catchUp()
        XCTAssertEqual(model.notice?.text, "Cottage finished! Town level 3! The Town Hall blueprint is free to build.")
        XCTAssertTrue(try saved().owns(.townhall))
    }

    func testTheTownHallCannotBeBoughtAtLevel1() throws {
        var g = town(cottages: 1)
        g.coins = 1_000
        let model = try makeModel(g)
        model.buyBlueprint(.townhall)
        XCTAssertEqual(model.state.coins, 1_000)
        XCTAssertFalse(model.state.owns(.townhall))
        XCTAssertEqual(model.townMode, .idle)
    }
}
```

- [ ] **Step 7: Run the app tests and see them fail.** They do not compile: `TownToolRow` still matches `.toGet` with three values, `unlockText` has the old labels, and `TownToolRow.menuButtons`, `menuMessage(in:)` and `MenuButton` do not exist.

- [ ] **Step 8: The menu line by level.**

In `App/Model/BuildingSpec+Offer.swift`, replace:

```swift
    /// The Build menu message line for a blueprint that is not owned yet, for example "Warehouse: free once 3 cottages
    /// are finished (1 of 3 so far), or buy it now for 120 coins."
    func unlockText(price: Int, cottagesNeeded: Int, cottagesFinished: Int) -> String {
        let goal = cottagesNeeded == 1 ? "1 cottage is" : "\(cottagesNeeded) cottages are"
        return "\(name): free once \(goal) finished (\(cottagesFinished) of \(cottagesNeeded) so far), or buy it now for \(price) coins."
    }
```

with:

```swift
    /// The Build menu message line for a blueprint that is not owned yet (phase 3 spec section 5.4), for example
    /// "Warehouse: free at town level 2 (you are level 1), or buy it now for 120 coins." Below the level it can be bought
    /// from it says when instead: "Town Hall: free at town level 3 (you are level 1). It can be bought from level 2."
    func unlockText(price: Int, levelNeeded: Int, buyableFromLevel: Int, level: Int) -> String {
        let free = "\(name): free at town level \(levelNeeded) (you are level \(level))"
        return level >= buyableFromLevel
            ? "\(free), or buy it now for \(price) coins."
            : "\(free). It can be bought from level \(buyableFromLevel)."
    }
```

- [ ] **Step 9: The Build menu's buttons and message, worked out where a test can read them.**

In `App/Views/TownToolRow.swift`, replace:

```swift
        .confirmationDialog("Build", isPresented: $choosingBuilding, titleVisibility: .visible) {
            ForEach(Catalog.blueprintKinds, id: \.self) { kind in
                // A blueprint already in the town gives no entry.
                switch model.state.blueprintStatus(kind) {
                case .ready:
                    Button(Catalog.building(kind).offerTitle) { model.startPlacing(kind) }
                case .toGet(let price, _, _):
                    Button(Catalog.building(kind).buyTitle(price: price)) { model.buyBlueprint(kind) }
                case .alreadyInTown, .notABlueprint:
                    EmptyView()
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(menuMessage)
        }
    }

    /// The menu's message: what each blueprint ready to place needs, and how to get each one that is not owned yet.
    private var menuMessage: String {
        Catalog.blueprintKinds.compactMap { kind in
            let spec = Catalog.building(kind)
            switch model.state.blueprintStatus(kind) {
            case .ready:
                return spec.offerText
            case .toGet(let price, let cottagesNeeded, let cottagesFinished):
                return spec.unlockText(price: price, cottagesNeeded: cottagesNeeded, cottagesFinished: cottagesFinished)
            case .alreadyInTown, .notABlueprint:
                return nil
            }
        }.joined(separator: "\n")
    }
```

with:

```swift
        .confirmationDialog("Build", isPresented: $choosingBuilding, titleVisibility: .visible) {
            ForEach(Self.menuButtons(in: model.state), id: \.kind) { button in
                Button(button.title) {
                    if button.buys { model.buyBlueprint(button.kind) } else { model.startPlacing(button.kind) }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(Self.menuMessage(in: model.state))
        }
    }

    /// One Build menu button: its title, the blueprint, and whether tapping it buys the blueprint first.
    struct MenuButton: Equatable {
        let title: String
        let kind: BuildingKind
        let buys: Bool
    }

    /// The Build menu's buttons in menu order (phase 3 spec section 5.4): each blueprint ready to place, and each one not
    /// owned yet that the town's level lets it buy. A blueprint already in the town gives none, and so does one below the
    /// level it can be bought from (the Town Hall at level 1); the message says when it can be.
    static func menuButtons(in state: GameState) -> [MenuButton] {
        Catalog.blueprintKinds.compactMap { kind in
            let spec = Catalog.building(kind)
            switch state.blueprintStatus(kind) {
            case .ready:
                return MenuButton(title: spec.offerTitle, kind: kind, buys: false)
            case .toGet(let price, _, let buyableFromLevel, let level):
                return level >= buyableFromLevel ? MenuButton(title: spec.buyTitle(price: price), kind: kind, buys: true) : nil
            case .alreadyInTown, .notABlueprint:
                return nil
            }
        }
    }

    /// The menu's message: what each blueprint ready to place needs, and how to get each one that is not owned yet.
    static func menuMessage(in state: GameState) -> String {
        Catalog.blueprintKinds.compactMap { kind in
            let spec = Catalog.building(kind)
            switch state.blueprintStatus(kind) {
            case .ready:
                return spec.offerText
            case .toGet(let price, let levelNeeded, let buyableFromLevel, let level):
                return spec.unlockText(price: price, levelNeeded: levelNeeded, buyableFromLevel: buyableFromLevel, level: level)
            case .alreadyInTown, .notABlueprint:
                return nil
            }
        }.joined(separator: "\n")
    }
```

- [ ] **Step 10: The model handles a buy below the level.**

In `App/Model/GameModel.swift`, replace:

```swift
            if !ownedBefore { beginPlacing(kind) }
        }
```

with:

```swift
            if !ownedBefore { beginPlacing(kind) }
        case .notYet:
            // Below the level it can be bought from, the menu offers no button, so the screen never asks for this.
            break
        }
```

- [ ] **Step 11: Run both test suites.** All pass (core 217, app 181).

- [ ] **Step 12: Commit** `Core and app: blueprints are earned by town level; the Build menu offers the Town Hall`.

---

## Task 5: The Town Hall's second builder, its parts, and "You have a second builder."

**Files:**
- Modify: `Packages/MergevaleCore/Sources/MergevaleCore/GameState+Builds.swift`, `App/Model/GameModel.swift`
- Create: `Packages/MergevaleCore/Tests/MergevaleCoreTests/TownHallTests.swift`
- Test: `AppTests/GameModelGardenTests.swift`

Spec 5.5 and the 3A review's two-builder cases. `catchUp` already reads `builderCount` again after each finish (`cameFree` in `GameState+Builds.swift`), so making `builderCount` count a finished Town Hall gives the second builder from the moment the Town Hall finished, also inside a catch-up after the app was closed. Keep the comment "Oldest id first. While the town holds one blueprint at a time, that is also the order the last parts went in." in `catchUp`: it still holds, because the town still holds one blueprint at a time.

No existing test changes. Six of the new core tests pass before Step 3 (they pin what Task 1 already gives: the Town Hall's parts and order, a Park bed as a part, the basket's Flowers, and the save). The five that need the second builder fail. Decision 10 (the bread basket drops Flowers while the next part is the Park bed) needs no code: the basket already drops the tier 2 piece of the next part's chain, and the Park bed is the Garden chain.

- [ ] **Step 1: Write the tests.**

Create `Packages/MergevaleCore/Tests/MergevaleCoreTests/TownHallTests.swift`:

```swift
import XCTest
@testable import MergevaleCore

final class TownHallTests: XCTestCase {
    let t0 = Date(timeIntervalSinceReferenceDate: 800_000_000)
    let wall = Item(chain: .lumber, tier: 6)
    let foundation = Item(chain: .stone, tier: 6)
    let roof = Item(chain: .roofing, tier: 6)
    let parkBed = Item(chain: .garden, tier: 6)

    func parts(_ kind: BuildingKind) -> [Item] {
        Catalog.building(kind).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
    }

    /// A building of `kind` at `origin` with every part in. Finished when `finished`; otherwise waiting for a builder.
    func building(_ kind: BuildingKind, id: Int, at origin: Coord, finished: Bool = false) -> Building {
        var b = Building(id: id, kind: kind, origin: origin)
        b.parts = parts(kind)
        b.isFinished = finished
        if finished { b.earningSince = t0 }
        return b
    }

    /// A town with a finished cottage at (1,8) (so later cottages take their full time), the Flour sack handed out, and
    /// `extra` buildings after it, ids from 2.
    func game(_ extra: [Building] = []) -> GameState {
        var g = GameState()
        g.town.buildings = [building(.cottage, id: 1, at: Coord(1, 8), finished: true)] + extra
        g.town.nextBuildingID = (g.town.buildings.map(\.id).max() ?? 0) + 1
        g.ownedBlueprints = [.warehouse, .townhall]
        return g
    }

    // MARK: The second builder

    func testAFinishedTownHallGivesASecondBuilder() {
        XCTAssertEqual(game().builderCount, 1)
        XCTAssertEqual(game([building(.townhall, id: 2, at: Coord(0, 0))]).builderCount, 1, "waiting for a builder")
        XCTAssertEqual(game([building(.townhall, id: 2, at: Coord(0, 0), finished: true)]).builderCount, 2)
    }

    func testTheTownHallTakesFourHours() {
        var g = game([building(.townhall, id: 2, at: Coord(0, 0))])
        g.catchUp(now: t0)
        XCTAssertEqual(g.town.building(id: 2)?.buildState, .beingBuilt(endsAt: t0.addingTimeInterval(14_400)))
    }

    func testBuildingsWaitingForTheTownHallStartTogetherTheMomentItFinishes() {
        var g = game([building(.townhall, id: 2, at: Coord(0, 0))])
        g.catchUp(now: t0)
        g.town.buildings += [building(.cottage, id: 3, at: Coord(4, 0)), building(.cottage, id: 4, at: Coord(4, 2))]
        g.town.nextBuildingID = 5
        let hallEnds = t0.addingTimeInterval(14_400)
        XCTAssertEqual(g.catchUp(now: hallEnds.addingTimeInterval(-1)).finished, [])
        XCTAssertEqual(g.town.building(id: 3)?.buildState, .waitingForBuilder)
        XCTAssertEqual(g.town.building(id: 4)?.buildState, .waitingForBuilder)

        // The app was closed: the Town Hall finished at hallEnds, its builder and the new one both started then.
        let news = g.catchUp(now: hallEnds.addingTimeInterval(60))
        XCTAssertEqual(news.finished, [2])
        XCTAssertEqual(g.builderCount, 2)
        XCTAssertEqual(g.town.building(id: 3)?.buildState, .beingBuilt(endsAt: hallEnds.addingTimeInterval(900)))
        XCTAssertEqual(g.town.building(id: 4)?.buildState, .beingBuilt(endsAt: hallEnds.addingTimeInterval(900)),
                       "the second builder starts at the Town Hall's finish, not when the app noticed")
    }

    func testATownHallFinishingWhileClosedLetsTwoBuildsFinishInTheSameCatchUp() {
        var g = game([building(.townhall, id: 2, at: Coord(0, 0))])
        g.catchUp(now: t0)
        g.town.buildings += [building(.cottage, id: 3, at: Coord(4, 0)), building(.cottage, id: 4, at: Coord(4, 2))]
        g.town.nextBuildingID = 5
        let hallEnds = t0.addingTimeInterval(14_400)
        let news = g.catchUp(now: hallEnds.addingTimeInterval(1000))
        XCTAssertEqual(news.finished, [2, 3, 4], "both cottages end at hallEnds + 900; equal ends go by id")
        XCTAssertEqual(g.town.building(id: 3)?.earningSince, hallEnds.addingTimeInterval(900))
        XCTAssertEqual(g.town.building(id: 4)?.earningSince, hallEnds.addingTimeInterval(900))
    }

    func testWithTwoBuildersTheShorterBuildFinishesFirstWhateverItsId() {
        var g = game([building(.townhall, id: 2, at: Coord(0, 0), finished: true)])
        g.town.buildings += [building(.warehouse, id: 3, at: Coord(4, 0)), building(.cottage, id: 4, at: Coord(4, 3))]
        g.town.nextBuildingID = 5
        g.catchUp(now: t0)
        XCTAssertEqual(g.buildersBusy, 2, "both start at once")
        XCTAssertEqual(g.catchUp(now: t0.addingTimeInterval(7200)).finished, [4, 3], "the cottage (15 min) before the Warehouse (1 h)")
    }

    func testTwoBuildersFreedAtTheSameMomentStartTwoWaitingBuildings() {
        var g = game([building(.townhall, id: 2, at: Coord(0, 0), finished: true)])
        g.town.buildings += [building(.cottage, id: 3, at: Coord(4, 0)), building(.cottage, id: 4, at: Coord(6, 0))]
        g.town.nextBuildingID = 5
        g.catchUp(now: t0)
        g.town.buildings += [building(.cottage, id: 5, at: Coord(4, 2)), building(.cottage, id: 6, at: Coord(6, 2))]
        g.town.nextBuildingID = 7
        g.catchUp(now: t0.addingTimeInterval(60))
        XCTAssertEqual(g.town.building(id: 5)?.buildState, .waitingForBuilder)
        let news = g.catchUp(now: t0.addingTimeInterval(901))
        XCTAssertEqual(news.finished, [3, 4])
        XCTAssertEqual(g.town.building(id: 5)?.buildState, .beingBuilt(endsAt: t0.addingTimeInterval(1800)))
        XCTAssertEqual(g.town.building(id: 6)?.buildState, .beingBuilt(endsAt: t0.addingTimeInterval(1800)))
    }

    // MARK: Parts

    func testTheTownHallsNextPartsAreWallsFoundationsRoofsThenTheParkBed() {
        var g = game()
        g.storage = parts(.townhall)
        guard case .placed(let id) = g.placeBlueprint(.townhall, at: Coord(0, 0)) else { return XCTFail() }
        var order: [Item] = []
        while let next = g.nextNeededPart {
            order.append(next)
            guard let index = g.storage.firstIndex(of: next) else { return XCTFail("\(next) is not in storage") }
            if case .allPartsIn(let doneID, _) = g.addPart(fromStorage: index, now: t0) { XCTAssertEqual(doneID, id) }
        }
        XCTAssertEqual(order, [wall, wall, wall, wall, foundation, foundation, foundation, roof, roof, parkBed])
        XCTAssertEqual(g.town.building(id: id)?.buildState, .beingBuilt(endsAt: t0.addingTimeInterval(14_400)))
    }

    func testAParkBedGoesIntoTheTownHallAsAPartOnce() {
        var g = game()
        g.storage = [parkBed, parkBed]
        _ = g.placeBlueprint(.townhall, at: Coord(0, 0))
        XCTAssertEqual(g.addPart(fromStorage: 0, now: t0), .added(parkBed), "parts go in any order")
        XCTAssertEqual(g.addPart(fromStorage: 0, now: t0), .notNeeded(parkBed), "the Town Hall has all its Park beds")
        XCTAssertEqual(g.storage, [parkBed])
    }

    func testACottageOrWarehouseBlueprintTakesNoParkBed() {
        for kind in [BuildingKind.cottage, .warehouse] {
            var g = game()
            g.storage = [parkBed]
            _ = g.placeBlueprint(kind, at: Coord(0, 0))
            XCTAssertEqual(g.addPart(fromStorage: 0, now: t0), .notNeeded(parkBed), "\(kind)")
            XCTAssertEqual(Catalog.building(kind).needed(parkBed), 0, "\(kind) never uses one")
        }
    }

    func testABreadBasketDropsFlowersWhileTheTownHallNeedsItsParkBed() {
        var g = game()
        g.storage = parts(.townhall).filter { $0 != parkBed }
        _ = g.placeBlueprint(.townhall, at: Coord(0, 0))
        while !g.storage.isEmpty { _ = g.addPart(fromStorage: 0, now: t0) }
        XCTAssertEqual(g.nextNeededPart, parkBed)
        g.board[Coord(0, 0)] = .basket(Basket())
        var rng = SeededRNG(seed: 1)
        XCTAssertEqual(g.tap(Coord(0, 0), rng: &rng), .spawned(at: Coord(1, 0), item: Item(chain: .garden, tier: 2)))
    }

    func testAFinishedTownHallMakesNothingAndReadsBackFromASave() throws {
        var g = game([building(.townhall, id: 2, at: Coord(0, 0), finished: true)])
        XCTAssertEqual(g.collect(from: 2, now: t0.addingTimeInterval(86_400)), .nothingToCollect)
        let decoded = try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(g))
        XCTAssertEqual(decoded, g)
    }
}
```

In `AppTests/GameModelGardenTests.swift`, replace:

```swift
        XCTAssertFalse(model.state.owns(.townhall))
        XCTAssertEqual(model.townMode, .idle)
    }
}
```

with:

```swift
        XCTAssertFalse(model.state.owns(.townhall))
        XCTAssertEqual(model.townMode, .idle)
    }

    // MARK: The Town Hall

    func testTheTownHallFinishingSaysThereIsASecondBuilder() throws {
        var g = town(cottages: 3)
        addBlueprint(.townhall, at: hallTile, to: &g)  // all parts in: 4 hours
        let model = try makeModel(g)
        XCTAssertEqual(model.state.builderCount, 1)
        clock.now = clock.now.addingTimeInterval(4 * 3600 + 1)
        model.catchUp()
        XCTAssertEqual(model.notice?.text, "Town Hall finished! You have a second builder.")
        XCTAssertEqual(model.state.builderCount, 2)
    }

    func testTheSceneIsTheMeadowWhileTheTownHallNeedsItsParkBed() throws {
        var g = town(cottages: 3)
        addBlueprint(.townhall, at: hallTile, missing: [parkBed], to: &g)
        let model = try makeModel(g)
        XCTAssertEqual(model.state.nextNeededPart, parkBed)
        XCTAssertEqual(model.scene, .meadow)
    }
}
```

- [ ] **Step 2: Run the core tests and see them fail.** 5 tests fail: `testAFinishedTownHallGivesASecondBuilder`, `testBuildingsWaitingForTheTownHallStartTogetherTheMomentItFinishes`, `testATownHallFinishingWhileClosedLetsTwoBuildsFinishInTheSameCatchUp`, `testWithTwoBuildersTheShorterBuildFinishesFirstWhateverItsId`, `testTwoBuildersFreedAtTheSameMomentStartTwoWaitingBuildings`, because `builderCount` is always 1.

- [ ] **Step 3: Count the Town Hall's builder.**

In `Packages/MergevaleCore/Sources/MergevaleCore/GameState+Builds.swift`, replace:

```swift
    /// How many buildings can be built at the same time. The Town Hall adds one in 3B.
    public var builderCount: Int { Economy.startingBuilders }
```

with:

```swift
    /// How many buildings can be built at the same time: one, and one more once the Town Hall is finished (phase 3 spec
    /// section 5.5). `catchUp(now:)` reads it again after each finish, so the second builder starts work at the moment the
    /// Town Hall finished, even when the app was closed then.
    public var builderCount: Int {
        let hasTownHall = town.buildings.contains { $0.kind == .townhall && $0.isFinished }
        return Economy.startingBuilders + (hasTownHall ? Economy.townHallBuilders : 0)
    }
```

In `Packages/MergevaleCore/Sources/MergevaleCore/Economy.swift`, replace:

```swift
    /// Builders a town has from the start (phase 3 spec section 3). The Town Hall adds one in 3B.
```

with:

```swift
    /// Builders a town has from the start (phase 3 spec section 3). A finished Town Hall adds `townHallBuilders`.
```

- [ ] **Step 4: Run the core tests.** All pass (228 tests).

- [ ] **Step 5: Run the app tests and see them fail.** `testTheTownHallFinishingSaysThereIsASecondBuilder` reads "Town Hall finished!" without the second sentence. (`testTheSceneIsTheMeadowWhileTheTownHallNeedsItsParkBed` passes already: Task 1 made the scene follow the Park bed.)

- [ ] **Step 6: Say so in the banner.**

In `App/Model/GameModel.swift`, replace:

```swift
        if kinds.contains(.warehouse) {
            text += " Storage holds \(state.storageCapacity)."
        }
        return text
```

with:

```swift
        if kinds.contains(.warehouse) {
            text += " Storage holds \(state.storageCapacity)."
        }
        if kinds.contains(.townhall) {
            text += " You have a second builder."
        }
        return text
```

- [ ] **Step 7: Run both test suites.** All pass (core 228, app 183).

- [ ] **Step 8: Commit** `Core and app: a finished Town Hall gives a second builder`.

---

## Task 6: A Park bed placed as decor, and where a stored Park bed goes

**Files:**
- Modify: `Packages/MergevaleCore/Sources/MergevaleCore/Buildings.swift`, `GameState+Town.swift`
- Modify: `App/Model/GameModel.swift`, `App/Model/TownMode.swift`, `App/Views/TownView.swift`
- Create: `Packages/MergevaleCore/Tests/MergevaleCoreTests/ParkBedTests.swift`
- Test: `AppTests/GameModelGardenTests.swift`

Spec 5.2 and 5.3. The oven's path (`Catalog.producerBuilding`, `placeProducer`, `TownMode.producer`) now also carries the Park bed; the names stay, their doc comments say both. The core places a Park bed finished on one tile (it needs no road and makes nothing). The app decides by the tile: a Park bed on a blueprint goes in as a part or is refused; anywhere else it is placed as decor. Placing one can reach a town level, so `placeProducer` hands out milestones and returns them in a new `.decorPlaced` case.

No existing test changes. `testTheOvenStillPlacesAsBefore` pins that the oven still returns `.placed`.

- [ ] **Step 1: Write the failing core tests.**

Create `Packages/MergevaleCore/Tests/MergevaleCoreTests/ParkBedTests.swift`:

```swift
import XCTest
@testable import MergevaleCore

final class ParkBedTests: XCTestCase {
    let t0 = Date(timeIntervalSinceReferenceDate: 800_000_000)
    let parkBed = Item(chain: .garden, tier: 6)

    func finishedCottage(id: Int, at origin: Coord) -> Building {
        var b = Building(id: id, kind: .cottage, origin: origin)
        b.parts = Catalog.building(.cottage).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        b.isFinished = true
        b.earningSince = t0
        return b
    }

    /// A new game with the Flour sack on the board, `cottages` finished cottages along the top rows, its milestones
    /// handed out, and `parkBeds` Park beds in storage.
    func game(cottages: Int, parkBeds: Int = 1) -> GameState {
        var g = GameState.newGame()
        g.board[Coord(2, 7)] = .generator(Generator(chain: .bakery))
        for i in 0..<cottages {
            g.town.buildings.append(finishedCottage(id: i + 1, at: Coord((i % 4) * 2, (i / 4) * 2)))
        }
        g.town.nextBuildingID = cottages + 1
        g.catchUp(now: t0)
        g.storage = Array(repeating: parkBed, count: parkBeds)
        return g
    }

    func testTheParkBedPieceBecomesAParkBedOnTheTown() {
        XCTAssertEqual(Catalog.producerBuilding(for: parkBed), .parkbed)
        XCTAssertNil(Catalog.producerBuilding(for: Item(chain: .garden, tier: 5)), "below the top tier")
        XCTAssertEqual(Catalog.producerBuilding(for: Item(chain: .bakery, tier: 6)), .oven, "the oven is unchanged")
        XCTAssertNil(Catalog.producerBuilding(for: Item(chain: .lumber, tier: 6)), "a part goes into a blueprint")
    }

    func testAParkBedPlacedAsDecorIsFinishedAndRaisesCharm() {
        var g = game(cottages: 3)  // 6 points: level 2, told already
        XCTAssertEqual(g.townLevel.charm, 0)
        guard case .decorPlaced(let id, let news) = g.placeProducer(fromStorage: 0, at: Coord(7, 8), now: t0) else {
            return XCTFail("not placed")
        }
        XCTAssertTrue(news.isEmpty, "11 points is still level 2")
        XCTAssertEqual(g.storage, [])
        let bed = g.town.building(id: id)
        XCTAssertEqual(bed?.kind, .parkbed)
        XCTAssertEqual(bed?.origin, Coord(7, 8))
        XCTAssertEqual(bed?.isFinished, true)
        XCTAssertEqual(bed?.parts, [parkBed])
        XCTAssertEqual(g.townLevel.charm, 5)
        XCTAssertEqual(g.townLevel.points, 11)
    }

    func testAParkBedThatReachesALevelBringsTheLevelNews() {
        var g = game(cottages: 6)  // 12 points: level 2
        guard case .decorPlaced(_, let news) = g.placeProducer(fromStorage: 0, at: Coord(7, 8), now: t0) else {
            return XCTFail("not placed")
        }
        XCTAssertEqual(news.levels, [3], "17 points")
        XCTAssertEqual(news.unlocked, [.townhall])
        XCTAssertEqual(g.levelReached, 3)
        XCTAssertTrue(g.catchUp(now: t0).isEmpty, "told once")
    }

    func testAnyNumberOfParkBedsFitOneTileEach() {
        var g = game(cottages: 3, parkBeds: 3)
        for (n, tile) in [Coord(7, 8), Coord(7, 9), Coord(6, 9)].enumerated() {
            guard case .decorPlaced = g.placeProducer(fromStorage: 0, at: tile, now: t0) else { return XCTFail("bed \(n)") }
        }
        XCTAssertEqual(g.townLevel.charm, 15)
        XCTAssertEqual(g.town.buildings.filter { $0.kind == .parkbed }.count, 3)
    }

    func testAParkBedDoesNotGoOnARoadABuildingOrOffTheGrid() {
        var g = game(cottages: 3)
        XCTAssertEqual(g.placeProducer(fromStorage: 0, at: Coord(3, 8), now: t0), .doesNotFit, "road")
        XCTAssertEqual(g.placeProducer(fromStorage: 0, at: Coord(1, 1), now: t0), .doesNotFit, "a cottage")
        XCTAssertEqual(g.placeProducer(fromStorage: 0, at: Coord(8, 0), now: t0), .doesNotFit, "off the grid")
        XCTAssertEqual(g.storage, [parkBed], "nothing changed")
    }

    func testAParkBedMakesNothingAndMovingItKeepsItsCharm() {
        var g = game(cottages: 3)
        guard case .decorPlaced(let id, _) = g.placeProducer(fromStorage: 0, at: Coord(7, 8), now: t0) else {
            return XCTFail("not placed")
        }
        XCTAssertEqual(g.amountWaiting(in: id, now: t0.addingTimeInterval(86_400)), 0)
        XCTAssertEqual(g.collect(from: id, now: t0.addingTimeInterval(86_400)), .nothingToCollect)
        XCTAssertEqual(g.moveBuilding(id, to: Coord(0, 9), now: t0), .moved)
        XCTAssertEqual(g.townLevel.charm, 5)
    }

    func testTheOvenStillPlacesAsBefore() {
        var g = game(cottages: 1, parkBeds: 0)
        g.storage = [Item(chain: .bakery, tier: 6)]
        XCTAssertEqual(g.placeProducer(fromStorage: 0, at: Coord(7, 8), now: t0), .placed(id: 2))
    }

    func testADecorParkBedReadsBackFromASave() throws {
        var g = game(cottages: 3)
        _ = g.placeProducer(fromStorage: 0, at: Coord(7, 8), now: t0)
        XCTAssertEqual(try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(g)), g)
    }
}
```

- [ ] **Step 2: Run the core tests and see them fail.** They do not compile: `PlaceProducerResult` has no `decorPlaced`.

- [ ] **Step 3: The Park bed piece becomes a Park bed on the town.**

In `Packages/MergevaleCore/Sources/MergevaleCore/Buildings.swift`, replace:

```swift
    /// The building a producer piece becomes when it is put on the town: the top tier piece of a producer chain, by its
    /// chain. Nil for a building part or a piece below the top tier.
    public static func producerBuilding(for item: Item) -> BuildingKind? {
        guard item.isTopTier, chain(item.chain).townPieceKind == .producer else { return nil }
        switch item.chain {
        case .bakery: return .oven
        case .lumber, .stone, .roofing, .garden: return nil
        }
    }
```

with:

```swift
    /// The building a top tier piece becomes when it is put straight onto the town: the Bakery oven becomes the oven, a
    /// Park bed becomes a Park bed (decor). Nil for a building part or a piece below the top tier.
    public static func producerBuilding(for item: Item) -> BuildingKind? {
        guard item.isTopTier, chain(item.chain).townPieceKind != .buildingPart else { return nil }
        switch item.chain {
        case .bakery: return .oven
        case .garden: return .parkbed
        case .lumber, .stone, .roofing: return nil
        }
    }
```

- [ ] **Step 4: Placing a Park bed hands out milestones.**

In `Packages/MergevaleCore/Sources/MergevaleCore/GameState+Town.swift`, replace:

```swift
/// What putting a producer piece (the Bakery oven) on the town did (spec 2B section 4.2).
public enum PlaceProducerResult: Equatable, Sendable {
    case placed(id: Int)
```

with:

```swift
/// What putting a piece straight onto the town did: the Bakery oven (spec 2B section 4.2) or a Park bed as decor (phase 3
/// spec section 5.2).
public enum PlaceProducerResult: Equatable, Sendable {
    /// The oven is on the town.
    case placed(id: Int)
    /// A Park bed is on the town as decor. Its Charm can reach a town level: `news` is what that handed out (empty when
    /// it reached none).
    case decorPlaced(id: Int, news: MilestoneNews)
```

In `Packages/MergevaleCore/Sources/MergevaleCore/GameState+Town.swift`, replace:

```swift
    /// Puts the producer piece at storage `index` on the town with its top left corner on `origin`. It is finished at
    /// once and starts making at `now`, with its starting amount already waiting.
```

with:

```swift
    /// Puts the oven or Park bed piece at storage `index` on the town with its top left corner on `origin`. It is finished
    /// at once; the oven starts making at `now`, with its starting amount already waiting. A Park bed raises the town's
    /// Charm, so the milestones are handed out again and come back in `.decorPlaced`.
```

In `Packages/MergevaleCore/Sources/MergevaleCore/GameState+Town.swift`, replace:

```swift
        building.bubble = building.spec.startingAmount
        building.earningSince = now
        town.buildings.append(building)
        return .placed(id: id)
    }
```

with:

```swift
        building.bubble = building.spec.startingAmount
        building.earningSince = now
        town.buildings.append(building)
        guard kind == .parkbed else { return .placed(id: id) }
        return .decorPlaced(id: id, news: reachMilestones())
    }
```

- [ ] **Step 5: Run the core tests.** All pass (236 tests).

- [ ] **Step 6: Write the failing app tests.**

In `AppTests/GameModelGardenTests.swift`, replace:

```swift
        XCTAssertEqual(model.state.nextNeededPart, parkBed)
        XCTAssertEqual(model.scene, .meadow)
    }
}
```

with:

```swift
        XCTAssertEqual(model.state.nextNeededPart, parkBed)
        XCTAssertEqual(model.scene, .meadow)
    }

    // MARK: Where a Park bed goes (spec 5.2)

    func testAParkBedTappedOntoGrassIsPlacedAsDecorWithNoBanner() throws {
        let model = try makeModel(town(cottages: 3, storage: [parkBed]))
        model.tapStorage(0)
        XCTAssertEqual(model.townMode, .producer(index: 0))
        model.tapTownTile(Coord(7, 9))
        XCTAssertNil(model.notice, "11 points is still level 2, so there is nothing to tell")
        XCTAssertEqual(model.townMode, .idle)
        XCTAssertEqual(model.state.town.building(at: Coord(7, 9))?.kind, .parkbed)
        XCTAssertEqual(model.state.townLevel.charm, 5)
        XCTAssertEqual(try saved().townLevel.charm, 5)
    }

    func testAParkBedDraggedOntoGrassIsPlacedToo() throws {
        let model = try makeModel(town(cottages: 3, storage: [parkBed]))
        model.dropPart(0, on: Coord(7, 9))
        XCTAssertEqual(model.state.town.building(at: Coord(7, 9))?.kind, .parkbed)
        XCTAssertEqual(model.state.storage, [])
    }

    func testAParkBedThatReachesALevelShowsTheLevelNews() throws {
        let model = try makeModel(town(cottages: 6, storage: [parkBed]))  // 12 points: level 2
        model.tapStorage(0)
        model.tapTownTile(Coord(7, 9))
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(model.notice?.text, "Town level 3! The Town Hall blueprint is free to build.")
    }

    func testAParkBedTappedOntoTheTownHallBlueprintGoesInAsItsLastPart() throws {
        var g = town(cottages: 3, storage: [parkBed])
        let id = addBlueprint(.townhall, at: hallTile, missing: [parkBed], to: &g)
        let model = try makeModel(g)
        model.tapStorage(0)
        model.tapTownTile(Coord(1, 5))
        XCTAssertEqual(model.notice?.text, "The Town Hall is being built. Ready in 4 h.")
        XCTAssertEqual(model.state.town.building(id: id)?.buildState, .beingBuilt(endsAt: clock.now.addingTimeInterval(14_400)))
        XCTAssertEqual(model.state.townLevel.charm, 0, "a Park bed in the Town Hall is a part, not Charm")
    }

    func testAParkBedDraggedOntoTheTownHallBlueprintGoesInToo() throws {
        var g = town(cottages: 3, storage: [parkBed])
        let id = addBlueprint(.townhall, at: hallTile, missing: [parkBed, Item(chain: .lumber, tier: 6)], to: &g)
        let model = try makeModel(g)
        model.dropPart(0, on: Coord(2, 6))
        XCTAssertEqual(model.state.town.building(id: id)?.parts.filter { $0 == parkBed }.count, 1)
        XCTAssertNil(model.notice)
    }

    func testAParkBedOnATownHallThatHasItsParkBedIsRefused() throws {
        var g = town(cottages: 3, storage: [parkBed])
        addBlueprint(.townhall, at: hallTile, missing: [Item(chain: .lumber, tier: 6)], to: &g)
        let model = try makeModel(g)
        model.tapStorage(0)
        model.tapTownTile(hallTile)
        XCTAssertEqual(model.notice?.kind, .notAllowed)
        XCTAssertEqual(model.notice?.text, "The Town Hall has all its Park beds.")
        XCTAssertEqual(model.state.storage, [parkBed])
    }

    func testAParkBedOnACottageOrWarehouseBlueprintIsRefused() throws {
        for (kind, text) in [(BuildingKind.cottage, "The cottage does not use Park beds."), (.warehouse, "The Warehouse does not use Park beds.")] {
            var g = town(cottages: 3, storage: [parkBed])
            addBlueprint(kind, at: hallTile, missing: [Item(chain: .roofing, tier: 6)], to: &g)
            let model = try makeModel(g)
            model.tapStorage(0)
            model.tapTownTile(hallTile)
            XCTAssertEqual(model.notice?.kind, .notAllowed)
            XCTAssertEqual(model.notice?.text, text)
            XCTAssertEqual(model.state.storage, [parkBed])
            XCTAssertEqual(model.townMode, .idle)
        }
    }

    func testAParkBedOnARoadOrABuildingDoesNotFit() throws {
        let model = try makeModel(town(cottages: 3, storage: [parkBed]))
        model.tapStorage(0)
        model.tapTownTile(Coord(3, 8))
        XCTAssertEqual(model.notice?.text, "The Park bed does not fit there.")
        XCTAssertEqual(model.townMode, .producer(index: 0), "the pick stays for another tile")
        model.tapTownTile(Coord(1, 1))
        XCTAssertEqual(model.notice?.text, "The Park bed does not fit there.", "a finished cottage")
        model.dropPart(0, on: Coord(-1, 2))
        XCTAssertEqual(model.notice?.text, "The Park bed does not fit there.", "off the grid")
        XCTAssertEqual(model.state.storage, [parkBed])
    }
}
```

- [ ] **Step 7: Run the app tests and see them fail.** They do not compile: the `switch` in `GameModel.putProducer` does not handle `.decorPlaced`.

- [ ] **Step 8: Route a stored Park bed by the tile.**

In `App/Model/GameModel.swift`, replace:

```swift
    /// Picks the stored piece at `index`, or drops the pick when it is already picked. A producer piece (the Bakery
    /// oven) needs no blueprint; a building part does.
```

with:

```swift
    /// Picks the stored piece at `index`, or drops the pick when it is already picked. The Bakery oven and the Park bed
    /// need no blueprint (a Park bed can still go into the Town Hall's blueprint; the tile tapped next decides); a building
    /// part does.
```

In `App/Model/GameModel.swift`, replace:

```swift
            if putProducer(index, at: c, now: now) != .doesNotFit {
```

with:

```swift
            if putPiece(index, at: c, now: now) {
```

In `App/Model/GameModel.swift`, replace:

```swift
        if state.storage.indices.contains(index), Catalog.producerBuilding(for: state.storage[index]) != nil {
            putProducer(index, at: c, now: now)
            return
        }
```

with:

```swift
        if state.storage.indices.contains(index), Catalog.producerBuilding(for: state.storage[index]) != nil {
            putPiece(index, at: c, now: now)
            return
        }
```

In `App/Model/GameModel.swift`, replace:

```swift
    /// Puts the stored producer piece at `index` on tile `c`, saving when it goes. A tile that does not fit shows the
    /// banner and changes nothing.
    @discardableResult
    private func putProducer(_ index: Int, at c: Coord, now: Date) -> PlaceProducerResult {
        let kind = state.storage.indices.contains(index) ? Catalog.producerBuilding(for: state.storage[index]) : nil
        let result = state.placeProducer(fromStorage: index, at: c, now: now)
        switch result {
        case .placed:
            save()
```

with:

```swift
    /// Puts the stored oven or Park bed at `index` on tile `c` (phase 3 spec section 5.2). A Park bed tapped onto a
    /// blueprint goes in as a part when that blueprint takes one, and is refused by one that does not ("The cottage does
    /// not use Park beds."); anywhere else it is placed as decor. The oven is always a building. False when the tile did
    /// not fit, so a tap keeps the pick for another try.
    @discardableResult
    private func putPiece(_ index: Int, at c: Coord, now: Date) -> Bool {
        if state.storage.indices.contains(index), Catalog.chain(state.storage[index].chain).townPieceKind == .decor,
           let target = state.town.building(at: c), target.buildState == .blueprint {
            let item = state.storage[index]
            if target.spec.needed(item) == 0 {
                show(.notAllowed, "The \(target.spec.nameInSentence) does not use \(item.name)s.")
            } else {
                putPart(index, now: now)
            }
            return true
        }
        return putProducer(index, at: c, now: now) != .doesNotFit
    }

    /// Puts the stored oven or Park bed at `index` on tile `c` as a building, saving when it goes. A Park bed's Charm can
    /// reach a town level; that news is the banner (a Park bed that reaches none shows no banner). A tile that does not
    /// fit shows the banner and changes nothing.
    @discardableResult
    private func putProducer(_ index: Int, at c: Coord, now: Date) -> PlaceProducerResult {
        let kind = state.storage.indices.contains(index) ? Catalog.producerBuilding(for: state.storage[index]) : nil
        let result = state.placeProducer(fromStorage: index, at: c, now: now)
        switch result {
        case .placed:
            save()
        case .decorPlaced(_, let news):
            save()
            if let text = milestoneText(news) { show(.townNews, text) }
```

(`putPart` already says "The Town Hall has all its Park beds." for a part the blueprint has all of, and "The Town Hall is being built. Ready in 4 h." for the last part, as it does for walls. A blueprint that never takes the piece is told apart first with `spec.needed(item) == 0`, because the core's `.notNeeded` means both.)

In `App/Model/TownMode.swift`, replace:

```swift
    /// A stored producer piece (the Bakery oven) is picked; tapping a tile puts it there.
```

with:

```swift
    /// A stored piece that needs no blueprint (the Bakery oven, a Park bed) is picked; tapping a tile puts it there, or a
    /// Park bed into the blueprint tapped.
```

In `App/Views/TownView.swift`, replace:

```swift
    /// A stored piece (a building part or the Bakery oven) dragged out of storage and let go at `point` (in the "town"
    /// space). A point outside the grid view does nothing; one inside it but outside the tiles asks for a tile off the
    /// grid, which the core refuses.
```

with:

```swift
    /// A stored piece (a building part, the Bakery oven or a Park bed) dragged out of storage and let go at `point` (in
    /// the "town" space). A point outside the grid view does nothing; one inside it but outside the tiles asks for a tile
    /// off the grid, which the core refuses.
```

- [ ] **Step 9: Run both test suites.** All pass (core 236, app 191).

- [ ] **Step 10: Commit** `Core and app: a Park bed goes on the town as decor or into the Town Hall`.

---

## Task 7: The Town Hall's daily gift in the core

**Files:**
- Modify: `Packages/MergevaleCore/Sources/MergevaleCore/Shop.swift`, `GameState.swift`
- Create: `Packages/MergevaleCore/Sources/MergevaleCore/GameState+Gift.swift`, `Packages/MergevaleCore/Tests/MergevaleCoreTests/GiftTests.swift`

Spec 5.5 and 6. The gift uses the shop's date key (`ShopLedger.dayNumber(of:calendar:)`, the calendar date read in the injected calendar's time zone, always Gregorian). That key is an `Int` such as 20261212, so `lastGiftDay` is saved as `Int?` (absent before the first gift), not a `String`. "Later than" is a plain comparison, so setting the clock back gives nothing. No existing test changes.

- [ ] **Step 1: Write the failing tests.**

Create `Packages/MergevaleCore/Tests/MergevaleCoreTests/GiftTests.swift`:

```swift
import XCTest
@testable import MergevaleCore

final class GiftTests: XCTestCase {
    /// The phone's calendar in a time zone 5 hours 45 minutes ahead of UTC, so a date that starts on the hour in UTC would
    /// give the wrong answer.
    let nepal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(secondsFromGMT: 5 * 3_600 + 45 * 60)!
        return c
    }()

    /// `hour`:`minute` on December `day`, 2026, on the phone's clock.
    func moment(day: Int = 12, hour: Int, minute: Int = 0) -> Date {
        nepal.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    func townHall(finished: Bool) -> Building {
        var b = Building(id: 2, kind: .townhall, origin: Coord(0, 0))
        b.parts = Catalog.building(.townhall).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        b.isFinished = finished
        return b
    }

    /// A game whose town has a Town Hall, finished when `finished`, and an otherwise empty board.
    func game(finished: Bool = true) -> GameState {
        var g = GameState()
        g.town.buildings = [townHall(finished: finished)]
        g.town.nextBuildingID = 3
        g.ownedBlueprints = [.townhall]
        return g
    }

    func testTheGiftNumbersComeFromEconomy() {
        XCTAssertEqual(Economy.giftCoins, 25)
    }

    func testOnlyAFinishedTownHallHasAGift() {
        XCTAssertFalse(GameState().giftIsReady(now: moment(hour: 9), calendar: nepal))
        XCTAssertFalse(game(finished: false).giftIsReady(now: moment(hour: 9), calendar: nepal))
        XCTAssertTrue(game().giftIsReady(now: moment(hour: 9), calendar: nepal), "the first gift is ready on the day it finishes")
        var g = game(finished: false)
        XCTAssertEqual(g.collectGift(now: moment(hour: 9), calendar: nepal), .notReady)
        XCTAssertEqual(g.coins, 0)
    }

    func testCollectingGives25CoinsAndABreadBasketNearestTheMiddle() {
        var g = game()
        g.coins = 10
        XCTAssertEqual(g.collectGift(now: moment(hour: 9), calendar: nepal), .collected(basketAt: Economy.boardMiddle))
        XCTAssertEqual(g.coins, 35)
        XCTAssertEqual(g.board[Economy.boardMiddle], .basket(Basket()))
        XCTAssertEqual(g.lastGiftDay, 20261212)
    }

    func testOneGiftPerCalendarDateOnThePhonesClock() {
        var g = game()
        _ = g.collectGift(now: moment(hour: 0, minute: 5), calendar: nepal)
        XCTAssertFalse(g.giftIsReady(now: moment(hour: 23, minute: 59), calendar: nepal), "same date")
        XCTAssertEqual(g.collectGift(now: moment(hour: 23, minute: 59), calendar: nepal), .notReady)
        XCTAssertEqual(g.coins, 25)
        XCTAssertTrue(g.giftIsReady(now: moment(day: 13, hour: 0, minute: 0), calendar: nepal), "midnight here, 18:15 UTC")
    }

    func testTheDateIsReadInThePhonesTimeZoneNotUTC() {
        var g = game()
        // 05:00 on the 13th here is 23:15 on the 12th in UTC.
        _ = g.collectGift(now: moment(day: 12, hour: 9), calendar: nepal)
        XCTAssertTrue(g.giftIsReady(now: moment(day: 13, hour: 5), calendar: nepal))
    }

    func testSettingTheClockBackGivesNoExtraGift() {
        var g = game()
        _ = g.collectGift(now: moment(day: 14, hour: 9), calendar: nepal)
        XCTAssertFalse(g.giftIsReady(now: moment(day: 13, hour: 9), calendar: nepal))
        XCTAssertEqual(g.collectGift(now: moment(day: 13, hour: 9), calendar: nepal), .notReady)
        XCTAssertEqual(g.lastGiftDay, 20261214, "the later date stays")
    }

    func testAFullBoardGivesNothingAndTheGiftStaysReady() {
        var g = game()
        for c in Board.allCoords { g.board[c] = .item(Item(chain: .lumber, tier: 1)) }
        XCTAssertEqual(g.collectGift(now: moment(hour: 9), calendar: nepal), .boardFull)
        XCTAssertEqual(g.coins, 0)
        XCTAssertNil(g.lastGiftDay)
        XCTAssertTrue(g.giftIsReady(now: moment(hour: 9), calendar: nepal))
    }

    func testCollectingCatchesUpFirstSoATownHallThatJustFinishedHasItsGift() {
        var g = game(finished: false)
        g.catchUp(now: moment(hour: 8))  // a builder starts on the Town Hall: ready at 12:00
        XCTAssertFalse(g.giftIsReady(now: moment(hour: 12, minute: 1), calendar: nepal), "the game has not caught up yet")
        XCTAssertEqual(g.collectGift(now: moment(hour: 12, minute: 1), calendar: nepal), .collected(basketAt: Economy.boardMiddle))
    }

    func testTheGiftDateIsSavedAndAnOlderSaveHasNone() throws {
        var g = game()
        _ = g.collectGift(now: moment(hour: 9), calendar: nepal)
        let data = try JSONEncoder().encode(g)
        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        XCTAssertEqual(object["lastGiftDay"] as? Int, 20261212)
        XCTAssertEqual(try JSONDecoder().decode(GameState.self, from: data), g)
        let fresh = try JSONSerialization.jsonObject(with: JSONEncoder().encode(game())) as? [String: Any]
        XCTAssertNil(fresh?["lastGiftDay"], "absent before the first gift")
    }
}
```

- [ ] **Step 2: Run the core tests and see them fail.** They do not compile: `GameState` has no `giftIsReady`, `collectGift` or `lastGiftDay`.

- [ ] **Step 3: Share the shop's date key.**

In `Packages/MergevaleCore/Sources/MergevaleCore/Shop.swift`, replace:

```swift
    /// The calendar date of `date` as read in `calendar`'s time zone, always on the Gregorian calendar.
    private static func dayNumber(of date: Date, calendar: Calendar) -> Int {
```

with:

```swift
    /// The calendar date of `date` as read in `calendar`'s time zone, always on the Gregorian calendar. The Town Hall's
    /// daily gift uses the same date key.
    static func dayNumber(of date: Date, calendar: Calendar) -> Int {
```

- [ ] **Step 4: Save the gift date.**

In `Packages/MergevaleCore/Sources/MergevaleCore/GameState.swift`, replace:

```swift
    public var levelReached: Int

    public init(
```

with:

```swift
    public var levelReached: Int
    /// The calendar date the Town Hall's gift was last collected on, as the shop's date key (20261212 for 12 December
    /// 2026). Nil before the first gift.
    public var lastGiftDay: Int?

    public init(
```

In `Packages/MergevaleCore/Sources/MergevaleCore/GameState.swift`, replace:

```swift
        levelReached: Int = 1
    ) {
```

with:

```swift
        levelReached: Int = 1,
        lastGiftDay: Int? = nil
    ) {
```

In `Packages/MergevaleCore/Sources/MergevaleCore/GameState.swift`, replace:

```swift
        self.levelReached = levelReached
    }
```

with:

```swift
        self.levelReached = levelReached
        self.lastGiftDay = lastGiftDay
    }
```

In `Packages/MergevaleCore/Sources/MergevaleCore/GameState.swift`, replace:

```swift
        case version, board, discovered, town, storage, coins, pendingGenerators, ownedBlueprints, shop, levelReached
    }
```

with:

```swift
        case version, board, discovered, town, storage, coins, pendingGenerators, ownedBlueprints, shop, levelReached
        case lastGiftDay
    }
```

In `Packages/MergevaleCore/Sources/MergevaleCore/GameState.swift`, replace:

```swift
        levelReached = min(max(savedLevel, 1), TownLevel.topLevel)
```

with:

```swift
        levelReached = min(max(savedLevel, 1), TownLevel.topLevel)
        lastGiftDay = try container.decodeIfPresent(Int.self, forKey: .lastGiftDay)
```

In `Packages/MergevaleCore/Sources/MergevaleCore/GameState.swift`, replace:

```swift
        try container.encode(levelReached, forKey: .levelReached)
```

with:

```swift
        try container.encode(levelReached, forKey: .levelReached)
        try container.encodeIfPresent(lastGiftDay, forKey: .lastGiftDay)
```

- [ ] **Step 5: The gift.**

Create `Packages/MergevaleCore/Sources/MergevaleCore/GameState+Gift.swift`:

```swift
import Foundation

/// What tapping the Town Hall's gift did (phase 3 spec section 5.5).
public enum GiftResult: Equatable, Sendable {
    /// `Economy.giftCoins` coins went to the total and one bread basket to the board at `basketAt`.
    case collected(basketAt: Coord)
    /// No finished Town Hall, or today's gift was collected already. Nothing changed.
    case notReady
    /// The board has no empty cell. Nothing was given and the gift stays ready.
    case boardFull
}

extension GameState {
    /// True when the town has a finished Town Hall and no gift was collected on today's calendar date or a later one. The
    /// first gift is ready on the day the Town Hall finishes. A clock set back to an earlier date gives no extra gift.
    /// `calendar` sets when a day starts, as for the shop.
    public func giftIsReady(now: Date, calendar: Calendar) -> Bool {
        guard town.buildings.contains(where: { $0.kind == .townhall && $0.isFinished }) else { return false }
        guard let lastGiftDay else { return true }
        return ShopLedger.dayNumber(of: now, calendar: calendar) > lastGiftDay
    }

    /// Collects today's gift: the coins, and one bread basket in the empty cell nearest the middle. On a full board
    /// nothing is given. The town catches up first, so a Town Hall that has just finished has its gift ready.
    public mutating func collectGift(now: Date, calendar: Calendar) -> GiftResult {
        catchUp(now: now)
        guard giftIsReady(now: now, calendar: calendar) else { return .notReady }
        guard let spot = board.nearestEmpty(to: Economy.boardMiddle) else { return .boardFull }
        coins += Economy.giftCoins
        board[spot] = .basket(Basket())
        lastGiftDay = ShopLedger.dayNumber(of: now, calendar: calendar)
        return .collected(basketAt: spot)
    }
}
```

- [ ] **Step 6: Run the core tests.** All pass (245 tests). The app is unchanged (191).

- [ ] **Step 7: Commit** `Core: the Town Hall's daily gift, once per calendar date`.

---

## Task 8: The gift on screen

**Files:**
- Modify: `App/Model/GameModel.swift`, `App/Views/TownGridView.swift`
- Test: `AppTests/GameModelGardenTests.swift`, `AppTests/TownGridLabelsTests.swift`

Spec 5.5. A finished Town Hall with today's gift shows a gift bubble where a cottage's coin bubble sits; tapping it (or the Town Hall, or VoiceOver's activate on the Town Hall, which does what a tap does) collects. The town grid already redraws every 30 seconds (`TimelineView(.periodic(from: .now, by: 30))` in `TownGridView.body` wraps every building and the VoiceOver tiles), so the bubble and the VoiceOver text appear within 30 seconds after midnight without a state change; Task 12 can confirm it by moving the simulator clock. No existing test changes.

- [ ] **Step 1: Write the failing tests.**

In `AppTests/GameModelGardenTests.swift`, replace:

```swift
        model.dropPart(0, on: Coord(-1, 2))
        XCTAssertEqual(model.notice?.text, "The Park bed does not fit there.", "off the grid")
        XCTAssertEqual(model.state.storage, [parkBed])
    }
}
```

with:

```swift
        model.dropPart(0, on: Coord(-1, 2))
        XCTAssertEqual(model.notice?.text, "The Park bed does not fit there.", "off the grid")
        XCTAssertEqual(model.state.storage, [parkBed])
    }

    // MARK: The daily gift (spec 5.5)

    func testAFinishedTownHallHasAGiftThatGives25CoinsAndABreadBasket() throws {
        var (g, _) = townWithFinishedHall()
        g.coins = 10
        let model = try makeModel(g)
        XCTAssertTrue(model.giftIsReady)
        model.collectGift()
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(model.notice?.text, "Gift: 25 coins and a bread basket.")
        XCTAssertEqual(model.state.coins, 35)
        XCTAssertEqual(model.state.board[Economy.boardMiddle], .basket(Basket()))
        XCTAssertFalse(model.giftIsReady)
        XCTAssertEqual(try saved().coins, 35)
        XCTAssertNotNil(try saved().lastGiftDay)
    }

    func testTappingTheTownHallCollectsTheGiftThenPicksItUp() throws {
        let (g, id) = townWithFinishedHall()
        let model = try makeModel(g)
        model.tapTownTile(Coord(1, 5))
        XCTAssertEqual(model.notice?.text, "Gift: 25 coins and a bread basket.")
        XCTAssertEqual(model.townMode, .idle)
        model.tapTownTile(Coord(1, 5))
        XCTAssertEqual(model.townMode, .building(id: id), "no gift now, so a tap picks it for moving")
    }

    func testOnAFullBoardTheGiftWaits() throws {
        var (g, _) = townWithFinishedHall()
        for c in Board.allCoords where g.board[c] == nil {
            g.board[c] = .item(Item(chain: .lumber, tier: 1))
        }
        let model = try makeModel(g)
        model.collectGift()
        XCTAssertEqual(model.notice?.kind, .boardFull)
        XCTAssertEqual(model.notice?.text, "The board is full. Make room for the gift.")
        XCTAssertEqual(model.state.coins, 0)
        XCTAssertTrue(model.giftIsReady)
    }

    func testTheNextGiftIsReadyAfterMidnightOnTheModelsCalendar() throws {
        let model = try makeModel(townWithFinishedHall().0)
        model.collectGift()
        clock.now = Date(timeIntervalSince1970: 3_060_000 - 60)
        XCTAssertFalse(model.giftIsReady, "a minute before local midnight is still today")
        clock.now = Date(timeIntervalSince1970: 3_060_000 + 60)
        XCTAssertTrue(model.giftIsReady, "a minute after local midnight is a new day")
    }
}
```

In `AppTests/TownGridLabelsTests.swift`, replace:

```swift
    func testTheTownHallReadsItsName() {
        XCTAssertEqual(label(.townhall, waiting: 0), "Town Hall, column 3, row 8")
    }
```

with:

```swift
    func testTheTownHallReadsItsName() {
        XCTAssertEqual(label(.townhall, waiting: 0), "Town Hall, column 3, row 8")
    }

    func testTheTownHallSaysWhenItsGiftIsReady() {
        XCTAssertEqual(
            TownGridView.finishedLabel(finished(.townhall), waiting: 0, needsRoad: false, place: place, giftReady: true),
            "Town Hall, gift ready to collect, column 3, row 8"
        )
    }
```

- [ ] **Step 2: Run the app tests and see them fail.** They do not compile: `GameModel` has no `giftIsReady` or `collectGift`, and `finishedLabel` has no `giftReady`.

- [ ] **Step 3: The model collects the gift.**

In `App/Model/GameModel.swift`, replace:

```swift
            if b.isFinished, collect(b.id, now: now) { return }
            townMode = .building(id: b.id)
```

with:

```swift
            if b.isFinished, collect(b.id, now: now) { return }
            if b.kind == .townhall, b.isFinished, collectGift(now: now) { return }
            townMode = .building(id: b.id)
```

In `App/Model/GameModel.swift`, replace:

```swift
    private func moveBuilding(_ id: Int, to origin: Coord, now: Date) {
```

with:

```swift
    // MARK: Gift

    /// True when the finished Town Hall has today's gift (phase 3 spec section 5.5), so it shows the gift bubble. Read from
    /// the clock without catching up, so drawing the town never changes the game.
    var giftIsReady: Bool {
        state.giftIsReady(now: clock(), calendar: calendar)
    }

    /// Collects the Town Hall's gift: 25 coins, and a bread basket on the board nearest the middle.
    func collectGift() {
        defer { catchUpText = nil }
        collectGift(now: caughtUpNow())
    }

    /// `collectGift()` at a moment the town was already brought up to. False when no gift was ready, so a tap on the Town
    /// Hall picks it for moving instead.
    @discardableResult
    private func collectGift(now: Date) -> Bool {
        switch state.collectGift(now: now, calendar: calendar) {
        case .collected:
            show(.townNews, "Gift: \(Economy.giftCoins) coins and a bread basket.")
            save()
            return true
        case .boardFull:
            show(.boardFull, "The board is full. Make room for the gift.")
            return true
        case .notReady:
            return false
        }
    }

    private func moveBuilding(_ id: Int, to origin: Coord, now: Date) {
```

- [ ] **Step 4: The gift bubble and its VoiceOver text.**

In `App/Views/TownGridView.swift`, replace:

```swift
        let compact = b.spec.width == 1
        let chip = buildChip(for: b)
        return ZStack(alignment: .bottom) {
```

with:

```swift
        let compact = b.spec.width == 1
        let chip = buildChip(for: b)
        let gift = b.kind == .townhall && b.isFinished && model.giftIsReady
        return ZStack(alignment: .bottom) {
```

In `App/Views/TownGridView.swift`, replace:

```swift
                    .onTapGesture { model.collect(b.id) }
                    // Only a tap in the idle mode collects; otherwise the tap goes to the tile under the bubble.
                    .allowsHitTesting(model.townMode == .idle)
            }
```

with:

```swift
                    .onTapGesture { model.collect(b.id) }
                    // Only a tap in the idle mode collects; otherwise the tap goes to the tile under the bubble.
                    .allowsHitTesting(model.townMode == .idle)
            }
            if gift {
                giftBubble
                    .offset(y: -side * 0.55)
                    .onTapGesture { model.collectGift() }
                    // Only a tap in the idle mode collects; otherwise the tap goes to the tile under the bubble.
                    .allowsHitTesting(model.townMode == .idle)
            }
```

In `App/Views/TownGridView.swift`, replace:

```swift
    // MARK: VoiceOver
```

with:

```swift
    /// The gift bubble on a finished Town Hall with today's gift: a gift symbol and "Gift", in the coin bubble's style.
    private var giftBubble: some View {
        HStack(spacing: 3) {
            Image(systemName: "gift.fill")
                .resizable()
                .scaledToFit()
                .foregroundStyle(Palette.newGame)
                .frame(width: 18, height: 18)
            Text("Gift")
                .font(Typeface.fixed(Typeface.bold, size: 14))
                .foregroundStyle(Palette.ink)
        }
        .fixedSize()
        .padding(.vertical, 3)
        .padding(.leading, 5)
        .padding(.trailing, 8)
        .background(Capsule().fill(.white).shadow(color: .black.opacity(0.22), radius: 3, y: 2))
        .frame(minWidth: 44, minHeight: 44)
        .contentShape(Rectangle())
    }

    // MARK: VoiceOver
```

In `App/Views/TownGridView.swift`, replace:

```swift
            return Self.finishedLabel(
                b, waiting: model.amountWaiting(in: b.id), needsRoad: model.needsRoad(b.id), place: place
            )
```

with:

```swift
            return Self.finishedLabel(
                b,
                waiting: model.amountWaiting(in: b.id),
                needsRoad: model.needsRoad(b.id),
                place: place,
                giftReady: b.kind == .townhall && model.giftIsReady
            )
```

In `App/Views/TownGridView.swift`, replace:

```swift
    /// What VoiceOver reads for a finished building: the cottage's coins, the oven's bread baskets, the Warehouse's
    /// storage, a Park bed's Charm, or the Town Hall.
    static func finishedLabel(_ b: Building, waiting: Int, needsRoad: Bool, place: String) -> String {
```

with:

```swift
    /// What VoiceOver reads for a finished building: the cottage's coins, the oven's bread baskets, the Warehouse's
    /// storage, a Park bed's Charm, or the Town Hall's gift when one is ready (`giftReady`).
    static func finishedLabel(_ b: Building, waiting: Int, needsRoad: Bool, place: String, giftReady: Bool = false) -> String {
```

In `App/Views/TownGridView.swift`, replace:

```swift
        case .townhall:
            return "\(b.spec.name), \(place)"
        }
```

with:

```swift
        case .townhall:
            return giftReady ? "\(b.spec.name), gift ready to collect, \(place)" : "\(b.spec.name), \(place)"
        }
```

- [ ] **Step 5: Run both test suites.** All pass (core 245, app 196).

- [ ] **Step 6: Commit** `App: the Town Hall's gift bubble collects the daily gift`.

---

## Task 9: Banners: three lines, time by length, and news held under a cover

**Files:**
- Modify: `App/Model/GameModel.swift`, `App/Model/Notice.swift`, `App/Views/NoticeBanner.swift`, `App/Views/TownView.swift`, `App/Views/TownToolRow.swift`, `App/Views/ContentView.swift`
- Test: `AppTests/GameModelNoticeTests.swift`, `AppTests/GameModelBuildTests.swift`

From the final 3A review. Two problems, one task:
1. A catch-up runs with no tap (a build ending while the app is open, the app coming back), so its banner can appear under the Shop sheet, the Build menu or the Start over question and time out unseen. Milestone news is told only once, so it would be lost. Now the views say when a cover opens and closes (`GameModel.setCovered(_:)`, set from each view's `isPresented` state). While covered, every catch-up (the one with no tap and the one at the start of an action) keeps its news in `heldNews`; an action's own banner stands alone. On close, the held news is told: in front of a banner an action showed under the cover (so the result is the same as with no cover, whichever order the dialog's button action and its closing run in), or alone when there is none (or it already timed out).
2. Joined banners run long (`testAMilestoneFoundBeforeAPartGoesInIsNotLost` expects 153 characters). The banner allows 3 lines instead of 2, and stays 3 seconds, plus 1 second for every full 40 characters past the first 40, at most 8 seconds.

No existing test changes.

- [ ] **Step 1: Write the failing tests.**

In `AppTests/GameModelNoticeTests.swift`, add before the last closing brace:

```swift

    // MARK: How long a notice stays

    func testALongNoticeStaysLonger() {
        func text(_ count: Int) -> String { String(repeating: "a", count: count) }
        XCTAssertEqual(GameModel.noticeSeconds(for: ""), 3)
        XCTAssertEqual(GameModel.noticeSeconds(for: text(40)), 3)
        XCTAssertEqual(GameModel.noticeSeconds(for: text(79)), 3, "a second for each full 40 past the first 40")
        XCTAssertEqual(GameModel.noticeSeconds(for: text(80)), 4)
        XCTAssertEqual(GameModel.noticeSeconds(for: text(104)), 4)
        XCTAssertEqual(GameModel.noticeSeconds(for: text(120)), 5)
        XCTAssertEqual(GameModel.noticeSeconds(for: text(239)), 7)
        XCTAssertEqual(GameModel.noticeSeconds(for: text(240)), 8)
        XCTAssertEqual(GameModel.noticeSeconds(for: text(1_000)), 8, "at most 8 seconds")
    }
```

In `AppTests/GameModelBuildTests.swift`, add before the last closing brace:

```swift

    // MARK: News under a sheet or dialog

    func testCatchUpNewsWaitsWhileASheetCoversTheScreen() throws {
        var g = gameWithFirstCottage()
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        let model = try makeModel(g)
        model.setCovered(true)
        clock.now = clock.now.addingTimeInterval(901)
        model.catchUp()
        XCTAssertNil(model.notice, "nothing shows under the cover")
        XCTAssertEqual(model.state.town.building(id: 2)?.isFinished, true, "the game moved on all the same")
        model.setCovered(false)
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(model.notice?.text, "Cottage finished!")
        let shown = model.notice
        model.setCovered(true)
        model.setCovered(false)
        XCTAssertEqual(model.notice, shown, "told once")
    }

    func testTwoCatchUpsUnderACoverAreToldTogether() throws {
        var g = gameWithFirstCottage()
        g.ownedBlueprints = [.warehouse]
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        addBlueprint(.warehouse, at: Coord(0, 0), partsIn: 7, to: &g)
        let model = try makeModel(g)
        model.setCovered(true)
        clock.now = clock.now.addingTimeInterval(901)
        model.catchUp()
        clock.now = clock.now.addingTimeInterval(3_600)
        model.catchUp()
        model.setCovered(false)
        XCTAssertEqual(model.notice?.text, "Cottage finished! Warehouse finished! Storage holds 16.")
    }

    func testNewsHeldUnderACoverJoinsTheBannerShownUnderItWhenItCloses() throws {
        var g = gameWithFirstCottage()
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        g.coins = 100
        let model = try makeModel(g)
        model.setCovered(true)
        clock.now = clock.now.addingTimeInterval(901)
        model.buyPiece(Item(chain: .stone, tier: 3))  // its catch-up finds the cottage finished
        XCTAssertEqual(model.notice?.text, "Brick went to the board.", "under the Shop the buy's banner stands alone")
        model.setCovered(false)
        XCTAssertEqual(model.notice?.text, "Cottage finished! Brick went to the board.")
        let shown = model.notice
        model.setCovered(true)
        model.setCovered(false)
        XCTAssertEqual(model.notice, shown, "told once")
    }

    func testNewsHeldUnderACoverIsToldAloneWhenTheBannerUnderItHasGone() throws {
        var g = gameWithFirstCottage()
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        g.coins = 100
        let model = try makeModel(g)
        model.setCovered(true)
        clock.now = clock.now.addingTimeInterval(901)
        model.buyPiece(Item(chain: .stone, tier: 3))
        let underCover = try XCTUnwrap(model.notice)
        model.dismissNotice(id: underCover.id)  // its time ran out under the Shop
        model.setCovered(false)
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(model.notice?.text, "Cottage finished!")
    }
```

- [ ] **Step 2: Run the app tests and see them fail.** They do not compile: `GameModel` has no `noticeSeconds(for:)` or `setCovered(_:)`.

- [ ] **Step 3: Time by length.**

In `App/Model/GameModel.swift`, replace:

```swift
    /// How long a notice stays before the board view clears it.
    static let noticeSeconds: Double = 3
```

with:

```swift
    /// How long a short notice stays before the banner clears it.
    static let noticeSeconds: Double = 3
    /// The longest a notice stays, however long its text.
    static let longestNoticeSeconds: Double = 8

    /// How long a notice with `text` stays: 3 seconds, and 1 more for every full 40 characters past the first 40, at most
    /// 8, so a long joined banner (a finish, a level and an arrival) can be read before it goes.
    static func noticeSeconds(for text: String) -> Double {
        let extra = Double(max(0, text.count - 40) / 40)
        return min(noticeSeconds + extra, longestNoticeSeconds)
    }
```

- [ ] **Step 4: Hold catch-up news under a cover.**

In `App/Model/GameModel.swift`, replace:

```swift
    @ObservationIgnored private var catchUpText: String?

```

with:

```swift
    @ObservationIgnored private var catchUpText: String?
    /// True while the Shop sheet, the Build menu or the Start over question covers the screen (the views say so through
    /// `setCovered`). Every catch-up then (one with no tap, like a build ending, and the one before an action) keeps its
    /// news in `heldNews` instead of showing it under the cover, where it would time out unseen.
    @ObservationIgnored private var isCovered = false
    /// Catch-up news found while the screen was covered, told when the cover closes.
    @ObservationIgnored private var heldNews: String?
    /// The notice showing when the cover opened, so closing can tell a banner an action showed under the cover from an
    /// older one.
    @ObservationIgnored private var noticeIDAtCover: Int?

```

In `App/Model/GameModel.swift`, replace:

```swift
        notice = nil
        townMode = .idle
        collectFlash = nil
        save()
    }
```

with:

```swift
        notice = nil
        heldNews = nil
        townMode = .idle
        collectFlash = nil
        save()
    }

    /// Called by the views when a sheet or dialog opens over the screen (`true`) and when it closes (`false`). Closing tells
    /// the catch-up news that waited meanwhile, so a finish or a level is never told only under a cover: in front of a
    /// banner an action showed under the cover (as it would have read with no cover), or alone.
    func setCovered(_ covered: Bool) {
        if covered, !isCovered {
            noticeIDAtCover = notice?.id
        }
        isCovered = covered
        guard !covered, let text = heldNews else { return }
        heldNews = nil
        if let shown = notice, shown.id != noticeIDAtCover {
            show(shown.kind, "\(text) \(shown.text)")
        } else {
            show(.townNews, text)
        }
    }
```

In `App/Model/GameModel.swift`, replace:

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

    /// Brings the town up to now before an action and hands back that same moment, so the action works on the town as it
    /// is. What the catch-up showed is kept in `catchUpText` for the action's own banner to follow. Drawing never calls
    /// this.
    @discardableResult
    private func caughtUpNow() -> Date {
        let now = clock()
        catchUpText = catchUp(at: now)
        return now
    }
```

with:

```swift
    /// Brings the town up to now (phase 3 spec section 4.3): builds that ended are finished, waiting ones start, and
    /// milestones are handed out. What happened becomes one banner; the game is saved when anything changed. While a sheet
    /// or dialog covers the screen the banner waits until it closes (see `setCovered`).
    func catchUp() {
        guard let text = catchUp(at: clock()) else { return }
        if isCovered {
            heldNews = joinedOptional(heldNews, text)
        } else {
            show(.townNews, text)
        }
    }

    /// Brings the town up to `now` and saves when anything changed. Returns what to tell the player, nil when nothing
    /// happened; the caller shows it or holds it.
    private func catchUp(at now: Date) -> String? {
        let before = state
        let news = state.catchUp(now: now)
        if state != before {
            save()
        }
        return newsText(news)
    }

    /// Brings the town up to now before an action and hands back that same moment, so the action works on the town as it
    /// is. What the catch-up found is shown at once and kept in `catchUpText` for the action's own banner to follow; under
    /// a cover it is held instead, and the action's banner stands alone until the cover closes. Drawing never calls this.
    @discardableResult
    private func caughtUpNow() -> Date {
        let now = clock()
        let text = catchUp(at: now)
        if isCovered {
            heldNews = joinedOptional(heldNews, text)
            catchUpText = nil
        } else {
            if let text {
                show(.townNews, text)
            }
            catchUpText = text
        }
        return now
    }
```

- [ ] **Step 5: The views say when they cover the screen.**

In `App/Views/TownView.swift`, replace:

```swift
        .sheet(isPresented: $showingShop) {
            ShopSheet(model: model)
                .presentationDetents([.medium, .large])
        }
    }
```

with:

```swift
        .sheet(isPresented: $showingShop) {
            ShopSheet(model: model)
                .presentationDetents([.medium, .large])
        }
        // Catch-up news that comes while the Shop covers the town waits for it to close.
        .onChange(of: showingShop) { _, open in model.setCovered(open) }
    }
```

In `App/Views/TownToolRow.swift`, replace:

```swift
        } message: {
            Text(Self.menuMessage(in: model.state))
        }
    }
```

with:

```swift
        } message: {
            Text(Self.menuMessage(in: model.state))
        }
        // Catch-up news that comes while the Build menu is open waits for it to close.
        .onChange(of: choosingBuilding) { _, open in model.setCovered(open) }
    }
```

In `App/Views/ContentView.swift`, replace:

```swift
        } message: {
            Text("This clears the board, the town, storage and coins.")
        }
    }
```

with:

```swift
        } message: {
            Text("This clears the board, the town, storage and coins.")
        }
        // Catch-up news that comes while the question is open waits for it to close.
        .onChange(of: confirmingNewGame) { _, open in model.setCovered(open) }
    }
```

- [ ] **Step 6: Three lines, and time by length.**

In `App/Views/NoticeBanner.swift`, replace:

```swift
/// The notice just above the board: a gold gradient for good news, dark for a problem. The board view keeps its space, so the
/// board does not jump. It clears itself after `GameModel.noticeSeconds`. Both screens hold one, so `RootView` posts the
/// VoiceOver announcement once for a new notice instead of each banner doing it.
```

with:

```swift
/// The notice just above the board: a gold gradient for good news, dark for a problem. The board view keeps its space, so
/// the board does not jump. It clears itself after `GameModel.noticeSeconds(for:)`, longer for a longer text. Both screens
/// hold one, so `RootView` posts the VoiceOver announcement once for a new notice instead of each banner doing it.
```

In `App/Views/NoticeBanner.swift`, replace:

```swift
    /// Two lines of bold text and their padding. The text grows with the reader's text size up to the largest standard
    /// size, where two lines still fit; past that VoiceOver and the accessibility label carry the whole text.
    static let height: CGFloat = 52
```

with:

```swift
    /// The room the board keeps for the banner: two lines of bold text and their padding. A longer banner (up to three
    /// lines, since a catch-up's news joined with a level and an arrival runs long) grows past this room, centered on it,
    /// over the top of the board for its few seconds; it takes no taps, so the board under it still works. The text grows with
    /// the reader's text size up to the largest standard size, shrinking to fit; past that VoiceOver and the
    /// accessibility label carry the whole text.
    static let height: CGFloat = 52
```

In `App/Views/NoticeBanner.swift`, replace:

```swift
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(
```

with:

```swift
        .frame(maxWidth: .infinity)
        // Its own height, so a three line banner is not squeezed into the two line room the screens keep.
        .fixedSize(horizontal: false, vertical: true)
        .animation(
```

In `App/Views/BoardView.swift`, replace:

```swift
                .frame(height: NoticeBanner.height)
                grid(side: side)
```

with:

```swift
                .frame(height: NoticeBanner.height)
                // Drawn over the grid, so a banner taller than its room (centered on it) shows over the top row instead of
                // under it. One and two line banners sit as before.
                .zIndex(1)
                grid(side: side)
```

In `App/Views/NoticeBanner.swift`, replace:

```swift
            try? await Task.sleep(for: .seconds(GameModel.noticeSeconds))
```

with:

```swift
            try? await Task.sleep(for: .seconds(GameModel.noticeSeconds(for: notice?.text ?? "")))
```

In `App/Views/NoticeBanner.swift`, replace:

```swift
            .lineLimit(2)
```

with:

```swift
            .lineLimit(3)
```

In `App/Model/Notice.swift`, replace:

```swift
/// A short note above the board after something happened. It stays for `GameModel.noticeSeconds`, or until a newer one
/// replaces it, so the next tap does not wipe it.
```

with:

```swift
/// A short note above the board after something happened. It stays for `GameModel.noticeSeconds(for:)`, or until a newer
/// one replaces it, so the next tap does not wipe it.
```

In `App/Views/TownView.swift`, replace:

```swift
/// over the top of the grid for their 3 seconds, so they never take the grid's room.
```

with:

```swift
/// over the top of the grid for their few seconds (`GameModel.noticeSeconds(for:)`), so they never take the grid's room.
```

- [ ] **Step 7: Run both test suites.** All pass (core 245, app 201).

- [ ] **Step 8: Commit** `App: banners get three lines and stay longer for long news; catch-up news waits while a sheet or dialog is open`.

---

## Task 10: The level under the Town title

**Files:**
- Modify: `App/Views/TownView.swift`
- Test: `AppTests/ViewTextTests.swift`

Spec 5.7. The words and the bar's fill are static functions, so a test reads them. Charm shows as a number only in the VoiceOver text (the spec gives no visible Charm count; points cover it). No existing test changes.

- [ ] **Step 1: Write the failing tests.**

In `AppTests/ViewTextTests.swift`, replace:

```swift
    // MARK: Tool row
```

with:

```swift
    // MARK: Level line

    func testTheLevelLineShowsTheLevelAndThePointsToTheNext() {
        let level1 = town(cottages: 0).townLevel
        XCTAssertEqual(TownView.levelText(level1), "Level 1 · 0 of 6")
        XCTAssertEqual(TownView.levelSpoken(level1), "Town level 1, 0 of 6 points to level 2. 0 residents, 0 Charm.")
        XCTAssertEqual(TownView.levelProgress(level1), 0)
        let level2 = town(cottages: 3, parkBeds: 1).townLevel
        XCTAssertEqual(TownView.levelText(level2), "Level 2 · 11 of 16")
        XCTAssertEqual(TownView.levelSpoken(level2), "Town level 2, 11 of 16 points to level 3. 6 residents, 5 Charm.")
        XCTAssertEqual(TownView.levelProgress(level2), 11.0 / 16.0)
    }

    func testAtTheTopLevelTheLineShowsTheLevelOnly() {
        let top = town(cottages: 4, parkBeds: 2).townLevel
        XCTAssertEqual(TownView.levelText(top), "Level 3")
        XCTAssertEqual(TownView.levelSpoken(top), "Town level 3, the top level. 8 residents, 10 Charm.")
        XCTAssertEqual(TownView.levelProgress(top), 1)
    }

    // MARK: Tool row
```

- [ ] **Step 2: Run the app tests and see them fail.** They do not compile: `TownView` has no `levelText`, `levelSpoken` or `levelProgress`.

- [ ] **Step 3: The level line.**

In `App/Views/TownView.swift`, replace:

```swift
        HStack(spacing: 12) {
            Text("Town")
                .font(Typeface.scaled(Typeface.extraBold, size: 31, relativeTo: .title))
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
```

with:

```swift
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Town")
                    .font(Typeface.scaled(Typeface.extraBold, size: 31, relativeTo: .title))
                    .foregroundStyle(Palette.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                levelLine
            }
```

In `App/Views/TownView.swift`, replace:

```swift
    /// A stored piece (a building part, the Bakery oven or a Park bed) dragged out of storage and let go at `point` (in
```

with:

```swift
    /// The town's level under the title (phase 3 spec section 5.7): "Level 2 · 11 of 16" over a thin bar, "Level 3" at the
    /// top. It stops growing at the largest standard text size, like the title, and may wrap to a second line there.
    private var levelLine: some View {
        let level = model.state.townLevel
        return VStack(alignment: .leading, spacing: 3) {
            Text(Self.levelText(level))
                .font(Typeface.scaled(Typeface.bold, size: 14, relativeTo: .footnote))
                .foregroundStyle(Palette.hint)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            Capsule()
                .fill(Palette.hint.opacity(0.18))
                .frame(width: 96, height: 4)
                .overlay(alignment: .leading) {
                    Capsule()
                        .fill(Palette.bannerBottom)
                        .frame(width: 96 * Self.levelProgress(level), height: 4)
                }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Self.levelSpoken(level))
    }

    /// "Level 2 · 11 of 16": the level, then the points and the points the next level needs. "Level 3" at the top level.
    static func levelText(_ level: TownLevel) -> String {
        guard let next = level.nextLevelPoints else { return "Level \(level.level)" }
        return "Level \(level.level) · \(level.points) of \(next)"
    }

    /// What VoiceOver reads for the level line: "Town level 2, 11 of 16 points to level 3. 6 residents, 5 Charm." At the
    /// top level: "Town level 3, the top level. 8 residents, 10 Charm."
    static func levelSpoken(_ level: TownLevel) -> String {
        let people = "\(level.residents) residents, \(level.charm) Charm."
        guard let next = level.nextLevelPoints else { return "Town level \(level.level), the top level. \(people)" }
        return "Town level \(level.level), \(level.points) of \(next) points to level \(level.level + 1). \(people)"
    }

    /// How full the bar is: the points as a share of the next level's points, full at the top level.
    static func levelProgress(_ level: TownLevel) -> CGFloat {
        guard let next = level.nextLevelPoints else { return 1 }
        return min(1, CGFloat(level.points) / CGFloat(next))
    }

    /// A stored piece (a building part, the Bakery oven or a Park bed) dragged out of storage and let go at `point` (in
```

(The bar is drawn: its fill is `Palette.bannerBottom`, the gold of good news, on a faint track of the hint color. If the controller's check in Task 12 finds the header's extra height pushes town tiles under 44 points at the largest text size, the fallback is to put the level text beside the title on one line and drop the bar's own row; the controller decides.)

- [ ] **Step 4: Run both test suites.** All pass (core 245, app 203).

- [ ] **Step 5: Commit** `App: the town's level and points under the Town title`.

---

## Task 11: Docs

**Files:**
- Modify: `README.md`, `docs/RELEASING.md`, this plan (a `## Status` section at the end)

No code, no test changes. The spec already says `levelReached` is saved (commit 14d96d4), so it is not edited unless the build differs from it; if it does, the controller decides the spec edit.

- [ ] **Step 1: `README.md`.**

In `README.md`, replace:

```
by one builder at a time. No energy or store yet.
```

with:

```
by one builder at a time. Phase 3B adds the fifth chain, Garden (Bud, Flower, Bouquet, Planter, Flower bed, Park bed), whose Flower basket arrives at town level 2. The town has a level: each finished cottage brings 2 residents and each Park bed placed as decor 5 Charm, and level 2 comes at 6 points, level 3 at 16. Blueprints are earned by level (the Warehouse at 2, the Town Hall at 3, or bought sooner), and the Town Hall (3 by 3, its last part a Park bed) gives a second builder and a daily gift of 25 coins and a bread basket. No energy or store yet.
```

In `README.md`, replace:

```
Phase 2B spec and plan: `docs/superpowers/specs/2026-12-12-phase-2b-bakery-design.md`, `docs/superpowers/plans/2026-12-12-phase-2b-bakery.md`.
```

with:

```
Phase 2B spec and plan: `docs/superpowers/specs/2026-12-12-phase-2b-bakery-design.md`, `docs/superpowers/plans/2026-12-12-phase-2b-bakery.md`. Phase 3 spec and plans: `docs/superpowers/specs/2026-12-12-phase-3-builds-and-levels-design.md`, `docs/superpowers/plans/2026-12-12-phase-3a-builder-timers.md`, `docs/superpowers/plans/2026-12-12-phase-3b-garden-levels.md`.
```

In `README.md`, replace:

```
builders and build timers, and saving (save version 4; phase 1, 2A and 2B saves still load,
```

with:

```
builders and build timers, town levels and the daily gift, and saving (save version 5; phase 1, 2A, 2B and 3A saves still load,
```

In `README.md`, replace:

```
- Build offers the Warehouse once it is owned: free after 3 finished cottages, or buy it from the Build menu for 120 coins.
```

with:

```
- Build offers the Warehouse once it is owned: free at town level 2 (phase 3B; 3 finished cottages get there), or buy it from the Build menu for 120 coins.
```

In `README.md`, replace:

```
- Builds that end while the app is closed are finished at their own end time (a cottage has been earning since then) and reported in one banner when the app opens. Setting the phone clock back never finishes a build early.
```

with:

```
- Builds that end while the app is closed are finished at their own end time (a cottage has been earning since then) and reported in one banner when the app opens. Setting the phone clock back never finishes a build early.

## Garden, levels and the Town Hall (phase 3B)

- The town has a level, shown under the Town title ("Level 2 · 11 of 16" with a thin bar). Each finished cottage brings 2 residents and each Park bed placed as decor 5 Charm; residents plus Charm are the town's points. Level 2 comes at 6 points and level 3 at 16. Each new level is told once in a banner.
- Level 2 brings the Flower basket to the board (the Garden chain: Bud, Flower, Bouquet, Planter, Flower bed, Park bed) and makes the Warehouse blueprint free. Level 3 makes the Town Hall blueprint free; from level 2 it can be bought for 300 coins.
- A stored Park bed goes where it is tapped or dragged: on grass it is decor (more Charm); on the Town Hall blueprint it is the last part. Other blueprints do not use it.
- The Town Hall is 3 by 3: 4 Timber walls, 3 Stone foundations, 2 Roofs and a Park bed, then 4 hours of building. The meadow scene shows while it needs its Park bed, and a bread basket then drops Flowers.
- A finished Town Hall gives a second builder, so two buildings can be built at once, and a gift once per calendar day: tap its gift bubble for 25 coins and a bread basket.
- Catch-up news that comes while the Shop, the Build menu or the Start over question is open waits until it closes. Banners can run to 3 lines and stay longer when they are long (up to 8 seconds).
- A 3A save loads with its town level told once in a banner when the app opens (and the Flower basket, if the town has reached level 2).
```

- [ ] **Step 2: `docs/RELEASING.md`.** Add the 3B items to the list "On the next tester build (after phase 3B), also try". Keep the 0.2.0 sections as they are.

In `docs/RELEASING.md`, replace:

```
- Close the app past a build's end and open it again: one banner says what finished, and a finished cottage has coins from the time it finished.
```

with:

```
- Close the app past a build's end and open it again: one banner says what finished, and a finished cottage has coins from the time it finished.
- Finish a third cottage: "Town level 2!" with the Warehouse blueprint and the Flower basket. The level line under the Town title shows the points to level 3.
- Merge Garden pieces up to a Park bed, send it to town, and tap grass to place it: the points go up by 5 and no banner shows.
- Reach level 3 (or buy the Town Hall at level 2 for 300 coins), fill it with 4 Timber walls, 3 Stone foundations, 2 Roofs and a Park bed, and watch the meadow scene while it needs its Park bed.
- When the Town Hall finishes, two buildings can be built at once. Tap its gift bubble: 25 coins and a bread basket. The next gift comes the next calendar day.
- Open the Shop while a build is about to end and close it after: the finish banner shows when the Shop closes.
```

- [ ] **Step 3: The plan's `## Status` section:** what changed from this plan, the test counts, and what was left for later.

- [ ] **Step 4: Commit** `Docs: phase 3B Garden, levels and the Town Hall in the README, RELEASING and plan status`.

---

## Task 12: Checks (run by the controller, not a subagent)

- Both suites green; counts recorded (expected core 245, app 203).
- A throwaway UI test from seeded saves on the iPhone 17e (id 461422F8-FC96-45C1-B551-232ADC249BE9; never committed; the 2B and 3A method: seed `Documents/save.json` in the app's container on that simulator, launch, drive with XCUITest). It covers spec 9's 3B list:
  - A level 1 seed with 2 finished cottages and a third whose build ended an hour ago opens with "Cottage finished! Town level 2! The Warehouse blueprint is free to build. The Flower basket has arrived.", the Flower basket on the board, and "Level 2 · 6 of 16" under the Town title.
  - A Park bed in storage, tapped then a grass tile: no banner, the line reads "Level 2 · 11 of 16".
  - A seed at 12 points with a Park bed in storage: placing it shows "Town level 3! The Town Hall blueprint is free to build."; the Build menu then lists "Town Hall, 3 by 3".
  - A Town Hall blueprint needing only its Park bed: the meadow scene shows; the Park bed tapped onto it shows "The Town Hall is being built. Ready in 4 h."
  - A seed whose Town Hall build ended while the app was closed opens with "Town Hall finished! You have a second builder."; the gift bubble shows; tapping it shows "Gift: 25 coins and a bread basket." and a basket lands at the board's middle.
  - With two full blueprints after the Town Hall is finished, both chips count down at once.
  - Held news: open the Shop on a seed whose build ends a few seconds later, wait past the end, close the Shop: the finish banner shows then. Also open the Build menu and pick a blueprint while a build ends under it: the banner after the menu closes reads as with no menu. This checks the order SwiftUI runs a dialog button's action and its closing, which is not checked by any unit test; whichever order it is, the join in `setCovered` should give the same banner.
  - Banner timing: a 153 character banner stays about 5 seconds (3 + 2), a short one about 3.
  - Screenshots of the Board and Town screens at large, xxxLarge and the largest accessibility text size: town tiles stay 44 points (as checked in 2B), the level line wraps cleanly to a second line at most and does not push the tiles under 44 (fallback in Task 10 if it does), the longest seeded banner fits in 3 lines (it may shrink to 70 percent), a three line banner shows whole over the top of the board and the town grid, and the board's cells are the same size as on 3A, storage with 5 kinds (Timber wall, Stone foundation, Roof, Bakery oven, Park bed) stays one row, and the Build menu shows three blueprints.
- A 3A save (version 4): take a version 4 save with 3 finished cottages (made by the 3A build, or by encoding with the 3A core) and check that the 3B app opens with "Town level 2! The Flower basket has arrived." once, and that a second launch shows nothing. The owner's backup `build/saves/flynn-iphone17-save-2026-12-12.json` (a phase 1 board) also decodes with the 3B core unchanged and its first catch-up finds nothing. Nothing is installed on the iPhone 17 simulator.
- The Release archive builds: the preflight in `docs/RELEASING.md` section 1 (Release compile check and `plutil`), then the archive command in section 3. No upload: that waits for Flynn's yes in chat. Record the result in the `docs/RELEASING.md` run log and in this plan's Status, then commit `Docs: phase 3B checks`.
- A whole-branch review by a fresh reviewer against the spec's sections 5, 6, 8 and 9 (3B).

---

## Self-review

### Spec lines mapped to tasks

| Spec line (3B) | Task |
| --- | --- |
| 5.1 Garden chain, tiers, Flower basket | 1 |
| 5.1 Flower basket arrives at level 2 nearest (3,8), waits on a full board | 3 |
| 5.1 A Park bed is decor | 1 (decor kind), 6 |
| 5.1 Send to town like any top piece | no code: `sendToTown` takes any top tier piece, and no code anywhere branches on `.decor` before 3B (checked with grep); the hint panel's widest name is still "Stone foundation" |
| 5.2 Slot then grass (or drag): decor, no banner, Charm up | 6 |
| 5.2 Slot then the Town Hall blueprint needing its Park bed (or drag): a part | 5 (core), 6 (app) |
| 5.2 "The Town Hall has all its Park beds." | 6 |
| 5.2 "The cottage does not use Park beds." (or the Warehouse) | 6 |
| 5.2 "The Park bed does not fit there." on a road, a building, off the grid | 6 |
| 5.2 The oven keeps its 2B rule | 6 (`testTheOvenStillPlacesAsBefore`) |
| 5.3 Charm 5 per decor Park bed; inside a Town Hall it is a part | 2, 6 (app) |
| 5.3 Residents 2 per finished cottage; points; levels 6 and 16; top level 3 | 2 |
| 5.3 Points never drop; moving keeps them | 2 (worked out from the town), 6 (`testAParkBedMakesNothingAndMovingItKeepsItsCharm`) |
| 5.3 Level news from `catchUp` or the action that raised the points; sentence order | 3, 6 |
| 5.4 Cottage always; Warehouse level 2 or 120 coins | 4 |
| 5.4 Town Hall level 3 or 300 from level 2; at level 1 no buy button and its text | 4 |
| 5.4 Ownership stays as in 2B | unchanged; 4 (`testLevel3MakesTheTownHallFreeAndABoughtOneIsNotNewsAgain`) |
| 5.5 Town Hall 3 by 3, parts, 4 hours, one per town, any road | 1 |
| 5.5 Next part order walls, foundations, roofs, Park bed | 5 |
| 5.5 A bread basket drops Flowers while the next part is the Park bed | 5 (no code: it already follows the next part's chain) |
| 5.5 With no blueprint a basket keeps the random choice among Lumber, Stone and Roofing | no code (`GameState.basketChains` is a fixed list, so Garden is never picked); pinned by the existing `BakeryTests.testWithNoBlueprintABasketPicksAmongTheBuildingChains` |
| 5.5 Second builder and "Town Hall finished! You have a second builder." | 5 |
| 5.5 Daily gift: date key and calendar of the shop, 25 coins, basket nearest the middle, banners, full board, first gift on the finish day, clock back | 7 (core), 8 (app) |
| 5.6 The meadow scene when the next part is a Park bed | 1, 5 (model test) |
| 5.7 Level line, thin bar, "Level 3" at the top, wraps, tiles stay 44 | 10, 12 |
| 5.7 VoiceOver text | 10 |
| 5.8 Storage at most 5 kinds, one row | no code (the row pads to 6 slots); 12 checks it |
| 6 Version 5 with the gift date and `levelReached`; a version 4 save reads it as 1; levels 2 and 3 together | 3, 7 |
| 6 Read checks: a decor Park bed is a finished building (parts not checked); a Town Hall blueprint takes a Park bed | unchanged; 6 and 5 round-trip tests |
| 8 Core tests: save upgrade 4 to 5 with a level 2 town; Park bed routing; Charm, residents, thresholds; unlocks by level; gift with a fixed odd time zone (GMT+5:45) | 3, 5, 6, 2, 4, 7 |
| 8 App tests: banners in 5.2, 5.3 and 5.5 word for word; the Build menu for three blueprints | 3, 4, 5, 6, 8 |
| 8 Throwaway UI test for 3B | 12 |
| 9 On the 17e: level 2, Park bed Charm, level 3, Town Hall second builder and gift, meadow | 12 |
| 9 A 3A save loads with the level news once | 3 (core and app tests), 12 |
| 9 Every test passes; Release archive; no upload | 12 |
| 3A review additions: news held under covers, banner time by length, 3 lines | 9 |
| 3A review: two-builder cases (finish order not id order; two freed at once; Town Hall finishing in a catch-up starts a waiting build with the second builder) | 5 |

### Spec gaps and choices left to the controller

- Text the spec does not give, chosen here: two levels in one banner read "Town level 2! Town level 3! ..."; the Town Hall finishing with another building reads "Town Hall and Warehouse finished! Storage holds 16. You have a second builder."; VoiceOver "Park bed, 5 Charm, column c, row r", "Town Hall, gift ready to collect, column c, row r", "Town level 3, the top level. 8 residents, 10 Charm."; the tool row for a picked Park bed reads "Tap where the Park bed goes." (the oven's line); at level 1 the Build menu has no Town Hall button and `buyBlueprint` for it shows no banner.
- `lastGiftDay` is an `Int?` (the shop's existing date key, 20261212), not a `String?` as decision 9 put it.
- Charm shows as a number only in VoiceOver; on screen it is part of the points.
- The bar's fill is points over the next level's points from 0, so at level 2 it starts at 6 of 16, not empty.
- The banner's time rule counts full 40s: 79 characters stay 3 seconds, 80 stay 4.
- The Start over question also holds news (beyond the Shop and the Build menu), since it covers the board the same way.
- Tapping the Town Hall itself (not only its bubble) collects a ready gift, so VoiceOver's activate on the tile collects it too.
- The spec's code layout puts "unlocks by level" in `TownLevel.swift`; this plan keeps the unlock numbers in `Catalog.unlock` and the freeing in `reachMilestones`, where the 2B code already had them.
- The banner keeps its 52 point room (changed by the controller from the 72 first written here, so the board does not lose 20 points for a rare long banner); a three line banner grows down over the top of the board or town for its few seconds and takes no taps. Task 12 checks it at the largest text size.
- Spec section 6 used to say the level is not saved; it now records `levelReached` (commit 14d96d4), which matches this plan.
- The board's resting hint still names only the Tool shed, Clay pit and Quarry cart (it did not name the Flour sack in 2B either). Left as is; a wording change is the controller's call.

### How this plan was checked

Every edit in Tasks 1 to 11 was applied in order to a scratch clone of `phase-3b` at 14d96d4 by a script that reads this file: each "replace" text matched exactly once, each "see them fail" step failed (a compile error, or the named assertions: 1 in Task 3 Step 2, 7 in Task 3 Step 12, 10 assertions in 5 tests in Task 5 Step 2, 1 in Task 5 Step 5), and each passing step gave the counts written here, ending at core 245 and app 203 (iPhone 17e simulator, a spare one, not the iPhone 17). The existing tests whose lines the diff changes are exactly the ones each task names.

---

## Status

Built on `phase-3b`, 2026-12-12. Core tests 245 (191 before 3B), app tests 203 (168 before), all passing after each task; after the Task 12 fixes and the final review's, core 248 and app 205.

What was built:
- The Garden chain (Bud, Flower, Bouquet, Planter, Flower bed, Park bed), the Flower basket, the Park bed and Town Hall buildings with their pictures, and the meadow scene while the Town Hall needs its Park bed.
- `TownLevel` (residents, Charm, points, level, never saved) and `GameState.levelReached` (saved), so each "Town level N!" is told once. Saves are version 5, and older saves still load.
- Blueprints earned by level (the Warehouse at 2, the Town Hall at 3, or bought sooner), a Build menu for three blueprints, and a Park bed that goes on the town as decor or into the Town Hall as its last part.
- A finished Town Hall gives a second builder ("Town Hall finished! You have a second builder.") and a daily gift of 25 coins and a bread basket, once per calendar date on the phone's clock, with a gift bubble on the town. The gift date `lastGiftDay` is saved as an `Int?` (the shop's date key, 20261212); the spec says only "the gift date", and the plan's decision 9 had a `String?`.
- Banners of up to 3 lines that stay 3 to 8 seconds by length, and catch-up news held while the Shop, the Build menu or the Start over question is open.
- The town's level and points beside the Town title (first under it; moved in Task 12), with a thin bar and VoiceOver text.

What changed from this plan (Tasks 1 to 6):
- Task 3 went in as two commits: the milestone sentence order (`84e6c2f`), then `levelReached`, version 5 and the Flower basket (`a9d1978`). The counts after each match the plan.
- Task 5 also edits `Packages/MergevaleCore/Sources/MergevaleCore/Economy.swift` (one doc comment on the starting builders now names `townHallBuilders`), which its file list does not name.
- Task 4's step 7 stops at the first broken file (a switch in `GameModel.swift` that the next step fills in), as the plan expects.

What changed from this plan (Tasks 7 to 11):
- Every edit in Tasks 7 to 11 matched the plan's text exactly once and each step gave the counts the plan gives (core 245 and app 191 after Task 7, 196 after Task 8, 201 after Task 9, 203 after Task 10). No test other than the ones the plan names was changed.
- Task 9's step 6 also edits `App/Views/BoardView.swift` (`.zIndex(1)` on the banner), which the task's file list does not name. The banner keeps its 52 point room, and grows to its own height with `.fixedSize(horizontal: false, vertical: true)` instead of filling the room.
- Task 11 also corrects three doc comments that the previous builder noticed were out of date: `owns(_:)` and `BlueprintBuyResult.alreadyOwned` now say the oven and the Park bed are not blueprints, and the `GameModel.newsText` comment now names "You have a second builder." beside "Storage holds 16.".

Task 12 (the controller's checks), 2026-12-12:
- Fixes from the mid-branch review of Tasks 1 to 6 (no critical or important findings): a full storage now still takes a piece the open blueprint needs more of than storage holds, so a Town Hall with its parts in and storage full of walls is never stuck (`91755ab`); an unfinished oven or Park bed in a save is a broken file, like other shapes that cannot exist (`91755ab`); a core test reads back a Town Hall blueprint holding only its Park bed (`91755ab`). Left as the reviewer allowed: the names `producerBuilding(for:)`, `.notAProducer` and `TownMode.producer` now also carry the decor Park bed; a Park bed tapped onto a Town Hall already waiting or being built says "The Park bed does not fit there.", as spec 4.1 and 5.2 give.
- With a Park bed picked while the Town Hall blueprint wants one, the tool row now reads "Tap a grass tile for the Park bed, or the Town Hall blueprint to put it in." (`bd578ac`).
- The level line moved beside the Town title (`1622287`): under it, the header was 20 points taller and town tiles were 42 points at xxxLarge and up. Beside it the header is as tall as in 3A, the level wraps to two lines at those sizes, and the bar shows only up to the standard text size. This is the plan's Task 10 fallback, keeping the bar where it fits. Spec 5.7, the README and RELEASING say "beside".
- The throwaway UI test (9 scenarios, on a spare iPhone 17e, not the one named above, so it did not collide with the reviewer) passed; the list is in the RELEASING run log. Two points differ from the list above: the save sits at `Library/Application Support/mergevale-save.json`; and banner timing was not measured on screen, because XCUITest's launch returns only after the banner is up, so the test checks only that a 104 character banner goes within 9 seconds of launch. The time rule itself is pinned by the app's unit tests.
- Not checked: the gift bubble appearing at midnight by moving the simulator clock; a real phone; VoiceOver from start to finish.
- The version is 0.3.0 (1) (`b1a87f2`). The Release compile check, the archive (`build/Mergevale.xcarchive`, made again from `4c7e764` after the final review) and the compliance scan passed; details are in the RELEASING run log. No upload.
- The final whole-branch review (`79bad0b..c057d10`) found no critical or important issues and called the branch ready for the tester build. Fixed from its minor findings: the full storage exception had let storage take every part the blueprint still needed (it could read "15 of 6"); it now takes one when storage is exactly full (`2698b6f`). The Town Hall tile's gift text is now tested through the model, not only the label function (`4c7e764`). Left, and listed below: two catch-ups held under a cover read as two sentences, and crossing two levels at once groups the sentences by kind.

Left for later:
- News held under a cover from two separate catch-ups is joined as two sentences ("Cottage finished! Warehouse finished! Storage holds 16.") where spec 4.3 gives "Cottage and Warehouse finished!" for finishes in one catch-up. Holding the merged news and wording it once at close would fix it.
- Crossing two levels in one catch-up (only an old save with 8 cottages can) groups the sentences by kind: both levels, then both freed blueprints, then the arrivals, about 150 characters. Pairing each level with its own unlock would read better.
- Held catch-up news lives only in memory. If the app is closed while a sheet or dialog is open, the game is already saved with the new level or finished building, but the news that waited is not told.
- The board's resting hint still names only the Tool shed, Clay pit and Quarry cart.
- Tapping the Town Hall while its gift waits and the board is full shows the full board banner each time, so the tap never picks the Town Hall up for moving. Long press, or VoiceOver's "Pick up to move", still does.
