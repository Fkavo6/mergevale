### Task 4: Level moment as a cover

**Files:**
- Create: `App/Feel/LevelMoment.swift`
- Modify: `App/Model/GameModel.swift` (after Task 3: lines 28 to 29 `isAskingAboutNotes`; 66 to 69 the `isCovered` doc comment; 198 to 202 end of `newGame`; 212 to 216 top of `updateCover`; 309 to 317 `milestoneText`; 335 to 338 `feelEvents(_: MilestoneNews)`; 557 to 558 the `catchUp()` doc comment; 574 to 579 end of `catchUp(at:)`; 808 to 811 `putProducer` `.decorPlaced`; 828 to 830 `putPart` first cottage; 905 to 910 `show`)
- Modify: `AppTests/GameModelBakeryTests.swift` (lines 422 to 428), `AppTests/GameModelEnergyTests.swift` (lines 139 to 141), `AppTests/GameModelBuildTests.swift` (lines 208 to 209, 220 to 221, 363 to 367, 449 to 451, 541 to 545, 569 to 570), `AppTests/GameModelGardenTests.swift` (lines 112 to 113, 172 to 174): the 10 assertions of decision D4
- Modify: `AppTests/GameModelNotesTests.swift` (insert before line 257, `testTheCardAsksInTheSpecsWords`)
- Test: `AppTests/GameModelLevelMomentTests.swift` (new)

What this task adds: the New town level card as stored state (`levelMoment`) that covers the screen (decision D4), so the "Town level N!" banner and the feel events found with it wait until `closeLevelMoment()` (spec section 5.2 order: the level moment, then the banners). All three news paths make the card through one `recordLevels(_:)`, called before anything is logged or told: the catch-up (`catchUp(at:)`, which serves `catchUp()`, `caughtUpNow()` and the launch), the first cottage's instant finish (`putPart`) and a Park bed's Charm (`putProducer`). The last two now tell their banner through `tell(_:_:)`, which holds it while covered. A level found under another cover waits in `heldLevel` and becomes the card when that cover closes. Closing a card that refilled energy bumps `energyPulse` (decision D5). Spec section 2.1 item 5 says this changes 10 existing app tests; Step 10 shows each one.

- [ ] **Step 1: Write the failing tests**

Create `AppTests/GameModelLevelMomentTests.swift`:

```swift
import MergevaleCore
import XCTest
@testable import Mergevale

/// The New town level card (phase 5 spec section 4.1, decisions D4 and D5): which levels make a card, its lines, how it
/// covers the screen so the banner and the feel events found with it wait until it closes, how it waits behind a sheet,
/// and the energy pulse when a card that refilled energy closes.
@MainActor
final class GameModelLevelMomentTests: XCTestCase {
    private var folder: URL!
    private final class Clock {
        var now = Date(timeIntervalSince1970: 3_000_000)
    }
    private let clock = Clock()
    private let parkBed = Item(chain: .garden, tier: 6)
    private let roof = Item(chain: .roofing, tier: 6)
    /// The level 2 card's lines when energy was already on and the Warehouse is not owned yet.
    private let level2Lines = [
        "Energy refilled.", "The Warehouse blueprint is free to build.", "The Flower basket has arrived.",
    ]

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: folder)
    }

    // MARK: Helpers

    private var saveURL: URL { folder.appendingPathComponent("save.json") }

    private func makeModel(_ state: GameState) throws -> GameModel {
        try JSONEncoder().encode(state).write(to: saveURL)
        let clock = self.clock
        return GameModel(saveURL: saveURL, clock: { clock.now })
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
    /// made from it opens with no banner and no card; then `storage` goes into storage. Each cottage is 2 points: level 2
    /// from 3 cottages, level 3 from 8.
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

    /// A model of a level 1 town with 2 finished cottages and energy on, whose third cottage (returned as `id`) is being
    /// built and ends 15 minutes after the clock's time: the catch-up after that reaches level 2. `storage` goes into
    /// storage.
    private func modelWithThirdCottageBuilding(storage: [Item] = []) throws -> (model: GameModel, id: Int) {
        var g = town(cottages: 2)
        let id = addBlueprint(.cottage, at: Coord(4, 0), partsIn: 4, to: &g)
        g.storage = storage
        return (try makeModel(g), id)
    }

    /// Where the generator of `chain` stands on the model's board.
    private func cell(of chain: ChainID, in model: GameModel) throws -> Coord {
        try XCTUnwrap(Board.allCoords.first { model.state.board[$0] == .generator(Generator(chain: chain)) })
    }

    /// Puts the stored Park bed at `index` on grass tile `c`, as a player does: pick it, then tap the tile.
    private func placeParkBed(_ index: Int, at c: Coord, in model: GameModel) {
        model.tapStorage(index)
        model.tapTownTile(c)
    }

    // MARK: A level reached by a catch-up

    func testACatchUpThatReachesALevelShowsTheCardAndHoldsTheBannerAndFeelsUntilItCloses() throws {
        let (model, id) = try modelWithThirdCottageBuilding()
        XCTAssertNil(model.levelMoment)
        clock.now = clock.now.addingTimeInterval(901)
        model.catchUp()
        let moment = try XCTUnwrap(model.levelMoment)
        XCTAssertEqual(moment.level, 2)
        XCTAssertEqual(moment.lines, level2Lines)
        XCTAssertTrue(moment.energyRefilled)
        XCTAssertTrue(model.isScreenCovered, "the card covers the screen")
        XCTAssertNil(model.notice, "the banner waits behind the card")
        XCTAssertEqual(model.feels, [], "so do the finish's sound and haptic")
        model.closeLevelMoment()
        XCTAssertNil(model.levelMoment)
        XCTAssertFalse(model.isScreenCovered)
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(
            model.notice?.text,
            "Cottage finished! Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived."
        )
        let basket = try cell(of: .garden, in: model)
        XCTAssertEqual(model.feels.map(\.event), [.buildingFinished(id: id), .generatorLanded(chain: .garden, at: basket)])
    }

    func testClosingACardThatRefilledEnergyPulsesTheEnergyCountOnce() throws {
        let (model, _) = try modelWithThirdCottageBuilding()
        clock.now = clock.now.addingTimeInterval(901)
        model.catchUp()
        XCTAssertEqual(model.energyPulse, 0, "no pulse under the card")
        model.closeLevelMoment()
        XCTAssertEqual(model.energyPulse, 1)
        model.closeLevelMoment()
        XCTAssertEqual(model.energyPulse, 1, "closing again with no card does nothing")
    }

    func testTwoLevelsInOneCatchUpMakeOneCardForTheHighestWithEveryLine() throws {
        // 8 cottages are 16 points, but the save has handed out only level 1: the launch catch-up crosses levels 2 and 3.
        var g = town(cottages: 1)
        for i in 1..<8 {
            g.town.buildings.append(finished(.cottage, id: i + 1, at: Coord((i % 4) * 2, (i / 4) * 2)))
        }
        g.town.nextBuildingID = 9
        let model = try makeModel(g)
        let moment = try XCTUnwrap(model.levelMoment, "the card is ready before any view exists")
        XCTAssertEqual(moment.level, 3)
        XCTAssertEqual(moment.lines, [
            "Energy refilled.", "The Warehouse blueprint is free to build.", "The Town Hall blueprint is free to build.",
            "The Flower basket has arrived.",
        ])
        XCTAssertNil(model.notice)
        model.closeLevelMoment()
        XCTAssertNil(model.levelMoment, "one card, not two")
        XCTAssertEqual(
            model.notice?.text,
            "Town level 2! Town level 3! Energy refilled. The Warehouse blueprint is free to build. The Town Hall blueprint is free to build. The Flower basket has arrived."
        )
    }

    func testAnActionsOwnFeelIsLoggedAtOnceWhileWhatItsCatchUpFoundWaitsBehindTheCard() throws {
        // The first cottage sits by the road at (1, 6) with coins waiting; the second and third finish unseen.
        var g = GameState.newGame()
        addBlueprint(.cottage, at: Coord(1, 6), partsIn: 4, to: &g)
        let second = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        let third = addBlueprint(.cottage, at: Coord(4, 0), partsIn: 4, to: &g)
        let model = try makeModel(g)
        clock.now = clock.now.addingTimeInterval(86_400)
        XCTAssertTrue(model.collect(1))
        let coins = try XCTUnwrap(model.collectFlash?.amount)
        XCTAssertEqual(model.levelMoment?.level, 2)
        XCTAssertEqual(model.feels.map(\.event), [.coinsCollected(amount: coins, source: .building(id: 1))])
        XCTAssertNil(model.notice)
        model.closeLevelMoment()
        let basket = try cell(of: .garden, in: model)
        XCTAssertEqual(model.feels.map(\.event), [
            .coinsCollected(amount: coins, source: .building(id: 1)),
            .buildingFinished(id: second),
            .buildingFinished(id: third),
            .generatorLanded(chain: .garden, at: basket),
        ])
        XCTAssertEqual(
            model.notice?.text,
            "2 buildings finished! Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived."
        )
    }

    // MARK: The two news paths that do not catch up

    func testAParkBedThatReachesALevelShowsTheCardBeforeItsBanner() throws {
        let model = try makeModel(town(cottages: 6, storage: [parkBed]))  // 12 points: level 2
        placeParkBed(0, at: Coord(7, 9), in: model)
        XCTAssertEqual(model.state.town.building(at: Coord(7, 9))?.kind, .parkbed)
        let moment = try XCTUnwrap(model.levelMoment)
        XCTAssertEqual(moment.level, 3)
        XCTAssertEqual(moment.lines, ["Energy refilled.", "The Town Hall blueprint is free to build."])
        XCTAssertNil(model.notice, "the banner waits behind the card")
        model.closeLevelMoment()
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(model.notice?.text, "Town level 3! Energy refilled. The Town Hall blueprint is free to build.")
        XCTAssertEqual(model.feels, [], "a level alone logs no feel event")
    }

    func testAParkBedLevelAfterAFinishTheTapFoundKeepsTheFinishInTheBannerAfterTheCard() throws {
        // 5 cottages (10 points, level 2) and a sixth that ends unseen: the tap's catch-up finishes it (12 points, still
        // level 2) and shows its banner, then the Park bed reaches level 3 and the card covers that banner.
        var g = town(cottages: 5)
        let sixth = addBlueprint(.cottage, at: Coord(2, 2), partsIn: 4, to: &g)
        g.storage = [parkBed]
        let model = try makeModel(g)
        clock.now = clock.now.addingTimeInterval(901)
        placeParkBed(0, at: Coord(7, 9), in: model)
        XCTAssertEqual(model.levelMoment?.level, 3)
        XCTAssertEqual(model.notice?.text, "Cottage finished!", "shown before the card opened")
        XCTAssertEqual(model.feels.map(\.event), [.buildingFinished(id: sixth)], "the finish came before the card")
        model.closeLevelMoment()
        XCTAssertEqual(
            model.notice?.text,
            "Cottage finished! Town level 3! Energy refilled. The Town Hall blueprint is free to build.",
            "the banner reads as it did before the card existed"
        )
    }

    func testTheFirstCottageThatReachesALevelShowsTheCardBeforeItsBanner() throws {
        // A Park bed's 5 Charm with no cottage is level 1. The first cottage takes no time, so its last part finishes it
        // at once: 7 points, level 2, and energy turns on (it is not refilled).
        var g = GameState.newGame()
        g.storage = [parkBed]
        guard case .decorPlaced = g.placeProducer(fromStorage: 0, at: Coord(7, 9), now: clock.now) else {
            return XCTFail("the Park bed did not fit")
        }
        let id = addBlueprint(.cottage, at: Coord(1, 6), partsIn: 3, to: &g)
        XCTAssertEqual(g.storage, [roof])
        let model = try makeModel(g)
        XCTAssertNil(model.levelMoment)
        model.tapStorage(0)
        model.tapTownTile(Coord(1, 6))
        let moment = try XCTUnwrap(model.levelMoment)
        XCTAssertEqual(moment.level, 2)
        XCTAssertEqual(moment.lines, [
            "The Warehouse blueprint is free to build.", "The Flour sack has arrived.", "The Flower basket has arrived.",
            EnergyText.started,
        ])
        XCTAssertFalse(moment.energyRefilled)
        XCTAssertNil(model.notice)
        XCTAssertEqual(model.feels, [])
        model.closeLevelMoment()
        XCTAssertEqual(model.energyPulse, 0, "energy turned on, it was not refilled, so nothing pulses")
        XCTAssertEqual(
            model.notice?.text,
            "Cottage finished! Town level 2! The Warehouse blueprint is free to build. The Flour sack has arrived. The Flower basket has arrived. Energy is on: each tap uses 1, and 1 comes back every 2 min."
        )
        let sack = try cell(of: .bakery, in: model)
        let basket = try cell(of: .garden, in: model)
        XCTAssertEqual(model.feels.map(\.event), [
            .buildingFinished(id: id),
            .generatorLanded(chain: .bakery, at: sack),
            .generatorLanded(chain: .garden, at: basket),
            .energyStarted,
        ])
    }

    // MARK: Behind another cover

    func testALevelReachedWhileTheShopIsOpenShowsItsCardWhenTheShopCloses() throws {
        let (model, id) = try modelWithThirdCottageBuilding()
        model.setCovered(true)
        clock.now = clock.now.addingTimeInterval(901)
        model.catchUp()
        XCTAssertNil(model.levelMoment, "a card would show behind the sheet")
        XCTAssertNil(model.notice)
        model.setCovered(false)
        XCTAssertEqual(model.levelMoment?.level, 2, "the card comes first")
        XCTAssertEqual(model.levelMoment?.lines, level2Lines)
        XCTAssertTrue(model.isScreenCovered)
        XCTAssertNil(model.notice, "then the banner")
        XCTAssertEqual(model.feels, [])
        model.closeLevelMoment()
        XCTAssertEqual(
            model.notice?.text,
            "Cottage finished! Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived."
        )
        XCTAssertEqual(model.feels.first?.event, .buildingFinished(id: id))
        XCTAssertEqual(model.energyPulse, 1)
    }

    func testTwoLevelsReachedUnderOneCoverMakeOneCardForTheHighest() throws {
        // Level 2 from the third cottage, then two Park beds: 6 + 10 = 16 points, level 3. All while the Shop is open.
        let (model, _) = try modelWithThirdCottageBuilding(storage: [parkBed, parkBed])
        model.setCovered(true)
        clock.now = clock.now.addingTimeInterval(901)
        model.catchUp()
        placeParkBed(0, at: Coord(7, 9), in: model)
        placeParkBed(0, at: Coord(6, 9), in: model)
        XCTAssertEqual(model.state.townLevel.level, 3)
        XCTAssertNil(model.levelMoment)
        model.setCovered(false)
        let moment = try XCTUnwrap(model.levelMoment)
        XCTAssertEqual(moment.level, 3)
        XCTAssertEqual(moment.lines, level2Lines + ["The Town Hall blueprint is free to build."], "each line once")
        XCTAssertTrue(moment.energyRefilled)
        XCTAssertNil(model.notice)
        model.closeLevelMoment()
        XCTAssertNil(model.levelMoment, "one card, not two")
        XCTAssertEqual(
            model.notice?.text,
            "Cottage finished! Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived. Town level 3! Energy refilled. The Town Hall blueprint is free to build."
        )
        XCTAssertEqual(model.energyPulse, 1)
    }

    func testALevelReachedWhileACardShowsGetsItsOwnCardAfterIt() throws {
        let (model, _) = try modelWithThirdCottageBuilding(storage: [parkBed, parkBed])
        clock.now = clock.now.addingTimeInterval(901)
        model.catchUp()
        let first = try XCTUnwrap(model.levelMoment)
        XCTAssertEqual(first.level, 2)
        placeParkBed(0, at: Coord(7, 9), in: model)
        placeParkBed(0, at: Coord(6, 9), in: model)
        XCTAssertEqual(model.levelMoment, first, "the card showing does not change under the player")
        model.closeLevelMoment()
        let second = try XCTUnwrap(model.levelMoment)
        XCTAssertEqual(second.level, 3)
        XCTAssertEqual(second.lines, ["Energy refilled.", "The Town Hall blueprint is free to build."])
        XCTAssertNotEqual(second.id, first.id)
        XCTAssertNil(model.notice, "the banner still waits")
        XCTAssertEqual(model.energyPulse, 1)
        model.closeLevelMoment()
        XCTAssertEqual(
            model.notice?.text,
            "Cottage finished! Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived. Town level 3! Energy refilled. The Town Hall blueprint is free to build."
        )
        XCTAssertEqual(model.energyPulse, 2)
        XCTAssertFalse(model.isScreenCovered)
    }

    // MARK: A new game

    func testANewGameDropsTheCardAndUncoversTheScreen() throws {
        let (model, _) = try modelWithThirdCottageBuilding()
        clock.now = clock.now.addingTimeInterval(901)
        model.catchUp()
        XCTAssertNotNil(model.levelMoment)
        model.newGame()
        XCTAssertNil(model.levelMoment)
        XCTAssertFalse(model.isScreenCovered)
        XCTAssertNil(model.notice, "the old town's news is not told")
        XCTAssertEqual(model.feels, [])
        model.closeLevelMoment()
        XCTAssertEqual(model.energyPulse, 0, "closing with no card does nothing")
        model.tapCell(Coord(2, 4))
        model.tapCell(Coord(4, 4))
        XCTAssertEqual(model.notice?.text, "New piece: Plank!", "banners show at once again")
    }

    func testANewGameDropsALevelThatWaitedBehindASheet() throws {
        let (model, _) = try modelWithThirdCottageBuilding()
        model.setCovered(true)
        clock.now = clock.now.addingTimeInterval(901)
        model.catchUp()
        model.newGame()
        model.setCovered(false)
        XCTAssertNil(model.levelMoment, "the old town's level does not show in the new game")
        XCTAssertNil(model.notice)
        XCTAssertFalse(model.isScreenCovered)
    }
}
```

In `AppTests/GameModelNotesTests.swift`, replace (line 257):

```swift
    func testTheCardAsksInTheSpecsWords() {
```

with:

```swift
    func testALevelReachedUnderTheNotesCardShowsItsLevelCardAfterTheAnswer() throws {
        // The second cottage is being built when the third's last part goes in, so the third waits for a builder, which
        // opens the notes card. A day later both have finished: 3 cottages, level 2, found while the card still asks.
        var g = gameWithFirstCottage()
        addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        addBlueprint(.cottage, at: Coord(4, 0), partsIn: 3, to: &g)
        let model = try makeModel(g)
        model.tapStorage(0)
        model.tapTownTile(Coord(4, 0))
        XCTAssertTrue(model.isAskingAboutNotes)
        clock.now = clock.now.addingTimeInterval(86_400)
        model.catchUp()
        XCTAssertNil(model.levelMoment, "the level card does not open over the notes card")
        model.answerNotesAsk(yes: false)
        XCTAssertEqual(model.levelMoment?.level, 2, "it opens when the notes card closes")
        XCTAssertEqual(model.notice?.text, "All parts are in. The cottage waits for a builder.", "the news still waits")
        model.closeLevelMoment()
        XCTAssertEqual(
            model.notice?.text,
            "2 buildings finished! Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived."
        )
    }

    func testTheCardAsksInTheSpecsWords() {
```

- [ ] **Step 2: Regenerate the project and see the tests fail**

A new test file was added, so run:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate
```
Expected: `Created project at /Users/flynnkavanaugh/Documents/GitHub/mergevale/Mergevale.xcodeproj`.

Then run:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/GameModelLevelMomentTests -only-testing:MergevaleTests/GameModelNotesTests 2>&1 | tail -30
```
Expected: the test target does not build. The tail lists `Value of type 'GameModel' has no member 'levelMoment'`, `Value of type 'GameModel' has no member 'closeLevelMoment'` and `Value of type 'GameModel' has no member 'energyPulse'` (several times each), then `Testing cancelled because the build failed.` and `** TEST FAILED **`.

- [ ] **Step 3: Create the level moment type**

Create `App/Feel/LevelMoment.swift`:

```swift
/// The New town level card (phase 5 spec section 4.1, decision D4). It is stored state, not a feel event, so it survives
/// the launch catch-up (which runs before any view exists) and can wait behind a sheet. While it shows it covers the
/// screen, so the "Town level N!" banner waits until it closes (phase 5 spec section 5.2: the level moment first, then the
/// banners).
struct LevelMoment: Equatable, Identifiable, Sendable {
    /// Counts up for each card, so a card that follows another right away still changes the id the views watch.
    let id: Int
    /// The town level reached; the highest one when one catch-up crossed two.
    let level: Int
    /// What the level brought, one sentence each (unlocks, arrivals, "Energy refilled."), without "Town level N!".
    let lines: [String]
    /// True when the level filled energy that was already on, so the energy count pulses when the card closes (decision
    /// D5).
    let energyRefilled: Bool
}
```

Then regenerate the project for the new file:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate
```
Expected: `Created project at /Users/flynnkavanaugh/Documents/GitHub/mergevale/Mergevale.xcodeproj`.

- [ ] **Step 4: Add the card's stored state**

In `App/Model/GameModel.swift`, replace (lines 28 to 29):

```swift
    /// True while the game's own card asks whether to send notes (phase 4 spec section 5.2).
    private(set) var isAskingAboutNotes = false
```

with:

```swift
    /// True while the game's own card asks whether to send notes (phase 4 spec section 5.2).
    private(set) var isAskingAboutNotes = false
    /// The New town level card while it shows, nil otherwise (phase 5 spec section 4.1, decision D4). It covers the screen
    /// like a sheet: news found meanwhile waits until `closeLevelMoment()`.
    private(set) var levelMoment: LevelMoment?
    /// A level reached while something else covered the screen, shown as the card when that cover closes.
    @ObservationIgnored private var heldLevel: LevelMoment?
    /// The id of the newest level card.
    @ObservationIgnored private var levelCount = 0
    /// Counts up each time a level card that refilled energy closes, so the energy count pulses then (decision D5). Never
    /// reset, not even by a new game, so a view keyed on it never pulses for nothing.
    private(set) var energyPulse = 0
```

In `App/Model/GameModel.swift`, replace (lines 66 to 69, the doc comment of `isCovered`):

```swift
    /// True while something covers the screen: the Shop sheet, the Build menu or the Start over question (the views say so
    /// through `setCovered`), the notes card, or the system's prompt after it. Every catch-up then (one with no tap, like a
    /// build ending, and the one before an action) keeps its news in `heldNews` instead of showing it under the cover,
    /// where it would time out unseen. Worked out in `updateCover`.
```

with:

```swift
    /// True while something covers the screen: the Shop sheet, the Build menu or the Start over question (the views say so
    /// through `setCovered`), the notes card, the system's prompt after it, or the level card (phase 5 decision D4). Every
    /// catch-up then (one with no tap, like a build ending, and the one before an action) keeps its news in `heldNews`
    /// instead of showing it under the cover, where it would time out unseen. Worked out in `updateCover`.
```

- [ ] **Step 5: Split the milestone sentences and record levels**

In `App/Model/GameModel.swift`, replace (lines 309 to 317, the body of `milestoneText`; its doc comment above stays):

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

with:

```swift
    private func milestoneText(_ news: MilestoneNews) -> String? {
        let sentences = news.levels.map { "Town level \($0)!" } + milestoneLines(news)
        return sentences.isEmpty ? nil : sentences.joined(separator: " ")
    }

    /// The milestone sentences that follow the levels, in banner order: "Energy refilled.", the blueprints that are free
    /// now, the generators that arrived, then the sentence that energy is on. The level card shows them one per line
    /// (phase 5 decision D4).
    private func milestoneLines(_ news: MilestoneNews) -> [String] {
        let refilled = news.energyRefilled ? [EnergyText.refilled] : []
        let free = news.unlocked.map { "The \(Catalog.building($0).name) blueprint is free to build." }
        let arrived = news.landed.map { "The \(Catalog.generator($0.chain).name) has arrived." }
        let started = news.energyStarted ? [EnergyText.started] : []
        return refilled + free + arrived + started
    }
```

In `App/Model/GameModel.swift`, replace (lines 335 to 338, `feelEvents(_: MilestoneNews)` from Task 3):

```swift
    private func feelEvents(_ news: MilestoneNews) -> [FeelEvent] {
        Self.landedFeels(news.landed)
            + (news.energyStarted ? [FeelEvent.energyStarted] : [])
    }
```

with:

```swift
    private func feelEvents(_ news: MilestoneNews) -> [FeelEvent] {
        Self.landedFeels(news.landed)
            + (news.energyStarted ? [FeelEvent.energyStarted] : [])
    }

    /// Makes the New town level card for the levels in `news` (phase 5 decision D4): one card for the highest level, with
    /// every line. With nothing covering the screen it shows at once and becomes the cover, so the banner and the feel
    /// events found with it wait until it closes. Under another cover (a sheet, the notes card, a card already showing) it
    /// waits in `heldLevel`, and a second level found meanwhile joins it: one card for the highest level, every line once.
    /// Nothing happens when no level was reached. Every news path calls it before it logs or tells anything.
    private func recordLevels(_ news: MilestoneNews) {
        guard let reached = news.levels.max() else { return }
        levelCount += 1
        var level = reached
        var lines = milestoneLines(news)
        var refilled = news.energyRefilled
        if let waiting = heldLevel {
            level = max(waiting.level, level)
            lines = waiting.lines + lines.filter { !waiting.lines.contains($0) }
            refilled = refilled || waiting.energyRefilled
        }
        let moment = LevelMoment(id: levelCount, level: level, lines: lines, energyRefilled: refilled)
        if isCovered {
            heldLevel = moment
        } else {
            levelMoment = moment
            updateCover()
        }
    }
```

`recordLevels` raises the cover through `updateCover()`, never by setting `isCovered` itself, so `isScreenCovered` and `noticeIDAtCover` stay right. It runs inside `catchUp(at:)`, before `catchUp()` and `caughtUpNow()` look at `isCovered`, so they hold the level banner in `heldNews` exactly as they do under a sheet. A banner an action then shows under the card (for example "The cottage is being built. Ready in 15 min.") is joined after the held news when the card closes if it is still showing, by the code `updateCover` already has.

- [ ] **Step 6: Close the card, and count it as a cover**

In `App/Model/GameModel.swift`, replace (lines 212 to 216, the doc comment and first line of `updateCover` from Task 3):

```swift
    /// Works out `isCovered` (and its observed copy `isScreenCovered`) from the views, the notes card and the system
    /// prompt. When nothing covers the screen any more, the feel events that waited are logged and the news that waited
    /// is told, so the sound, the haptic and the banner come together (phase 5 decision D3).
    private func updateCover() {
        let covered = viewCovered || isAskingAboutNotes || awaitingSystemAnswer
```

with:

```swift
    /// The level card closed: its Continue button, a tap or the escape gesture (phase 5 spec section 4.1). A refill pulses
    /// the energy count now that it can be seen (decision D5), and what waited behind the card follows: a level card that
    /// waited, or the feel events and the banner.
    func closeLevelMoment() {
        guard let moment = levelMoment else { return }
        levelMoment = nil
        if moment.energyRefilled {
            energyPulse += 1
        }
        updateCover()
    }

    /// Works out `isCovered` (and its observed copy `isScreenCovered`) from the views, the notes card, the system prompt
    /// and the level card. A level that waited behind another cover becomes the card first (decision D4), and the news
    /// keeps waiting behind it. When nothing covers the screen any more, the feel events that waited are logged and the
    /// news that waited is told, so the sound, the haptic and the banner come together (phase 5 decision D3).
    private func updateCover() {
        let otherCover = viewCovered || isAskingAboutNotes || awaitingSystemAnswer
        if !otherCover, levelMoment == nil, let waiting = heldLevel {
            heldLevel = nil
            levelMoment = waiting
        }
        let covered = otherCover || levelMoment != nil
```

The rest of `updateCover` stays as Task 3 left it. A waiting level becomes the card on the same pass, so `covered` stays true and neither `heldFeels` nor `heldNews` is let out until that card closes too.

In `App/Model/GameModel.swift`, replace (lines 198 to 202, the end of `newGame()` as Task 3 left it):

```swift
        feels = []
        heldFeels = []
        unseenSentCount = 0
        save()
    }
```

with:

```swift
        feels = []
        heldFeels = []
        levelMoment = nil
        heldLevel = nil
        unseenSentCount = 0
        // The level card no longer covers the screen. Nothing waits any more, so this only works out the cover again.
        updateCover()
        save()
    }
```

`levelCount` is not reset, so a card in the new game never reuses an id.

- [ ] **Step 7: Make the card from all three news paths**

In `App/Model/GameModel.swift`, replace (lines 574 to 579, the end of `catchUp(at:)`):

```swift
        if state != before {
            save()
        }
        emit(caughtUp: feelEvents(news))
        return newsText(news)
    }
```

with:

```swift
        if state != before {
            save()
        }
        recordLevels(news.milestones)
        emit(caughtUp: feelEvents(news))
        return newsText(news)
    }
```

In `App/Model/GameModel.swift`, replace (lines 557 to 558, in the doc comment of `catchUp()`):

```swift
    /// milestones are handed out. What happened becomes one banner; the game is saved when anything changed. While a sheet
    /// or dialog covers the screen the banner waits until it closes (see `setCovered`).
```

with:

```swift
    /// milestones are handed out. What happened becomes one banner; the game is saved when anything changed. While a
    /// sheet, a dialog or the level card covers the screen the banner waits until it closes (see `setCovered`).
```

In `App/Model/GameModel.swift`, replace (lines 905 to 910, `show`):

```swift
    private func show(_ kind: Notice.Kind, _ text: String) {
        let full = catchUpText.map { "\($0) \(text)" } ?? text
        catchUpText = nil
        noticeCount += 1
        notice = Notice(id: noticeCount, kind: kind, text: full)
    }
```

with:

```swift
    private func show(_ kind: Notice.Kind, _ text: String) {
        let full = catchUpText.map { "\($0) \(text)" } ?? text
        catchUpText = nil
        noticeCount += 1
        notice = Notice(id: noticeCount, kind: kind, text: full)
    }

    /// Tells news that an action found itself (the first cottage's instant finish, a Park bed's Charm): a banner now, or,
    /// while something covers the screen (the level card included), held with the other news until `updateCover` tells
    /// it as town news (phase 5 decision D4). Like `show`, it puts the text the action's catch-up showed first and uses
    /// it up, so the banner after the card reads as it would have with no card.
    private func tell(_ kind: Notice.Kind, _ text: String) {
        guard isCovered else {
            show(kind, text)
            return
        }
        let full = catchUpText.map { "\($0) \(text)" } ?? text
        catchUpText = nil
        heldNews = joinedOptional(heldNews, full)
    }
```

In `App/Model/GameModel.swift`, replace (lines 808 to 811, `putProducer`):

```swift
        case .decorPlaced(_, let news):
            save()
            emit(caughtUp: feelEvents(news))
            if let text = milestoneText(news) { show(.townNews, text) }
```

with:

```swift
        case .decorPlaced(_, let news):
            save()
            recordLevels(news)
            emit(caughtUp: feelEvents(news))
            if let text = milestoneText(news) { tell(.townNews, text) }
```

In `App/Model/GameModel.swift`, replace (lines 828 to 830, `putPart`):

```swift
                // The town's first cottage takes no time, so it is finished already.
                emit(caughtUp: feelEvents(found))
                if let text = newsText(found) { show(.townNews, text) }
```

with:

```swift
                // The town's first cottage takes no time, so it is finished already.
                recordLevels(found.milestones)
                emit(caughtUp: feelEvents(found))
                if let text = newsText(found) { tell(.townNews, text) }
```

`tell` carries `catchUpText` into the held news the way `show` puts it in front of a banner: when one tap's catch-up shows "Cottage finished!" and its Park bed then reaches level 3, the banner after the card still reads "Cottage finished! Town level 3! ..." (tested by `testAParkBedLevelAfterAFinishTheTapFoundKeepsTheFinishInTheBannerAfterTheCard`).

- [ ] **Step 8: Run the new tests and see them pass**

Run:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/GameModelLevelMomentTests -only-testing:MergevaleTests/GameModelNotesTests 2>&1 | tail -30
```
Expected: `Executed 27 tests, with 0 failures (0 unexpected)` (12 in GameModelLevelMomentTests, 15 in GameModelNotesTests) and `** TEST SUCCEEDED **`.

- [ ] **Step 9: Run every app test and see the 10 old level assertions fail**

Run:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test 2>&1 | grep -oE 'error: -\[MergevaleTests\.[A-Za-z0-9]+ [A-Za-z0-9]+\]' | sort -u
```
This is the all-tests command from 5a-tasks.md with a filter in place of `tail -30`, so all 10 failing test names fit in the output.
Expected: exactly these 10 lines (11 failed assertions in 10 tests; `testAParkBedThatReachesALevelShowsTheLevelNews` fails on both its `.kind` and its text), and nothing else fails:
```
error: -[MergevaleTests.GameModelBakeryTests testTheThirdCottageBannerSaysTheWarehouseBlueprintIsFree]
error: -[MergevaleTests.GameModelBuildTests testAMilestoneFoundBeforeAPartGoesInIsNotLost]
error: -[MergevaleTests.GameModelBuildTests testAVersion4SaveTellsItsTownLevelOnce]
error: -[MergevaleTests.GameModelBuildTests testBuyingTheWarehouseBlueprintSpendsNothingWhenTheLastCottageFreedIt]
error: -[MergevaleTests.GameModelBuildTests testCatchUpPastThreeBuildsCountsThem]
error: -[MergevaleTests.GameModelBuildTests testCatchUpPastTwoBuildsOfTheSameKindCountsThem]
error: -[MergevaleTests.GameModelBuildTests testMilestoneSentencesTellTheLevelThenFreedBlueprintsThenArrivals]
error: -[MergevaleTests.GameModelEnergyTests testANewLevelSaysEnergyRefilledRightAfterTheLevel]
error: -[MergevaleTests.GameModelGardenTests testAParkBedThatReachesALevelShowsTheLevelNews]
error: -[MergevaleTests.GameModelGardenTests testLevel3FreesTheTownHallBlueprint]
```
Each fails because `notice` is still nil (for example `XCTAssertEqual failed: ("nil") is not equal to ("Optional("2 buildings finished! Town level 2! ...")")`): the banner now waits behind the card.

- [ ] **Step 10: Close the card first in the 10 old assertions**

Each test reaches a level and then reads the banner, which now waits behind the card; each one closes the card before its first read of `notice` (old -> new).

1. In `AppTests/GameModelBakeryTests.swift` (`testTheThirdCottageBannerSaysTheWarehouseBlueprintIsFree`, lines 422 to 428), replace (old):

```swift
        clock.now = clock.now.addingTimeInterval(86_400)
        model.catchUp()
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(
            model.notice?.text,
            "Cottage finished! Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived."
        )
```

with (new):

```swift
        clock.now = clock.now.addingTimeInterval(86_400)
        model.catchUp()
        model.closeLevelMoment()
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(
            model.notice?.text,
            "Cottage finished! Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived."
        )
```

2. In `AppTests/GameModelEnergyTests.swift` (`testANewLevelSaysEnergyRefilledRightAfterTheLevel`, lines 139 to 141), replace (old):

```swift
        XCTAssertEqual(model.state.energy?.points, 100)
        let text = model.notice?.text ?? "no banner"
        XCTAssertTrue(text.hasPrefix("Town level 2! Energy refilled. "), text)
```

with (new):

```swift
        XCTAssertEqual(model.state.energy?.points, 100)
        model.closeLevelMoment()
        let text = model.notice?.text ?? "no banner"
        XCTAssertTrue(text.hasPrefix("Town level 2! Energy refilled. "), text)
```

3. In `AppTests/GameModelBuildTests.swift` (`testCatchUpPastTwoBuildsOfTheSameKindCountsThem`, lines 208 to 209), replace (old):

```swift
        model.catchUp()
        XCTAssertEqual(model.notice?.text, "2 buildings finished! Town level 2! Energy refilled. The Flower basket has arrived.")
```

with (new):

```swift
        model.catchUp()
        model.closeLevelMoment()
        XCTAssertEqual(model.notice?.text, "2 buildings finished! Town level 2! Energy refilled. The Flower basket has arrived.")
```

4. In `AppTests/GameModelBuildTests.swift` (`testCatchUpPastThreeBuildsCountsThem`, lines 220 to 221), replace (old):

```swift
        model.catchUp()
        XCTAssertEqual(model.notice?.text, "3 buildings finished! Town level 2! Energy refilled. The Flower basket has arrived.")
```

with (new):

```swift
        model.catchUp()
        model.closeLevelMoment()
        XCTAssertEqual(model.notice?.text, "3 buildings finished! Town level 2! Energy refilled. The Flower basket has arrived.")
```

5. In `AppTests/GameModelBuildTests.swift` (`testAMilestoneFoundBeforeAPartGoesInIsNotLost`, lines 363 to 367), replace (old):

```swift
        model.tapTownTile(Coord(0, 0))
        XCTAssertEqual(
            model.notice?.text,
            "2 buildings finished! Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived. The cottage is being built. Ready in 15 min."
        )
```

with (new):

```swift
        model.tapTownTile(Coord(0, 0))
        model.closeLevelMoment()
        XCTAssertEqual(
            model.notice?.text,
            "2 buildings finished! Town level 2! Energy refilled. The Warehouse blueprint is free to build. The Flower basket has arrived. The cottage is being built. Ready in 15 min."
        )
```

6. In `AppTests/GameModelBuildTests.swift` (`testBuyingTheWarehouseBlueprintSpendsNothingWhenTheLastCottageFreedIt`, lines 449 to 451), replace (old):

```swift
        XCTAssertEqual(model.state.coins, 500, "it was free by then")
        XCTAssertTrue(model.state.owns(.warehouse))
        XCTAssertEqual(
```

with (new):

```swift
        XCTAssertEqual(model.state.coins, 500, "it was free by then")
        XCTAssertTrue(model.state.owns(.warehouse))
        model.closeLevelMoment()
        XCTAssertEqual(
```

7. In `AppTests/GameModelBuildTests.swift` (`testMilestoneSentencesTellTheLevelThenFreedBlueprintsThenArrivals`, lines 541 to 545), replace (old):

```swift
        let model = try makeModel(g)
        XCTAssertEqual(
            model.notice?.text,
            "Town level 2! The Warehouse blueprint is free to build. The Flour sack has arrived. The Flower basket has arrived. Energy is on: each tap uses 1, and 1 comes back every 2 min."
        )
```

with (new):

```swift
        let model = try makeModel(g)
        model.closeLevelMoment()
        XCTAssertEqual(
            model.notice?.text,
            "Town level 2! The Warehouse blueprint is free to build. The Flour sack has arrived. The Flower basket has arrived. Energy is on: each tap uses 1, and 1 comes back every 2 min."
        )
```

8. In `AppTests/GameModelBuildTests.swift` (`testAVersion4SaveTellsItsTownLevelOnce`, lines 569 to 570), replace (old):

```swift
        let first = GameModel(saveURL: saveURL, clock: { clock.now })
        XCTAssertEqual(first.notice?.text, "Town level 2! The Flower basket has arrived. Energy is on: each tap uses 1, and 1 comes back every 2 min.", "the Warehouse is owned already")
```

with (new):

```swift
        let first = GameModel(saveURL: saveURL, clock: { clock.now })
        first.closeLevelMoment()
        XCTAssertEqual(first.notice?.text, "Town level 2! The Flower basket has arrived. Energy is on: each tap uses 1, and 1 comes back every 2 min.", "the Warehouse is owned already")
```

The second model made later in that test reads `levelReached` 2 from the save, so it makes no card and its `XCTAssertNil(second.notice, "told once")` stays true.

9. In `AppTests/GameModelGardenTests.swift` (`testLevel3FreesTheTownHallBlueprint`, lines 112 to 113), replace (old):

```swift
        model.catchUp()
        XCTAssertEqual(model.notice?.text, "Cottage finished! Town level 3! Energy refilled. The Town Hall blueprint is free to build.")
```

with (new):

```swift
        model.catchUp()
        model.closeLevelMoment()
        XCTAssertEqual(model.notice?.text, "Cottage finished! Town level 3! Energy refilled. The Town Hall blueprint is free to build.")
```

10. In `AppTests/GameModelGardenTests.swift` (`testAParkBedThatReachesALevelShowsTheLevelNews`, lines 172 to 174), replace (old):

```swift
        model.tapTownTile(Coord(7, 9))
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(model.notice?.text, "Town level 3! Energy refilled. The Town Hall blueprint is free to build.")
```

with (new):

```swift
        model.tapTownTile(Coord(7, 9))
        model.closeLevelMoment()
        XCTAssertEqual(model.notice?.kind, .townNews)
        XCTAssertEqual(model.notice?.text, "Town level 3! Energy refilled. The Town Hall blueprint is free to build.")
```

- [ ] **Step 11: Run every app test and see them pass**

Run:
```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test 2>&1 | tail -30
```
Expected: `Executed 325 tests, with 0 failures (0 unexpected)` (312 after Task 3, plus 13: 12 in GameModelLevelMomentTests and 1 in GameModelNotesTests) and `** TEST SUCCEEDED **`.

- [ ] **Step 12: Commit**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Feel/LevelMoment.swift App/Model/GameModel.swift AppTests/GameModelLevelMomentTests.swift AppTests/GameModelNotesTests.swift AppTests/GameModelBakeryTests.swift AppTests/GameModelEnergyTests.swift AppTests/GameModelBuildTests.swift AppTests/GameModelGardenTests.swift && git commit -m "App: New town level card as a cover (held banners, held levels, energy pulse)" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```
Expected: one commit with 8 files changed; `git status --short` shows nothing afterwards (Mergevale.xcodeproj and App/Info.plist are ignored and never staged).


