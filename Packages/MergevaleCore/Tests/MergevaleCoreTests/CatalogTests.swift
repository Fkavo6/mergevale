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
}
