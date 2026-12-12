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

    func testSceneName() {
        XCTAssertEqual(ArtNames.scene, "scene-lumberyard")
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
        var seen: Set<String> = [ArtNames.scene]
        for chain in ChainID.allCases {
            XCTAssertTrue(seen.insert(ArtNames.generator(Generator(chain: chain))).inserted)
            for tier in 1...Catalog.chain(chain).topTier {
                XCTAssertTrue(seen.insert(ArtNames.item(Item(chain: chain, tier: tier))).inserted)
            }
        }
    }
}
