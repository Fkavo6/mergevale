import Foundation
import XCTest
@testable import MergevaleCore

final class SaveUpgradeTests: XCTestCase {
    private let wall = #"{"item":{"_0":{"chain":"lumber","tier":6}}}"#
    private let twig = #"{"item":{"_0":{"tier":1,"chain":"lumber"}}}"#
    private let pebble = #"{"item":{"_0":{"chain":"stone","tier":1}}}"#
    private let shed = #"{"generator":{"_0":{"chain":"lumber"}}}"#
    private let cart = #"{"generator":{"_0":{"chain":"stone"}}}"#
    private let pit = #"{"generator":{"_0":{"chain":"roofing"}}}"#

    /// A phase 1 save: no version, town, storage or coins. `cells` maps a cell index (y * 7 + x) to its JSON.
    private func phase1Save(_ cells: [Int: String]) -> Data {
        let all = (0..<63).map { cells[$0] ?? "null" }.joined(separator: ",")
        let json = #"{"discovered":[{"chain":"lumber","tier":1},{"tier":6,"chain":"lumber"}],"board":{"cells":[\#(all)]}}"#
        return Data(json.utf8)
    }

    func testPhase1SaveLoadsWithItsBoardAndAddsTheClayPit() throws {
        let data = phase1Save([30: wall, 31: twig, 58: shed, 60: cart])
        let game = try JSONDecoder().decode(GameState.self, from: data)
        XCTAssertEqual(game.board[Coord(2, 4)], .item(Item(chain: .lumber, tier: 6)))
        XCTAssertEqual(game.board[Coord(3, 4)], .item(Item(chain: .lumber, tier: 1)))
        XCTAssertEqual(game.board[Coord(2, 8)], .generator(Generator(chain: .lumber)))
        XCTAssertEqual(game.board[Coord(4, 8)], .generator(Generator(chain: .stone)))
        XCTAssertEqual(game.board[Coord(3, 8)], .generator(Generator(chain: .roofing)))
        XCTAssertEqual(game.board.emptyCount, 63 - 5)
        XCTAssertEqual(game.discovered, [Item(chain: .lumber, tier: 1), Item(chain: .lumber, tier: 6)])
        XCTAssertEqual(game.town, Town())
        XCTAssertTrue(game.storage.isEmpty)
        XCTAssertEqual(game.coins, 0)
        XCTAssertTrue(game.pendingGenerators.isEmpty)
        XCTAssertEqual(game.version, 6)
    }

    func testClayPitTakesTheNearestEmptyCellWhenItsSpotIsTaken() throws {
        let data = phase1Save([59: pebble, 58: shed, 60: cart])
        let game = try JSONDecoder().decode(GameState.self, from: data)
        XCTAssertEqual(game.board[Coord(3, 8)], .item(Item(chain: .stone, tier: 1)))
        XCTAssertEqual(game.board[Coord(2, 7)], .generator(Generator(chain: .roofing)), "row 7 is nearest, smallest x first")
    }

    func testOnAFullBoardTheClayPitWaitsForAFreeCell() throws {
        var cells: [Int: String] = [:]
        for i in 0..<63 {
            cells[i] = pebble
        }
        var game = try JSONDecoder().decode(GameState.self, from: phase1Save(cells))
        XCTAssertEqual(game.pendingGenerators, [.roofing])
        XCTAssertEqual(game.board.emptyCount, 0)

        XCTAssertEqual(game.move(from: Coord(0, 0), to: Coord(1, 0)), .merged(into: Coord(1, 0), item: Item(chain: .stone, tier: 2), isNewDiscovery: true))
        XCTAssertEqual(game.landPendingGenerators(), [GeneratorLanding(chain: .roofing, at: Coord(0, 0))])
        XCTAssertTrue(game.pendingGenerators.isEmpty)
    }

    func testAPhase2SaveRoundTripsWithItsTown() throws {
        var game = GameState.newGame()
        game.storage = [Item(chain: .roofing, tier: 6)]
        game.coins = 12
        game.town.roadStock = 2
        _ = game.placeBlueprint(.cottage, at: Coord(0, 0))
        let data = try JSONEncoder().encode(game)
        let decoded = try JSONDecoder().decode(GameState.self, from: data)
        XCTAssertEqual(decoded, game)
        XCTAssertEqual(decoded.board[GameState.clayPitStart], .generator(Generator(chain: .roofing)))
    }

    func testAFinishedCottageWithAFractionalStartTimeRoundTrips() throws {
        let start = Date(timeIntervalSince1970: 2_000_000)
        let wallItem = Item(chain: .lumber, tier: 6)
        let foundation = Item(chain: .stone, tier: 6)
        let roof = Item(chain: .roofing, tier: 6)
        var game = GameState.newGame()
        game.storage = [wallItem, wallItem, foundation, roof]
        _ = game.placeBlueprint(.cottage, at: Coord(1, 8))
        let finishedAt = start.addingTimeInterval(0.25)
        for _ in 0..<4 {
            _ = game.addPart(fromStorage: 0, now: finishedAt)
        }
        XCTAssertEqual(game.town.buildings.first?.isFinished, true)
        XCTAssertEqual(game.town.buildings.first?.earningSince, finishedAt)
        let decoded = try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(game))
        XCTAssertEqual(decoded, game)
        XCTAssertEqual(decoded.town.buildings.first?.earningSince, finishedAt)
    }

    func testAWaitingGeneratorLandsAfterASendToTown() {
        let wallItem = Item(chain: .lumber, tier: 6)
        let wallCell = Coord(5, 3)
        var board = Board()
        for c in Board.allCoords {
            board[c] = .item(Item(chain: .stone, tier: 1))
        }
        board[wallCell] = .item(wallItem)
        var game = GameState(board: board, pendingGenerators: [.roofing])
        XCTAssertEqual(game.landPendingGenerators(), [], "the board is full, so it waits")
        XCTAssertEqual(game.sendToTown(from: wallCell), .sent(wallItem))
        XCTAssertEqual(game.landPendingGenerators(), [GeneratorLanding(chain: .roofing, at: wallCell)])
        XCTAssertEqual(game.board[wallCell], .generator(Generator(chain: .roofing)))
        XCTAssertTrue(game.pendingGenerators.isEmpty)
    }

    func testAPhase2SaveIsNotUpgradedAgain() throws {
        var game = GameState.newGame()
        game.board[GameState.clayPitStart] = nil
        let decoded = try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(game))
        XCTAssertNil(decoded.board[GameState.clayPitStart], "a version 2 save gets no second Clay pit")
        XCTAssertTrue(decoded.pendingGenerators.isEmpty)
    }

    /// A phase 2A save written by hand: version 2, with no `ownedBlueprints` or `shop` key. `cells` maps a cell index
    /// (y * 7 + x) to its JSON. With a cottage it holds a finished cottage (id 1, bubble 12) and a blueprint (id 2)
    /// with one Timber wall; without, the town has no buildings.
    private func phase2ASave(withCottage: Bool = true) -> Data {
        let onBoard = [30: twig, 58: shed, 59: pit, 60: cart]
        let cells = (0..<63).map { onBoard[$0] ?? "null" }.joined(separator: ",")
        let wallPart = #"{"chain":"lumber","tier":6}"#
        let foundationPart = #"{"chain":"stone","tier":6}"#
        let roofPart = #"{"chain":"roofing","tier":6}"#
        let cottage = #"{"id":1,"kind":"cottage","origin":{"x":1,"y":6},"parts":[\#(wallPart),\#(wallPart),\#(foundationPart),\#(roofPart)],"isFinished":true,"bubble":12,"earningSince":750000000}"#
        let blueprint = #"{"id":2,"kind":"cottage","origin":{"x":4,"y":6},"parts":[\#(wallPart)],"isFinished":false,"bubble":0}"#
        let buildings = withCottage ? "\(cottage),\(blueprint)" : ""
        let nextID = withCottage ? 3 : 1
        let roads = #"[{"x":3,"y":7},{"x":3,"y":8},{"x":3,"y":9}]"#
        let town = #"{"roads":\#(roads),"roadStock":2,"buildings":[\#(buildings)],"nextBuildingID":\#(nextID)}"#
        let discovered = #"[{"chain":"lumber","tier":1},{"chain":"lumber","tier":6},{"chain":"stone","tier":6},{"chain":"roofing","tier":6}]"#
        let json = #"{"version":2,"board":{"cells":[\#(cells)]},"discovered":\#(discovered),"town":\#(town),"storage":[\#(roofPart)],"coins":35,"pendingGenerators":[]}"#
        return Data(json.utf8)
    }

    func testA2ASaveLoadsUnchanged() throws {
        let game = try JSONDecoder().decode(GameState.self, from: phase2ASave())
        XCTAssertEqual(game.version, 6)
        XCTAssertEqual(game.coins, 35)
        XCTAssertEqual(game.storage, [Item(chain: .roofing, tier: 6)])
        XCTAssertEqual(game.town.roads, [Coord(3, 7), Coord(3, 8), Coord(3, 9)])
        XCTAssertEqual(game.town.roadStock, 2)
        XCTAssertEqual(game.town.buildings.map(\.id), [1, 2])
        XCTAssertEqual(game.town.building(id: 1)?.bubble, 12)
        XCTAssertEqual(game.town.building(id: 2)?.parts, [Item(chain: .lumber, tier: 6)])
        XCTAssertEqual(game.town.nextBuildingID, 3)
        let cottage = game.town.building(id: 1)
        XCTAssertEqual(cottage?.isFinished, true)
        XCTAssertEqual(cottage?.origin, Coord(1, 6))
        XCTAssertEqual(cottage?.parts, [
            Item(chain: .lumber, tier: 6), Item(chain: .lumber, tier: 6),
            Item(chain: .stone, tier: 6), Item(chain: .roofing, tier: 6),
        ])
        XCTAssertEqual(cottage?.earningSince, Date(timeIntervalSinceReferenceDate: 750_000_000), "the fixture's value")
        XCTAssertEqual(game.town.building(id: 2)?.isFinished, false)
        XCTAssertEqual(game.town.building(id: 2)?.origin, Coord(4, 6))
        XCTAssertEqual(game.board[Coord(2, 8)], .generator(Generator(chain: .lumber)))
        XCTAssertEqual(game.board[Coord(3, 8)], .generator(Generator(chain: .roofing)))
        XCTAssertEqual(game.board[Coord(4, 8)], .generator(Generator(chain: .stone)))
        XCTAssertEqual(game.discovered, [
            Item(chain: .lumber, tier: 1), Item(chain: .lumber, tier: 6),
            Item(chain: .stone, tier: 6), Item(chain: .roofing, tier: 6),
        ], "the fixture's four pieces, none added by the upgrade")
        XCTAssertTrue(game.pendingGenerators.isEmpty)
        XCTAssertEqual(game.board[Coord(2, 4)], .item(Item(chain: .lumber, tier: 1)))
        XCTAssertNil(game.board[Coord(2, 7)], "reading a save hands out no Flour sack; the first catch-up does")
        XCTAssertFalse(game.hasGenerator(.bakery))
        XCTAssertEqual(game.board.emptyCount, 63 - 4)
        XCTAssertTrue(game.ownedBlueprints.isEmpty)
        XCTAssertEqual(game.shop, ShopLedger())
    }

    func testTheFirstCatchUpLandsTheFlourSackOfA2ASaveAndReportsIt() throws {
        var game = try JSONDecoder().decode(GameState.self, from: phase2ASave())
        let news = game.catchUp(now: Date(timeIntervalSinceReferenceDate: 760_000_000))
        XCTAssertEqual(news.milestones.landed, [GeneratorLanding(chain: .bakery, at: Coord(2, 7))])
        XCTAssertEqual(news.finished, [])
        XCTAssertEqual(game.board[Coord(2, 7)], .generator(Generator(chain: .bakery)), "the Flour sack, nearest (3,8)")
        XCTAssertEqual(game.board.emptyCount, 63 - 5)
        XCTAssertTrue(game.catchUp(now: Date(timeIntervalSinceReferenceDate: 760_000_000)).isEmpty, "only once")
    }

    func testA2ASaveWithNoCottageGainsNothing() throws {
        let game = try JSONDecoder().decode(GameState.self, from: phase2ASave(withCottage: false))
        XCTAssertFalse(game.hasGenerator(.bakery))
        XCTAssertEqual(game.board.emptyCount, 63 - 4)
    }

    func testASaveWithThreeFinishedCottagesGainsTheWarehouseOnTheFirstCatchUp() throws {
        var game = GameState.newGame()
        for (i, origin) in [Coord(1, 6), Coord(4, 6), Coord(1, 8)].enumerated() {
            game.town.buildings.append(finishedCottage(id: i + 1, at: origin))
        }
        game.town.nextBuildingID = 4
        XCTAssertTrue(game.ownedBlueprints.isEmpty, "nothing hands it out before the save is read")
        var decoded = try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(game))
        XCTAssertTrue(decoded.ownedBlueprints.isEmpty, "reading a save hands out nothing")
        XCTAssertFalse(decoded.hasGenerator(.bakery))
        let news = decoded.catchUp(now: Date(timeIntervalSinceReferenceDate: 800_000_000))
        XCTAssertEqual(news.milestones.unlocked, [.warehouse])
        XCTAssertEqual(decoded.ownedBlueprints, [.warehouse])
        XCTAssertTrue(decoded.hasGenerator(.bakery))
    }

    // MARK: Version 4 (builders) and checked buildings

    private let wallPart = Item(chain: .lumber, tier: 6)
    private let foundationPart = Item(chain: .stone, tier: 6)
    private let roofPart = Item(chain: .roofing, tier: 6)

    private func cottageParts() -> [Item] { [wallPart, wallPart, foundationPart, roofPart] }

    private func finishedCottage(id: Int, at origin: Coord) -> Building {
        var b = Building(id: id, kind: .cottage, origin: origin)
        b.parts = cottageParts()
        b.isFinished = true
        b.earningSince = Date(timeIntervalSinceReferenceDate: 750_000_000)
        return b
    }

    /// `game` as JSON, after `edit` has changed its top level dictionary.
    private func json(of game: GameState, edit: (inout [String: Any]) -> Void = { _ in }) throws -> Data {
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(game)) as? [String: Any])
        edit(&object)
        return try JSONSerialization.data(withJSONObject: object)
    }

    func testAVersion3SaveLoadsWithEveryBuildingAsItWas() throws {
        var game = GameState.newGame()
        var blueprint = Building(id: 2, kind: .cottage, origin: Coord(4, 6))
        blueprint.parts = [wallPart, foundationPart]
        game.town.buildings = [finishedCottage(id: 1, at: Coord(1, 6)), blueprint]
        game.town.nextBuildingID = 3
        let data = try json(of: game) { $0["version"] = 3 }
        let decoded = try JSONDecoder().decode(GameState.self, from: data)
        XCTAssertEqual(decoded.version, 6)
        XCTAssertEqual(GameState.currentVersion, 6)
        XCTAssertEqual(decoded.town.buildings, game.town.buildings)
        XCTAssertEqual(decoded.town.building(id: 1)?.buildState, .finished)
        XCTAssertEqual(decoded.town.building(id: 2)?.buildState, .blueprint)
        XCTAssertNil(decoded.town.building(id: 2)?.buildEndsAt)
    }

    func testABuildingBeingBuiltRoundTripsWithItsEndAndOnlyItHasTheKey() throws {
        var game = GameState.newGame()
        var building = Building(id: 2, kind: .cottage, origin: Coord(4, 6))
        building.parts = cottageParts()
        building.buildEndsAt = Date(timeIntervalSinceReferenceDate: 800_000_900.5)
        game.town.buildings = [finishedCottage(id: 1, at: Coord(1, 6)), building]
        game.town.nextBuildingID = 3
        let data = try JSONEncoder().encode(game)
        let decoded = try JSONDecoder().decode(GameState.self, from: data)
        XCTAssertEqual(decoded, game)
        XCTAssertEqual(decoded.town.building(id: 2)?.buildState, .beingBuilt(endsAt: Date(timeIntervalSinceReferenceDate: 800_000_900.5)))

        let object = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let town = try XCTUnwrap(object["town"] as? [String: Any])
        let buildings = try XCTUnwrap(town["buildings"] as? [[String: Any]])
        XCTAssertNil(buildings[0]["buildEndsAt"], "a finished building has no end moment")
        XCTAssertNotNil(buildings[1]["buildEndsAt"])
    }

    /// A new game whose town is one finished cottage (id 1) at (1, 6), changed by `edit`, with the town changed by
    /// `editTown` after it.
    private func gameWithCottage(
        _ edit: (inout Building) -> Void = { _ in },
        town editTown: (inout Town) -> Void = { _ in }
    ) -> GameState {
        var g = GameState.newGame()
        var b = finishedCottage(id: 1, at: Coord(1, 6))
        edit(&b)
        g.town.buildings = [b]
        g.town.nextBuildingID = 2
        editTown(&g.town)
        return g
    }

    func testAShapeThatCannotExistMakesTheSaveUnreadable() throws {
        let oven = Item(chain: .bakery, tier: 6)
        // Each case says what the error must mention, so a case cannot pass because of some other problem.
        let cases: [(String, GameState, String)] = [
            ("2 by 2 with part of it off the grid", gameWithCottage { $0.origin = Coord(7, 9) }, "not on the grid"),
            ("origin left of the grid", gameWithCottage { $0.origin = Coord(-1, 0) }, "not on the grid"),
            ("origin far off the grid", gameWithCottage { $0.origin = Coord(Int.max, 0) }, "not on the grid"),
            ("3 Timber walls in a cottage blueprint", gameWithCottage {
                $0.parts = [wallPart, wallPart, wallPart]
                $0.isFinished = false
            }, "more of a part than it needs"),
            ("an oven piece in a cottage blueprint", gameWithCottage {
                $0.parts = [oven]
                $0.isFinished = false
            }, "a part its blueprint does not take"),
            ("being built with 3 of its 4 parts", gameWithCottage {
                $0.parts = [wallPart, wallPart, foundationPart]
                $0.isFinished = false
                $0.buildEndsAt = Date(timeIntervalSinceReferenceDate: 800_000_000)
            }, "being built without all its parts"),
            ("a road off the right edge", gameWithCottage(town: { $0.roads.insert(Coord(8, 0)) }), "road"),
            ("a road far off the grid", gameWithCottage(town: { $0.roads.insert(Coord(Int.min, 0)) }), "road"),
            ("the next id equal to a building's id", gameWithCottage(town: { $0.nextBuildingID = 1 }), "nextBuildingID"),
            ("the next id above a billion", gameWithCottage(town: { $0.nextBuildingID = 2_000_000_000 }), "nextBuildingID"),
            ("an unfinished Park bed", gameWithCottage(town: {
                $0.buildings.append(Building(id: 2, kind: .parkbed, origin: Coord(6, 0)))
                $0.nextBuildingID = 3
            }), "never a blueprint"),
            ("an unfinished oven", gameWithCottage(town: {
                $0.buildings.append(Building(id: 2, kind: .oven, origin: Coord(6, 0)))
                $0.nextBuildingID = 3
            }), "never a blueprint"),
        ]
        for (name, bad, mentions) in cases {
            let data = try JSONEncoder().encode(bad)
            XCTAssertThrowsError(try JSONDecoder().decode(GameState.self, from: data), name) { error in
                guard case DecodingError.dataCorrupted(let context) = error else {
                    return XCTFail("\(name): expected a corrupted-data error, got \(error)")
                }
                XCTAssertTrue(context.debugDescription.contains(mentions), "\(name): \(context.debugDescription)")
            }
        }
    }

    func testAnAmountOutOfRangeIsClampedAndTheSaveStillReads() throws {
        func decoded(_ game: GameState) throws -> GameState {
            try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(game))
        }
        XCTAssertEqual(try decoded(gameWithCottage { $0.bubble = -1 }).town.buildings[0].bubble, 0)
        XCTAssertEqual(try decoded(gameWithCottage { $0.bubble = 30 }).town.buildings[0].bubble, 30)
        XCTAssertEqual(try decoded(gameWithCottage { $0.bubble = 31 }).town.buildings[0].bubble, 30)
        XCTAssertEqual(try decoded(gameWithCottage { $0.bubble = Int.max }).town.buildings[0].bubble, 30)
        var oven = Building(id: 1, kind: .oven, origin: Coord(0, 0))
        oven.parts = [Item(chain: .bakery, tier: 6)]
        oven.isFinished = true
        oven.bubble = 99
        var withOven = GameState.newGame()
        withOven.town.buildings = [oven]
        withOven.town.nextBuildingID = 2
        XCTAssertEqual(try decoded(withOven).town.buildings[0].bubble, oven.spec.bubbleCap, "each kind clamps to its own cap")

        var rich = gameWithCottage()
        rich.coins = Int.max
        XCTAssertEqual(try decoded(rich).coins, 1_000_000_000)
        var owing = gameWithCottage()
        owing.coins = -5
        XCTAssertEqual(try decoded(owing).coins, 0)
        var stocked = gameWithCottage()
        stocked.town.roadStock = Int.max
        XCTAssertEqual(try decoded(stocked).town.roadStock, 1_000_000)
        var negative = gameWithCottage()
        negative.town.roadStock = -5
        XCTAssertEqual(try decoded(negative).town.roadStock, 0)
        // The amounts a save may hold are still usable: clamped values do not trap the next actions.
        var game = try decoded(rich)
        XCTAssertEqual(game.buyRoad(), .bought)
    }

    func testEnergyRoundTripsAndAVersion5SaveReadsWithEnergyOff() throws {
        var g = gameWithCottage()
        g.energy = Energy(points: 42, countedSince: Date(timeIntervalSinceReferenceDate: 800_000_000))
        let back = try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(g))
        XCTAssertEqual(back.energy, g.energy)
        XCTAssertEqual(back.version, 6)

        let version5 = try json(of: gameWithCottage()) { object in
            object["version"] = 5
            object.removeValue(forKey: "energy")
        }
        XCTAssertNil(try JSONDecoder().decode(GameState.self, from: version5).energy)
    }

    func testEnergyOnWithNoFinishedCottageMakesTheSaveUnreadable() throws {
        var g = GameState.newGame()
        g.energy = Energy.full(at: Date(timeIntervalSinceReferenceDate: 800_000_000))
        XCTAssertThrowsError(try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(g))) { error in
            guard case DecodingError.dataCorrupted(let context) = error else {
                return XCTFail("expected a corrupted-data error, got \(error)")
            }
            XCTAssertTrue(context.debugDescription.contains("energy"), context.debugDescription)
        }
    }

    func testEnergyWithOnlyACottageStillBeingBuiltMakesTheSaveUnreadable() throws {
        var g = GameState.newGame()
        var b = Building(id: 1, kind: .cottage, origin: Coord(1, 6))
        b.parts = Catalog.building(.cottage).parts.flatMap { Array(repeating: $0.item, count: $0.count) }
        b.buildEndsAt = Date(timeIntervalSinceReferenceDate: 800_000_900)
        g.town.buildings = [b]
        g.town.nextBuildingID = 2
        g.energy = Energy.full(at: Date(timeIntervalSinceReferenceDate: 800_000_000))
        XCTAssertThrowsError(try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(g)))
    }

    func testEnergyOutOfRangeIsHeldInRangeAndTheSaveStillReads() throws {
        let data = try json(of: gameWithCottage()) { object in
            object["energy"] = ["points": 500, "countedSince": 800_000_000]
        }
        XCTAssertEqual(try JSONDecoder().decode(GameState.self, from: data).energy?.points, 100)
    }

    func testAFinishedBuildingsPartsAreNotChecked() throws {
        let oven = Item(chain: .bakery, tier: 6)
        // Part lists are starting values to tune, so a later change must not send a finished building's save away.
        let threeOfFour = gameWithCottage { $0.parts = [wallPart, wallPart, foundationPart] }
        let foreignPart = gameWithCottage { $0.parts = [wallPart, wallPart, foundationPart, oven] }
        let extraWall = gameWithCottage { $0.parts = cottageParts() + [wallPart] }
        for (name, game) in [("3 of 4 parts", threeOfFour), ("a part it does not take", foreignPart), ("a third Timber wall", extraWall)] {
            let decoded = try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(game))
            XCTAssertEqual(decoded, game, name)
        }
    }

    func testBuildingsThatCanBeRightStillRead() throws {
        var game = GameState.newGame()
        var emptyBlueprint = Building(id: 1, kind: .cottage, origin: Coord(6, 8))
        emptyBlueprint.parts = []
        var oven = Building(id: 2, kind: .oven, origin: Coord(0, 0))
        oven.parts = [Item(chain: .bakery, tier: 6)]
        oven.isFinished = true
        oven.bubble = 2
        var full = finishedCottage(id: 3, at: Coord(0, 2))
        full.bubble = 30
        game.town.buildings = [emptyBlueprint, oven, full]
        game.town.nextBuildingID = 4
        XCTAssertEqual(try JSONDecoder().decode(GameState.self, from: JSONEncoder().encode(game)), game)
    }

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
        XCTAssertEqual(decoded.version, 6)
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
        XCTAssertEqual(object["version"] as? Int, 6)
    }

    func testASavedLevelOutsideTheLevelsIsHeldInRange() throws {
        for (saved, read) in [(0, 1), (-5, 1), (3, 3), (99, 3)] {
            let data = try json(of: gameAtLevel2()) { $0["levelReached"] = saved }
            XCTAssertEqual(try JSONDecoder().decode(GameState.self, from: data).levelReached, read, "saved \(saved)")
        }
    }
}
