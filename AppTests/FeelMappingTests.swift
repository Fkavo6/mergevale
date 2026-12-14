import MergevaleCore
import XCTest
@testable import Mergevale

/// What each feel event plays and shows (phase 5 spec sections 4.1 to 4.3), checked without audio, haptics or views.
@MainActor
final class FeelMappingTests: XCTestCase {
    // MARK: Sounds (phase 5 spec section 4.3)

    func testAGeneratorTapPlaysTheGeneratorSound() {
        let event = FeelEvent.spawned(from: Coord(0, 0), to: Coord(1, 0), item: Item(chain: .lumber, tier: 1))
        XCTAssertEqual(FeelSound.cues(for: [event]), [.generatorTap])
    }

    func testABasketsLastPiecePlaysTheGeneratorSound() {
        let event = FeelEvent.spawned(from: Coord(3, 3), to: Coord(3, 3), item: Item(chain: .garden, tier: 1))
        XCTAssertEqual(FeelSound.cues(for: [event]), [.generatorTap])
    }

    func testAMergeIntoTierFourPlaysMergeFour() {
        let event = FeelEvent.merged(
            from: Coord(1, 1), into: Coord(2, 1), item: Item(chain: .lumber, tier: 4), isNewDiscovery: false, byDrag: false
        )
        XCTAssertEqual(FeelSound.cues(for: [event]), [.merge4])
    }

    func testEachMergePlaysThePitchOfTheTierItMade() {
        let expected: [SoundName] = [.merge2, .merge3, .merge4, .merge5, .merge6]
        for (tier, sound) in zip(2...6, expected) {
            let event = FeelEvent.merged(
                from: Coord(1, 1), into: Coord(2, 1), item: Item(chain: .stone, tier: tier), isNewDiscovery: true, byDrag: true
            )
            XCTAssertEqual(FeelSound.cues(for: [event]), [sound], "tier \(tier)")
        }
    }

    func testADraggedMergeSoundsLikeATappedOne() {
        let dragged = FeelEvent.merged(
            from: Coord(1, 1), into: Coord(2, 1), item: Item(chain: .roofing, tier: 3), isNewDiscovery: false, byDrag: true
        )
        let tapped = FeelEvent.merged(
            from: Coord(1, 1), into: Coord(2, 1), item: Item(chain: .roofing, tier: 3), isNewDiscovery: false, byDrag: false
        )
        XCTAssertEqual(FeelSound.cues(for: [dragged]), FeelSound.cues(for: [tapped]))
    }

    func testTwoMergesInOneBatchPlayOnlyTheFirstMergesPitch() {
        let first = FeelEvent.merged(
            from: Coord(1, 1), into: Coord(2, 1), item: Item(chain: .lumber, tier: 3), isNewDiscovery: false, byDrag: false
        )
        let second = FeelEvent.merged(
            from: Coord(4, 4), into: Coord(5, 4), item: Item(chain: .stone, tier: 5), isNewDiscovery: false, byDrag: true
        )
        XCTAssertEqual(FeelSound.cues(for: [first, second]), [.merge3])
    }

    func testEveryRefusedTapPlaysTheRefusedSound() {
        for reason in [RefusedTap.boardFull, .outOfEnergy, .clockHolds] {
            XCTAssertEqual(FeelSound.cues(for: [.refused(at: Coord(0, 0), reason: reason)]), [.refused], "\(reason)")
        }
    }

    func testSendingAPieceToTownPlaysTheSendSound() {
        let event = FeelEvent.sentToTown(from: Coord(2, 2), item: Item(chain: .lumber, tier: 6))
        XCTAssertEqual(FeelSound.cues(for: [event]), [.sendToTown])
    }

    func testCoinsFromACottageOrTheGiftPlayTheCoinSound() {
        XCTAssertEqual(FeelSound.cues(for: [.coinsCollected(amount: 12, source: .building(id: 3))]), [.coins])
        XCTAssertEqual(FeelSound.cues(for: [.coinsCollected(amount: 25, source: .gift(buildingID: 1))]), [.coins])
        XCTAssertEqual(FeelSound.cues(for: [.coinsCollected(amount: 25, source: .gift(buildingID: nil))]), [.coins])
    }

    func testABuildingFinishingPlaysTheJingle() {
        XCTAssertEqual(FeelSound.cues(for: [.buildingFinished(id: 4)]), [.buildingFinished])
    }

    func testTwoBuildingsFinishingTogetherPlayTheJingleOnce() {
        XCTAssertEqual(FeelSound.cues(for: [.buildingFinished(id: 4), .buildingFinished(id: 5)]), [.buildingFinished])
    }

    func testALandedGeneratorAndStartedEnergyPlayNothing() {
        XCTAssertEqual(FeelSound.cues(for: [.generatorLanded(chain: .bakery, at: Coord(6, 0)), .energyStarted]), [])
    }

    func testAnEmptyBatchPlaysNothing() {
        XCTAssertEqual(FeelSound.cues(for: []), [])
    }

    func testSoundsKeepTheOrderOfTheirEvents() {
        let coins = FeelEvent.coinsCollected(amount: 12, source: .building(id: 3))
        let finished = FeelEvent.buildingFinished(id: 4)
        let landed = FeelEvent.generatorLanded(chain: .bakery, at: Coord(6, 0))
        XCTAssertEqual(FeelSound.cues(for: [coins, landed, finished, .energyStarted]), [.coins, .buildingFinished])
        XCTAssertEqual(FeelSound.cues(for: [finished, .energyStarted, coins, landed]), [.buildingFinished, .coins])
    }

    func testEachKindPlaysOnceWhereItFirstAppears() {
        let tap = FeelEvent.spawned(from: Coord(0, 0), to: Coord(1, 0), item: Item(chain: .lumber, tier: 1))
        let merge = FeelEvent.merged(
            from: Coord(1, 0), into: Coord(2, 0), item: Item(chain: .lumber, tier: 2), isNewDiscovery: false, byDrag: true
        )
        XCTAssertEqual(FeelSound.cues(for: [tap, merge, tap, merge]), [.generatorTap, .merge2])
    }
}
