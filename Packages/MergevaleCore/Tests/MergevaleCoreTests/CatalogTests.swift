import XCTest
@testable import MergevaleCore

final class CatalogTests: XCTestCase {
    func testEveryChainHasSixUniqueTierNames() {
        for id in ChainID.allCases {
            let chain = Catalog.chain(id)
            XCTAssertEqual(chain.id, id)
            XCTAssertEqual(chain.tierNames.count, 6, "\(id)")
            XCTAssertEqual(Set(chain.tierNames).count, chain.tierNames.count, "\(id) repeats a tier name")
            XCTAssertEqual(chain.topTier, 6)
        }
    }

    func testTopTierNamesMatchTheSpec() {
        XCTAssertEqual(Catalog.chain(.lumber).name(ofTier: 6), "Timber wall")
        XCTAssertEqual(Catalog.chain(.stone).name(ofTier: 6), "Stone foundation")
        XCTAssertEqual(Catalog.chain(.lumber).name(ofTier: 1), "Twig")
        XCTAssertEqual(Catalog.chain(.stone).name(ofTier: 1), "Pebble")
    }

    func testGeneratorsDropOnlyLowTiersAndWeightsAddUpTo100() {
        for id in ChainID.allCases {
            let spec = Catalog.generator(id)
            XCTAssertEqual(spec.chain, id)
            XCTAssertEqual(spec.dropWeights.reduce(0, +), 100, "\(id)")
            XCTAssertLessThan(spec.dropWeights.count, Catalog.chain(id).topTier, "\(id) could drop a top tier piece")
            XCTAssertTrue(spec.dropWeights.allSatisfy { $0 >= 0 })
        }
        XCTAssertEqual(Catalog.generator(.lumber).name, "Tool shed")
        XCTAssertEqual(Catalog.generator(.stone).name, "Quarry cart")
    }

    func testItemNamesAndTopTier() {
        let wall = Item(chain: .lumber, tier: 6)
        XCTAssertEqual(wall.name, "Timber wall")
        XCTAssertTrue(wall.isTopTier)
        XCTAssertNil(wall.mergedUp)

        let frame = Item(chain: .lumber, tier: 5)
        XCTAssertFalse(frame.isTopTier)
        XCTAssertEqual(frame.mergedUp, wall)
    }

    func testRoofingChainAndClayPit() {
        let roofing = Catalog.chain(.roofing)
        XCTAssertEqual(roofing.name, "Roofing")
        XCTAssertEqual(roofing.tierNames, ["Clay", "Tile", "Tile stack", "Gutter", "Roof frame", "Roof"])
        XCTAssertEqual(roofing.townPieceKind, .buildingPart)
        XCTAssertEqual(Catalog.generator(.roofing).name, "Clay pit")
        XCTAssertEqual(Catalog.generator(.roofing).dropWeights, [85, 15])
    }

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

    func testCottageSpec() {
        let cottage = Catalog.building(.cottage)
        XCTAssertEqual(cottage.name, "Cottage")
        XCTAssertEqual(cottage.width, 2)
        XCTAssertEqual(cottage.height, 2)
        XCTAssertEqual(cottage.parts, [
            PartNeed(item: Item(chain: .lumber, tier: 6), count: 2),
            PartNeed(item: Item(chain: .stone, tier: 6), count: 1),
            PartNeed(item: Item(chain: .roofing, tier: 6), count: 1),
        ])
        XCTAssertEqual(cottage.partCount, 4)
        XCTAssertEqual(cottage.needed(Item(chain: .lumber, tier: 6)), 2)
        XCTAssertEqual(cottage.needed(Item(chain: .lumber, tier: 5)), 0)
        XCTAssertEqual(cottage.output, .coins(perHour: 10, cap: 30, starting: 20))
        XCTAssertEqual(cottage.bubbleCap, 30)
        XCTAssertEqual(cottage.startingAmount, 20)
        XCTAssertEqual(cottage.secondsPerUnit, 360)
    }

    func testEconomyNumbers() {
        XCTAssertEqual(Economy.storageSize, 6)
        XCTAssertEqual(Economy.roadPrice, 5)
        XCTAssertEqual(Economy.startingRoad, [Coord(3, 7), Coord(3, 8), Coord(3, 9)])
    }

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
}
