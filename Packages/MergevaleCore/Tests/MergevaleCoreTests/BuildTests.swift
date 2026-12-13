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

    // MARK: The last part starts a build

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

    // MARK: Every action catches up first

    // Each test below sets a build that ends unseen (the app was closed), then acts at a later moment. If the action did
    // not catch up first it would work on a town where that build is still under way. `amountWaiting` never catches up,
    // so a test that reads an amount calls `catchUp` at the read moment first: it changes nothing when the action already
    // caught up, and it is what shows the wrong answer when the action did not.

    /// A town whose second cottage (the returned id) is being built at `origin` and ends, unseen, at the returned moment.
    func gameWithASecondCottageBeingBuilt(at origin: Coord) -> (game: GameState, id: Int, ends: Date) {
        var g = gameWithFinishedCottage()
        let id = addFull(.cottage, at: origin, to: &g)
        g.catchUp(now: t0)
        XCTAssertEqual(g.town.building(id: id)?.buildState, .beingBuilt(endsAt: t0.addingTimeInterval(900)))
        return (g, id, t0.addingTimeInterval(900))
    }

    func testLayingRoadStartsEarningFromTheLayingAfterABuildEndedUnseen() {
        var (g, id, ends) = gameWithASecondCottageBeingBuilt(at: Coord(6, 0))  // touches no road
        let later = ends.addingTimeInterval(3600)
        g.town.roadStock = 1
        XCTAssertEqual(g.layRoad(at: Coord(5, 0), now: later), .laid)  // beside the cottage
        g.catchUp(now: later)
        XCTAssertEqual(g.amountWaiting(in: id, now: later), 20, "the hour before the road was laid earned nothing")
    }

    func testLiftingRoadPaysTheHourItWasThereAfterABuildEndedUnseen() {
        var (g, id, ends) = gameWithASecondCottageBeingBuilt(at: Coord(4, 7))
        g.town.roads = [Coord(3, 7)]  // the only road beside the cottage
        XCTAssertTrue(g.town.touchesRoad(g.town.building(id: id)!))
        let later = ends.addingTimeInterval(3600)
        XCTAssertEqual(g.liftRoad(at: Coord(3, 7), now: later), .lifted)
        let afterThat = ends.addingTimeInterval(7200)
        g.catchUp(now: afterThat)
        XCTAssertEqual(g.amountWaiting(in: id, now: afterThat), 30, "20 to start plus 10 for the hour on the road")
    }

    func testMovingABuildingOntoTheRoadStartsEarningFromTheMoveAfterABuildEndedUnseen() {
        var (g, id, ends) = gameWithASecondCottageBeingBuilt(at: Coord(4, 0))  // touches no road
        let later = ends.addingTimeInterval(3600)
        XCTAssertEqual(g.moveBuilding(id, to: Coord(4, 7), now: later), .moved)  // beside the road at (3,7)
        g.catchUp(now: later)
        XCTAssertEqual(g.amountWaiting(in: id, now: later), 20, "the hour before the move earned nothing")
    }

    func testTheLastPartStartsTheBuildWhenTheBuilderCameFreeNotAtTheEarlierEnd() {
        var (g, _, _) = gameWithASecondCottageBeingBuilt(at: Coord(4, 0))  // ends at t0 + 900
        g.ownedBlueprints.insert(.warehouse)
        guard case .placed(let warehouse) = g.placeBlueprint(.warehouse, at: Coord(0, 0)) else { return XCTFail() }
        g.storage = Catalog.building(.warehouse).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        while g.storage.count > 1 { _ = g.addPart(fromStorage: 0, now: t0.addingTimeInterval(60)) }
        XCTAssertEqual(g.town.building(id: warehouse)?.buildState, .blueprint)
        // The cottage ended unseen at t0 + 900, so the builder is free when the last part goes in at t0 + 2000.
        guard case .allPartsIn = g.addPart(fromStorage: 0, now: t0.addingTimeInterval(2000)) else { return XCTFail() }
        XCTAssertEqual(
            g.town.building(id: warehouse)?.buildState,
            .beingBuilt(endsAt: t0.addingTimeInterval(2000 + 3600)),
            "a builder that came free at t0 + 900 and was not asked until t0 + 2000 starts then, not at t0 + 900"
        )
    }

    func testPlacingAProducerFindsABuildThatEndedUnseenFinished() {
        var (g, id, ends) = gameWithASecondCottageBeingBuilt(at: Coord(4, 0))
        g.storage = [Item(chain: .bakery, tier: 6)]
        guard case .placed = g.placeProducer(fromStorage: 0, at: Coord(6, 6), now: ends.addingTimeInterval(60)) else {
            return XCTFail("the oven should be placed")
        }
        XCTAssertEqual(g.town.building(id: id)?.buildState, .finished)
    }

    func testBuyingAPieceFindsABuildThatEndedUnseenFinished() {
        var (g, id, ends) = gameWithASecondCottageBeingBuilt(at: Coord(4, 0))
        g.coins = 100
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        guard case .bought = g.buyPiece(Item(chain: .lumber, tier: 3), now: ends.addingTimeInterval(60), calendar: calendar) else {
            return XCTFail("the piece should be bought")
        }
        XCTAssertEqual(g.town.building(id: id)?.buildState, .finished)
    }
}
