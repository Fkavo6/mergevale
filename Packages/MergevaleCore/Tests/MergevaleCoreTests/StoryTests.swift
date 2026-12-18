import Foundation
import MergevaleCore
import XCTest

/// The scenes' conditions, the tutorial's steps and the story in the save (phase 5 spec sections 5.2 to 5.4 and 7).
final class StoryTests: XCTestCase {
    private let t0 = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private let wall = Item(chain: .lumber, tier: 6)
    private let loaf = Item(chain: .bakery, tier: 4)

    private func building(_ kind: BuildingKind, id: Int, finished: Bool = true) -> Building {
        var b = Building(id: id, kind: kind, origin: Coord(0, 0))
        b.parts = b.spec.parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        b.isFinished = finished
        if finished { b.earningSince = t0 } else { b.buildEndsAt = t0.addingTimeInterval(600) }
        return b
    }

    /// A game with these finished buildings and these being built, with nothing seen.
    private func game(_ finished: [BuildingKind], building underWay: [BuildingKind] = [], made: Set<Item> = []) -> GameState {
        var g = GameState.newGame()
        g.story.seen = []
        g.discovered.formUnion(made)
        for kind in finished { g.town.buildings.append(building(kind, id: g.town.buildings.count + 1)) }
        for kind in underWay { g.town.buildings.append(building(kind, id: g.town.buildings.count + 1, finished: false)) }
        g.town.nextBuildingID = g.town.buildings.count + 1
        return g
    }

    /// Plays every due scene, as the app does, and returns them in order.
    private func playAll(_ g: inout GameState) -> [StoryScene] {
        var played: [StoryScene] = []
        while let scene = g.dueScene {
            played.append(scene)
            g.markSeen(scene)
        }
        return played
    }

    // MARK: Scenes

    func testANewGameStartsWithTheArrivalAndPlaysItOnce() {
        var g = GameState.newGame()
        XCTAssertEqual(playAll(&g), [.arrival])
        XCTAssertNil(g.dueScene)
    }

    func testEachSceneIsDueForItsOwnTown() {
        let c = BuildingKind.cottage
        let cases: [(StoryScene, GameState, GameState)] = [
            (.firstTopPiece, game([], made: [wall]), game([])),
            (.bakerArrives, game([c]), game([])),
            (.secondCottageStarted, game([c], building: [c]), game([c, c])),
            (.shopkeeperArrives, game([c, c]), game([c], building: [c])),
            (.firstLoaf, game([c], made: [loaf]), game([c])),
            (.ovenPlaced, game([.oven]), game([c], made: [Item(chain: .bakery, tier: 6)])),
            (.gardenerArrives, game([c, c, c]), game([c, c])),
            (.firstParkBed, game([.parkbed]), game([c, c, c])),
            (.warehouseStarted, game([c], building: [.warehouse]), game([c, .warehouse])),
            (.townHallStarted, game([c, c, c], building: [.townhall]), game([c, c, c, .townhall])),
            (.bell, game([.townhall]), game([], building: [.townhall])),
        ]
        for (scene, holds, doesNot) in cases {
            XCTAssertTrue(holds.conditionHolds(for: scene), "\(scene)")
            XCTAssertFalse(doesNot.conditionHolds(for: scene), "\(scene)")
        }
    }

    func testAStartedBuildWhoseMomentPassedIsNotDue() {
        // The second cottage started and finished while the app was closed: only Len's scene is left.
        var g = game([.cottage], building: [.cottage])
        g.story.seen = [.welcomeBack, .arrival, .bakerArrives]
        var later = g
        later.catchUp(now: t0.addingTimeInterval(700))
        XCTAssertEqual(g.dueScene, .secondCottageStarted)
        XCTAssertEqual(later.dueScene, .shopkeeperArrives)
    }

    func testOnlyTheBellWaitsForTheFirstSixLinesAndLevel3() {
        let c = BuildingKind.cottage
        let six: [BuildingKind] = [c, c, c, .oven, .parkbed, .warehouse]
        XCTAssertFalse(game(six).conditionHolds(for: .onlyTheBell), "level 2")
        XCTAssertTrue(game(six + [.parkbed]).conditionHolds(for: .onlyTheBell))
        XCTAssertTrue(game(six + [.parkbed], building: [.townhall]).conditionHolds(for: .onlyTheBell))
        XCTAssertFalse(game(six + [.parkbed, .townhall]).conditionHolds(for: .onlyTheBell), "the bell rang")
        XCTAssertFalse(game([c, c, c, .parkbed, .parkbed, .warehouse]).conditionHolds(for: .onlyTheBell), "no oven")
    }

    func testTheEndingWaitsForEveryLineAndLevel3WhicheverComesLast() {
        let c = BuildingKind.cottage
        let all: [BuildingKind] = [c, c, c, .oven, .parkbed, .warehouse, .townhall]
        XCTAssertFalse(game(all).conditionHolds(for: .posterTrue), "every line, but level 2")
        XCTAssertTrue(game(all + [.parkbed]).conditionHolds(for: .posterTrue))
        // Each line coming last, at level 3: eight cottages alone reach it, so no bed is needed for the level.
        let manyCottages = Array(repeating: c, count: 8)
        for last in [BuildingKind.oven, .parkbed, .warehouse, .townhall] {
            let rest = manyCottages + [.oven, .parkbed, .warehouse, .townhall].filter { $0 != last }
            XCTAssertFalse(game(rest).conditionHolds(for: .posterTrue), "\(last) is missing")
            XCTAssertTrue(game(rest + [last]).conditionHolds(for: .posterTrue), "\(last) came last")
        }
    }

    func testTheBellAndTheEndingPlayOneAfterTheOther() {
        let c = BuildingKind.cottage
        var g = game([c, c, c, .oven, .parkbed, .parkbed, .warehouse, .townhall])
        g.story.seen = Set(StoryScene.allCases).subtracting([.bell, .posterTrue])
        XCTAssertEqual(playAll(&g), [.bell, .posterTrue])
    }

    func testTwoScenesDueTogetherPlayInTheStorysOrder() {
        let c = BuildingKind.cottage
        // The third cottage and the first bed finished while the app was closed.
        var garden = game([c, c, c, .parkbed])
        garden.story.seen = Set(StoryScene.allCases).subtracting([.gardenerArrives, .firstParkBed])
        XCTAssertEqual(playAll(&garden), [.gardenerArrives, .firstParkBed])

        // The Town Hall's last part went in when the first six lines and level 3 were already there.
        var hall = game([c, c, c, .oven, .parkbed, .parkbed, .warehouse], building: [.townhall])
        hall.story.seen = Set(StoryScene.allCases).subtracting([.townHallStarted, .onlyTheBell, .bell, .posterTrue])
        XCTAssertEqual(playAll(&hall), [.townHallStarted, .onlyTheBell])
    }

    // MARK: Tutorial

    func testTheTutorialFollowsThePlayer() {
        var rng = SeededRNG(seed: 1)
        var g = GameState.newGame()
        XCTAssertEqual(g.tutorialStep, .tapToolShed)
        g.tap(GameState.quarryCartStart, now: t0, rng: &rng)
        XCTAssertEqual(g.tutorialStep, .tapToolShed, "only the Tool shed ends the first step")
        g.tap(GameState.toolShedStart, now: t0, rng: &rng)
        XCTAssertEqual(g.tutorialStep, .mergeTwigs)
        g.move(from: Coord(2, 4), to: Coord(4, 4))
        XCTAssertEqual(g.tutorialStep, .handOverPlank)
    }

    func testAMergeBeforeTheFirstTapIsPassedOverLater() {
        var rng = SeededRNG(seed: 1)
        var g = GameState.newGame()
        g.move(from: Coord(2, 4), to: Coord(4, 4))
        XCTAssertEqual(g.tutorialStep, .tapToolShed)
        g.tap(GameState.toolShedStart, now: t0, rng: &rng)
        XCTAssertEqual(g.tutorialStep, .handOverPlank)
    }

    func testTheLastStepsFollowTheTown() {
        var g = GameState.newGame()
        g.story = StoryState(hasTappedToolShed: true, hasMerged: true)
        g.orders = OrderBook(delivered: [.mavis])
        XCTAssertEqual(g.tutorialStep, .makeTownPiece)
        g.discovered.insert(Item(chain: .roofing, tier: 6))
        XCTAssertEqual(g.tutorialStep, .sendToTown, "any top piece will do")
        g.storage = [wall]
        XCTAssertEqual(g.tutorialStep, .placeBlueprint)
        guard case .placed(let id) = g.placeBlueprint(.cottage, at: Coord(1, 6)) else { return XCTFail("no room") }
        XCTAssertEqual(g.tutorialStep, .fillBlueprint)
        _ = g.removeBlueprint(id)
        XCTAssertEqual(g.tutorialStep, .placeBlueprint, "a blueprint taken away has to go down again")
    }

    func testAFinishedCottageEndsTheTutorialWhateverWasSkipped() {
        XCTAssertNil(game([.cottage]).tutorialStep)
    }

    // MARK: Saves

    /// `g` as a version 6 save: no story and no orders.
    private func version6(_ g: GameState) throws -> GameState {
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(g)) as? [String: Any])
        object["version"] = 6
        object["story"] = nil
        object["orders"] = nil
        return try JSONDecoder().decode(GameState.self, from: JSONSerialization.data(withJSONObject: object))
    }

    func testTheStoryAndOrdersRoundTrip() throws {
        var g = game([.cottage])
        g.story = StoryState(seen: [.arrival, .bell], hasTappedToolShed: true, hasMerged: true)
        g.orders = OrderBook(
            open: [Order(id: 4, villager: .ada, item: Item(chain: .bakery, tier: 1), coins: 1, kind: .story)],
            nextID: 5,
            delivered: [.mavis, .tansy]
        )
        let back = try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(g))
        XCTAssertEqual(back, g)
        XCTAssertEqual(back.version, 7)
    }

    func testAVersion6TownIsWelcomedBackAndSkipsWhatItPassed() throws {
        var g = try version6(game([.cottage, .cottage], made: [wall]))
        XCTAssertNil(g.tutorialStep)
        XCTAssertEqual(g.orders, OrderBook(), "no story order counts as handed over")
        XCTAssertEqual(playAll(&g), [.welcomeBack])
    }

    func testAVersion6TownStillGetsTheScenesAhead() throws {
        var g = try version6(game([.cottage, .cottage], made: [wall]))
        g.markSeen(.welcomeBack)
        g.town.buildings.append(building(.cottage, id: 3))
        XCTAssertEqual(playAll(&g), [.gardenerArrives])
    }

    func testAFinishedOldTownGetsItsEndingAfterTheWelcomeBack() throws {
        let c = BuildingKind.cottage
        var g = try version6(game([c, c, c, .oven, .parkbed, .parkbed, .warehouse, .townhall], made: [wall, loaf]))
        XCTAssertEqual(playAll(&g), [.welcomeBack, .posterTrue])
    }

    func testAVersion6GameWithNoCottageStartsTheStoryAndPassesDoneSteps() throws {
        var fresh = try version6(GameState.newGame())
        XCTAssertEqual(fresh.tutorialStep, .tapToolShed)
        XCTAssertEqual(playAll(&fresh), [.arrival])

        var merged = GameState.newGame()
        merged.discovered = [Item(chain: .lumber, tier: 1), Item(chain: .lumber, tier: 2)]
        XCTAssertEqual(try version6(merged).story, StoryState(hasMerged: true), "the two starting Twigs merged")

        var further = merged
        further.discovered.insert(Item(chain: .stone, tier: 1))
        XCTAssertEqual(try version6(further).tutorialStep, .handOverPlank)
    }

    func testAStrangeOrderBookIsTidiedNotRefused() throws {
        var object = try XCTUnwrap(
            JSONSerialization.jsonObject(with: JSONEncoder().encode(GameState.newGame())) as? [String: Any]
        )
        func order(_ id: Int, tier: Int, coins: Int = 2) -> [String: Any] {
            ["id": id, "villager": "mavis", "item": ["chain": "lumber", "tier": tier], "coins": coins, "kind": "filler"]
        }
        object["orders"] = [
            "open": [order(3, tier: 6), order(7, tier: 2, coins: -5), order(7, tier: 3), order(8, tier: 4), order(9, tier: 5)],
            "nextID": -4,
            "delivered": ["tansy"],
        ] as [String: Any]
        let g = try JSONDecoder().decode(GameState.self, from: JSONSerialization.data(withJSONObject: object))
        XCTAssertEqual(g.orders.open.map(\.id), [7, 8], "no town piece, no second 7, and two at most")
        XCTAssertEqual(g.orders.open.first?.coins, 0)
        XCTAssertEqual(g.orders.nextID, 9)
        XCTAssertEqual(g.orders.delivered, [.tansy])
    }
}
