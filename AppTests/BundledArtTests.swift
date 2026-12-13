import MergevaleCore
import UIKit
import XCTest
@testable import Mergevale

/// The pictures and fonts really are inside the app. These run in the app (hosted tests), so `Bundle.main` is the app.
/// A name that fails here would show as a blank tile or a system font on the board.
final class BundledArtTests: XCTestCase {
    private func assertPieces(of chain: ChainID, file: StaticString = #filePath, line: UInt = #line) {
        for tier in 1...Catalog.chain(chain).topTier {
            let name = ArtNames.item(Item(chain: chain, tier: tier))
            XCTAssertNotNil(UIImage(named: name), "Missing image: \(name)", file: file, line: line)
        }
    }

    func testLumberPiecesAreBundled() {
        assertPieces(of: .lumber)
    }

    func testStonePiecesAreBundled() {
        assertPieces(of: .stone)
    }

    func testRoofingPiecesAreBundled() {
        assertPieces(of: .roofing)
    }

    func testBakeryPiecesAreBundled() {
        assertPieces(of: .bakery)
    }

    func testGardenPiecesAreBundled() {
        assertPieces(of: .garden)
    }

    func testBuildingsAndCoinAreBundled() {
        for kind in BuildingKind.allCases {
            XCTAssertNotNil(UIImage(named: ArtNames.building(kind)), "Missing image: \(ArtNames.building(kind))")
        }
        XCTAssertNotNil(UIImage(named: ArtNames.coin), "Missing image: \(ArtNames.coin)")
        XCTAssertNotNil(UIImage(named: ArtNames.energy), "Missing image: \(ArtNames.energy)")
        XCTAssertNotNil(UIImage(named: ArtNames.basket), "Missing image: \(ArtNames.basket)")
    }

    func testGeneratorsAreBundled() {
        for chain in ChainID.allCases {
            let name = ArtNames.generator(Generator(chain: chain))
            XCTAssertNotNil(UIImage(named: name), "Missing image: \(name)")
        }
    }

    func testSceneIsBundled() {
        for kind in SceneKind.allCases {
            let name = ArtNames.scene(kind)
            XCTAssertNotNil(UIImage(named: name), "Missing image: \(name)")
        }
    }

    func testGrandstanderExtraBoldIsRegistered() {
        XCTAssertNotNil(UIFont(name: Typeface.extraBold, size: 17), "Missing font: \(Typeface.extraBold)")
    }

    func testGrandstanderBoldIsRegistered() {
        XCTAssertNotNil(UIFont(name: Typeface.bold, size: 17), "Missing font: \(Typeface.bold)")
    }

    func testMaliSemiBoldIsRegistered() {
        XCTAssertNotNil(UIFont(name: Typeface.text, size: 17), "Missing font: \(Typeface.text)")
    }
}
