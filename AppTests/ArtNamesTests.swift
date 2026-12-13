import MergevaleCore
import XCTest
@testable import Mergevale

/// The names that connect a piece in the game to its picture in the asset catalog.
final class ArtNamesTests: XCTestCase {
    func testItemNameUsesChainAndTier() {
        XCTAssertEqual(ArtNames.item(Item(chain: .lumber, tier: 3)), "piece-lumber-3")
        XCTAssertEqual(ArtNames.item(Item(chain: .stone, tier: 6)), "piece-stone-6")
        XCTAssertEqual(ArtNames.item(Item(chain: .lumber, tier: 1)), "piece-lumber-1")
    }

    func testGeneratorNameUsesChain() {
        XCTAssertEqual(ArtNames.generator(Generator(chain: .lumber)), "generator-lumber")
        XCTAssertEqual(ArtNames.generator(Generator(chain: .stone)), "generator-stone")
    }

    func testBuildingAndCoinNames() {
        XCTAssertEqual(ArtNames.building(.cottage), "building-cottage")
        XCTAssertEqual(ArtNames.coin, "coin")
        XCTAssertEqual(ArtNames.item(Item(chain: .roofing, tier: 6)), "piece-roofing-6")
        XCTAssertEqual(ArtNames.generator(Generator(chain: .roofing)), "generator-roofing")
    }

    func testBakeryNames() {
        XCTAssertEqual(ArtNames.item(Item(chain: .bakery, tier: 1)), "piece-bakery-1")
        XCTAssertEqual(ArtNames.item(Item(chain: .bakery, tier: 6)), "piece-bakery-6")
        XCTAssertEqual(ArtNames.generator(Generator(chain: .bakery)), "generator-bakery")
        XCTAssertEqual(ArtNames.building(.oven), "piece-bakery-6")
        XCTAssertEqual(ArtNames.basket, "basket-bread")
    }

    func testEveryBuildingPictureKnowsItsSizeAndFrontEdge() {
        XCTAssertEqual(
            ArtNames.buildingPicture(.cottage),
            ArtNames.BuildingPicture(width: 128, height: 144, frontEdge: 134),
            "the cottage picture is unchanged"
        )
        XCTAssertEqual(ArtNames.buildingPicture(.warehouse).width, 192, "the Warehouse is 3 tiles wide")
        XCTAssertEqual(
            ArtNames.buildingPicture(.warehouse),
            ArtNames.BuildingPicture(width: 192, height: 144, frontEdge: 134)
        )
        XCTAssertEqual(
            ArtNames.buildingPicture(.oven),
            ArtNames.BuildingPicture(width: 64, height: 64, frontEdge: 57)
        )
        for kind in BuildingKind.allCases {
            let picture = ArtNames.buildingPicture(kind)
            XCTAssertLessThanOrEqual(picture.frontEdge, picture.height, "\(kind) front edge is inside its picture")
        }
    }

    func testSceneName() {
        XCTAssertEqual(ArtNames.scene(.lumberyard), "scene-lumberyard")
        XCTAssertEqual(ArtNames.scene(.quarry), "scene-quarry")
    }

    func testEveryTierOfEveryChainHasItsOwnName() {
        var seen: Set<String> = []
        for chain in ChainID.allCases {
            for tier in 1...Catalog.chain(chain).topTier {
                let name = ArtNames.item(Item(chain: chain, tier: tier))
                XCTAssertTrue(seen.insert(name).inserted, "\(name) is used twice")
            }
        }
        XCTAssertEqual(seen.count, ChainID.allCases.map { Catalog.chain($0).topTier }.reduce(0, +))
    }

    func testGeneratorNamesDifferFromPieceAndSceneNames() {
        var seen = Set(SceneKind.allCases.map(ArtNames.scene))
        for chain in ChainID.allCases {
            XCTAssertTrue(seen.insert(ArtNames.generator(Generator(chain: chain))).inserted)
            for tier in 1...Catalog.chain(chain).topTier {
                XCTAssertTrue(seen.insert(ArtNames.item(Item(chain: chain, tier: tier))).inserted)
            }
        }
    }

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
}
