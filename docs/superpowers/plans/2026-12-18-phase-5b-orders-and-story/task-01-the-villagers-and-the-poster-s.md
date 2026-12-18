### Task 1: The villagers and the poster's eight lines

**Files:**
- Create: `Packages/MergevaleCore/Sources/MergevaleCore/Poster.swift`, `Packages/MergevaleCore/Sources/MergevaleCore/Story.swift`
- Create (tests): `Packages/MergevaleCore/Tests/MergevaleCoreTests/PosterTests.swift`

Two new core files. `Poster.swift` has Tansy's eight lines and works out from the town whether each is true (spec 5.3: never saved). `Story.swift` has the six villagers, who they are, which piece their story order asks for, which chains their filler orders come from, and when each is in town. Nothing in the app uses them yet.

- [ ] **Step 0: The branch is there and clean.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git status -sb | head -3 && git merge-base --is-ancestor d8de11c HEAD && echo "made from main"
```

Expected: `## phase-5b` (it may name a remote), no changed files, then `made from main`.

- [ ] **Step 1: The tests first.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-01-the-villagers-and-the-poster-s.md --tests`

**Create `Packages/MergevaleCore/Tests/MergevaleCoreTests/PosterTests.swift`:**

```swift
import MergevaleCore
import XCTest

/// The villagers and the poster's lines (phase 5 spec section 5.3).
final class PosterTests: XCTestCase {
    /// A finished building of `kind`. Only the kind matters here, so every one sits on the same tile.
    private func finished(_ kind: BuildingKind, id: Int) -> Building {
        var b = Building(id: id, kind: kind, origin: Coord(0, 0))
        b.isFinished = true
        return b
    }

    private func game(_ kinds: [BuildingKind], discovered: Set<Item> = []) -> GameState {
        let buildings = kinds.enumerated().map { finished($0.element, id: $0.offset + 1) }
        return GameState(discovered: discovered, town: Town(buildings: buildings, nextBuildingID: kinds.count + 1))
    }

    private func trueLines(_ g: GameState) -> [Int] {
        PosterLine.allCases.filter(g.isTrue).map(\.rawValue)
    }

    func testEachLineIsTrueOnlyForItsOwnBuildings() {
        XCTAssertEqual(trueLines(game([])), [])
        XCTAssertEqual(trueLines(game([.cottage])), [1])
        XCTAssertEqual(trueLines(game([.cottage, .cottage])), [1, 2])
        XCTAssertEqual(trueLines(game([.cottage, .cottage, .cottage])), [1, 2, 4])
        XCTAssertEqual(trueLines(game([.oven])), [3])
        XCTAssertEqual(trueLines(game([.warehouse])), [6])
        XCTAssertEqual(trueLines(game([.townhall])), [7, 8])
        // One Park bed is 5 points, one short of level 2.
        XCTAssertEqual(trueLines(game([.parkbed])), [5])
    }

    func testAnUnfinishedBuildingKeepsNoLine() {
        var g = game([.cottage, .cottage])
        g.town.buildings[1].isFinished = false
        XCTAssertEqual(trueLines(g), [1])
    }

    func testThePosterIsTrueWithAllEightLinesEvenBelowLevel3() {
        let all = game([.cottage, .cottage, .cottage, .oven, .parkbed, .warehouse, .townhall])
        XCTAssertTrue(all.posterIsTrue)
        XCTAssertEqual(all.townLevel.points, 11, "the smallest town that keeps every line")
        XCTAssertEqual(all.townLevel.level, 2)
        XCTAssertFalse(game([.cottage, .cottage, .cottage, .oven, .warehouse, .townhall]).posterIsTrue)
    }

    func testVillagersArriveWithTheirMoments() {
        func inTown(_ g: GameState) -> [Villager] { Villager.allCases.filter(g.isInTown) }
        XCTAssertEqual(inTown(GameState.newGame()), [.mavis, .tansy])
        XCTAssertEqual(inTown(game([], discovered: [Item(chain: .stone, tier: 6)])), [.mavis, .tansy, .otto])
        XCTAssertEqual(inTown(game([.cottage])), [.mavis, .tansy, .ada])
        XCTAssertEqual(inTown(game([.cottage, .cottage])), [.mavis, .tansy, .ada, .len])
        XCTAssertEqual(inTown(game([.cottage, .cottage, .cottage])), [.mavis, .tansy, .ada, .len, .bryn])
    }

    func testTheFirstTopPieceGoesByChainOrder() {
        XCTAssertNil(game([], discovered: [Item(chain: .lumber, tier: 5)]).firstTopPiece)
        let roofThenStone: Set<Item> = [Item(chain: .roofing, tier: 6), Item(chain: .stone, tier: 6)]
        XCTAssertEqual(game([], discovered: roofThenStone).firstTopPiece, Item(chain: .stone, tier: 6))
    }

    func testStoryOrdersAskForTheSpecPieces() {
        let wanted = Villager.allCases.map { "\($0.firstName) \($0.storyItem.name)" }
        XCTAssertEqual(wanted, ["Mavis Plank", "Tansy Twig", "Otto Pebble", "Ada Wheat", "Len Board stack", "Bryn Bud"])
        for villager in Villager.allCases {
            XCTAssertTrue(villager.orderChains.contains(villager.storyItem.chain), "\(villager) orders from an own chain")
        }
    }
}
```

- [ ] **Step 2: See them fail.** `cd Packages/MergevaleCore && swift test --filter "PosterTests"`.

Expected: the build fails; one of the errors is `cannot find type 'PosterLine' in scope`.

- [ ] **Step 3: The code.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-01-the-villagers-and-the-poster-s.md --code`

**Create `Packages/MergevaleCore/Sources/MergevaleCore/Poster.swift`:**

```swift
/// The eight lines of Tansy's poster, in printed order (phase 5 spec section 5.3). Whether a line is true is worked out from
/// the town (`GameState.isTrue`), never saved. Finished buildings are never removed, so a true line stays true.
public enum PosterLine: Int, CaseIterable, Sendable {
    case bakersCottage = 1
    case shopCottage
    case bread
    case gardener
    case park
    case warehouse
    case townHall
    case bell

    /// The printed words.
    public var text: String {
        switch self {
        case .bakersCottage: return "A cottage for the baker"
        case .shopCottage: return "A roadside cottage for the shop"
        case .bread: return "The finest bread in three valleys"
        case .gardener: return "Room for a gardener"
        case .park: return "A park in flower"
        case .warehouse: return "A warehouse for town supplies"
        case .townHall: return "A town hall at the crossroads"
        case .bell: return "A bell you can hear from either road"
        }
    }
}

extension GameState {
    /// True when the town has a finished building of `kind`.
    public func hasFinished(_ kind: BuildingKind) -> Bool {
        town.buildings.contains { $0.kind == kind && $0.isFinished }
    }

    /// True when the town has kept the poster's `line` (phase 5 spec section 5.3).
    public func isTrue(_ line: PosterLine) -> Bool {
        switch line {
        case .bakersCottage: return finishedCottages >= 1
        case .shopCottage: return finishedCottages >= 2
        case .bread: return hasFinished(.oven)
        case .gardener: return townLevel.level >= 2
        case .park: return hasFinished(.parkbed)
        case .warehouse: return hasFinished(.warehouse)
        case .townHall, .bell: return hasFinished(.townhall)
        }
    }

    /// True when all eight lines are.
    public var posterIsTrue: Bool {
        PosterLine.allCases.allSatisfy(isTrue)
    }
}
```

**Create `Packages/MergevaleCore/Sources/MergevaleCore/Story.swift`:**

```swift
/// The six villagers of chapter 1 (phase 5 spec section 5.3), in the order their story orders come. Saved by raw value, so
/// a name here never changes once a tester build has it.
public enum Villager: String, Codable, CaseIterable, Sendable {
    case mavis
    case tansy
    case otto
    case ada
    case len
    case bryn

    /// The villager's full name.
    public var name: String {
        switch self {
        case .mavis: return "Mavis Trot"
        case .tansy: return "Tansy Platen"
        case .otto: return "Otto Brindle"
        case .ada: return "Ada Kett"
        case .len: return "Len Vale"
        case .bryn: return "Bryn Marlow"
        }
    }

    /// The name on a scene's lines and in sentences: "Mavis".
    public var firstName: String {
        String(name.prefix { $0 != " " })
    }

    /// The one piece this villager's story order asks for (the table in spec section 5.3).
    public var storyItem: Item {
        switch self {
        case .mavis: return Item(chain: .lumber, tier: 2)
        case .tansy: return Item(chain: .lumber, tier: 1)
        case .otto: return Item(chain: .stone, tier: 1)
        case .ada: return Item(chain: .bakery, tier: 1)
        case .len: return Item(chain: .lumber, tier: 3)
        case .bryn: return Item(chain: .garden, tier: 1)
        }
    }

    /// The chains this villager's filler orders come from.
    public var orderChains: [ChainID] {
        switch self {
        case .mavis, .tansy: return [.lumber]
        case .otto: return [.stone, .roofing]
        case .ada: return [.bakery]
        case .len: return [.lumber, .roofing]
        case .bryn: return [.garden]
        }
    }
}

extension GameState {
    /// A top piece this game has made: the first one in chain order (Lumber, Stone, Roofing, then the others), nil when none
    /// was made yet. Otto arrives with it, and Tansy's line names it (phase 5 spec sections 5.2 and 5.3).
    public var firstTopPiece: Item? {
        ChainID.allCases
            .map { Item(chain: $0, tier: Catalog.chain($0).topTier) }
            .first { discovered.contains($0) }
    }

    /// True when `villager` is in town (phase 5 spec section 5.3). Worked out from the game each time, never saved.
    public func isInTown(_ villager: Villager) -> Bool {
        switch villager {
        case .mavis, .tansy: return true
        case .otto: return firstTopPiece != nil
        case .ada: return finishedCottages >= 1
        case .len: return finishedCottages >= 2
        case .bryn: return townLevel.level >= 2
        }
    }
}
```

- [ ] **Step 4: The same tests pass.** Run Step 2's commands again.

Expected tests in each class, 0 failures: PosterTests 6.

- [ ] **Step 5: Everything passes.** All core tests and all app tests (they can run at the same time).

Expected: core 288, app 469, 0 failures.

- [ ] **Step 6: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git status --short
git add Packages/MergevaleCore/Sources/MergevaleCore/Poster.swift \
  Packages/MergevaleCore/Sources/MergevaleCore/Story.swift \
  Packages/MergevaleCore/Tests/MergevaleCoreTests/PosterTests.swift
git commit -m "Poster lines and villagers, read from the town"
git status --short
```

Expected: only the files of this task, then nothing. Add your harness's attribution lines to the commit.

