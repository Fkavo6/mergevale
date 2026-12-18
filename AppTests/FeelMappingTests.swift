import MergevaleCore
import SwiftUI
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

    func testAHandedOverPiecePlaysTheOrderSoundAndNoCoinSound() {
        let event = FeelEvent.orderDelivered(from: Coord(2, 2), item: Item(chain: .lumber, tier: 2), slot: 0, coins: 2)
        XCTAssertEqual(FeelSound.cues(for: [event]), [.orderDelivered])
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

/// The haptics of phase 5 spec section 4.2: a light tap for a merge, a medium one for a merge to tier 5 or 6, success
/// for a finished building, a warning for a refused tap, the strongest of a batch, and nothing for the other moments.
@MainActor
final class FeelHapticTests: XCTestCase {
    private let a = Coord(0, 0)
    private let b = Coord(1, 0)

    /// A merge into a piece of `tier`, by pick then tap unless `byDrag`.
    private func merge(tier: Int, byDrag: Bool = false) -> FeelEvent {
        .merged(from: a, into: b, item: Item(chain: .lumber, tier: tier), isNewDiscovery: false, byDrag: byDrag)
    }

    // MARK: One feel

    func testAMergeToTierTwoThreeOrFourIsALightTap() {
        for tier in 2...4 {
            XCTAssertEqual(FeelHaptic.kind(of: merge(tier: tier)), .lightTap, "tier \(tier)")
        }
    }

    func testAMergeToTierFiveOrSixIsAMediumTap() {
        XCTAssertEqual(FeelHaptic.kind(of: merge(tier: 5)), .mediumTap)
        XCTAssertEqual(FeelHaptic.kind(of: merge(tier: 6)), .mediumTap)
    }

    func testAMergeByDragFeelsTheSameAsAMergeByTap() {
        XCTAssertEqual(FeelHaptic.kind(of: merge(tier: 3, byDrag: true)), .lightTap)
        XCTAssertEqual(FeelHaptic.kind(of: merge(tier: 5, byDrag: true)), .mediumTap)
    }

    func testEveryRefusedTapIsAWarning() {
        for reason in [RefusedTap.boardFull, .outOfEnergy, .clockHolds] {
            XCTAssertEqual(FeelHaptic.kind(of: .refused(at: a, reason: reason)), .warning, "\(reason)")
        }
    }

    func testAFinishedBuildingIsASuccess() {
        XCTAssertEqual(FeelHaptic.kind(of: .buildingFinished(id: 3)), .success)
    }

    func testADeliveredOrderIsASuccess() {
        let event = FeelEvent.orderDelivered(from: a, item: Item(chain: .lumber, tier: 2), slot: 1, coins: 2)
        XCTAssertEqual(FeelHaptic.kind(of: event), .success)
    }

    func testSpawnsSendsLandingsCoinsAndEnergyStartingHaveNoHaptic() {
        let quiet: [FeelEvent] = [
            .spawned(from: a, to: b, item: Item(chain: .lumber, tier: 1)),
            .sentToTown(from: a, item: Item(chain: .lumber, tier: 6)),
            .generatorLanded(chain: .stone, at: b),
            .coinsCollected(amount: 10, source: .building(id: 2)),
            .coinsCollected(amount: 25, source: .gift(buildingID: nil)),
            .energyStarted,
        ]
        for event in quiet {
            XCTAssertNil(FeelHaptic.kind(of: event), "\(event)")
        }
        XCTAssertNil(FeelHaptic.feedback(for: quiet))
    }

    // MARK: A batch

    func testAnEmptyBatchHasNoHaptic() {
        XCTAssertNil(FeelHaptic.strongest(in: []))
        XCTAssertNil(FeelHaptic.feedback(for: []))
    }

    func testABatchPlaysItsStrongestHaptic() {
        XCTAssertEqual(FeelHaptic.strongest(in: [.energyStarted, merge(tier: 3)]), .lightTap)
        XCTAssertEqual(FeelHaptic.strongest(in: [merge(tier: 2), merge(tier: 5)]), .mediumTap)
        XCTAssertEqual(FeelHaptic.strongest(in: [merge(tier: 6), .refused(at: a, reason: .boardFull)]), .warning)
        XCTAssertEqual(
            FeelHaptic.strongest(in: [.refused(at: a, reason: .outOfEnergy), .buildingFinished(id: 3), merge(tier: 6)]),
            .success
        )
    }

    // MARK: System feedback

    func testFeedbackIsTheSystemFeedbackOfTheStrongestKind() {
        XCTAssertEqual(FeelHaptic.feedback(for: [merge(tier: 3)]), FeelHaptic.Kind.lightTap.feedback)
        XCTAssertEqual(FeelHaptic.feedback(for: [merge(tier: 6)]), FeelHaptic.Kind.mediumTap.feedback)
        XCTAssertEqual(FeelHaptic.feedback(for: [.refused(at: a, reason: .outOfEnergy)]), .warning)
        XCTAssertEqual(FeelHaptic.feedback(for: [merge(tier: 3), .buildingFinished(id: 1)]), .success)
    }

    func testEachKindHasItsOwnSystemFeedback() {
        let all = FeelHaptic.Kind.allCases.map(\.feedback)
        for i in all.indices {
            for j in all.indices where i < j {
                XCTAssertNotEqual(all[i], all[j], "\(FeelHaptic.Kind.allCases[i]) and \(FeelHaptic.Kind.allCases[j])")
            }
        }
    }
}

/// The motion table of phase 5 spec section 4.1, row by row (the full motion and the Reduce Motion one for each moment),
/// and the size of the merge pop.
@MainActor
final class FeelMotionTests: XCTestCase {
    /// The full and the Reduce Motion version of `moment`.
    private func row(_ moment: FeelMotion.Moment) -> (full: FeelMotion.Motion, reduced: FeelMotion.Motion) {
        (FeelMotion.motion(for: moment, reduceMotion: false), FeelMotion.motion(for: moment, reduceMotion: true))
    }

    // MARK: The table

    func testAGeneratorTapArcsAndSquashesOrFadesInWithReduceMotion() {
        XCTAssertEqual(row(.generatorTap).full, .arcAndSquash)
        XCTAssertEqual(row(.generatorTap).reduced, .fadeIn)
    }

    func testARefusedTapShakesOrStaysStillWithReduceMotion() {
        XCTAssertEqual(row(.refusedTap).full, .shake)
        XCTAssertEqual(row(.refusedTap).reduced, FeelMotion.Motion.none)
    }

    func testAMergePullsAndPopsOrFadesInWithReduceMotion() {
        XCTAssertEqual(row(.merge).full, .pullAndPop)
        XCTAssertEqual(row(.merge).reduced, .fadeIn)
    }

    func testSendToTownFliesToTheTabOrFadesOutWithTheBadgeWithReduceMotion() {
        XCTAssertEqual(row(.sendToTown).full, .flyToTab)
        XCTAssertEqual(row(.sendToTown).reduced, .fadeOutWithBadge)
    }

    func testCollectingCoinsFliesThemAndRollsTheCountOrChangesItAtOnceWithReduceMotion() {
        XCTAssertEqual(row(.collectCoins).full, .coinFlightAndRoll)
        XCTAssertEqual(row(.collectCoins).reduced, .instantCount)
    }

    func testAHandedOverPieceFliesToTheCardOrFadesOutWithReduceMotion() {
        XCTAssertEqual(row(.handOver).full, .flyToCard)
        XCTAssertEqual(row(.handOver).reduced, .fadeOut)
    }

    func testEnergyRefilledPulsesOrStaysStillWithReduceMotion() {
        XCTAssertEqual(row(.energyRefilled).full, .pulse)
        XCTAssertEqual(row(.energyRefilled).reduced, FeelMotion.Motion.none)
    }

    func testABuildingFinishedPuffsAndSettlesOrFadesWithReduceMotion() {
        XCTAssertEqual(row(.buildingFinished).full, .puffAndSettle)
        XCTAssertEqual(row(.buildingFinished).reduced, .fade)
    }

    func testANewTownLevelShowsTheCardWithConfettiOrWithoutWithReduceMotion() {
        XCTAssertEqual(row(.newLevel).full, .cardWithConfetti)
        XCTAssertEqual(row(.newLevel).reduced, .card)
    }

    func testTheIdleNudgeWigglesOrStaysStillWithReduceMotion() {
        XCTAssertEqual(row(.idleNudge).full, .wiggle)
        XCTAssertEqual(row(.idleNudge).reduced, FeelMotion.Motion.none)
    }

    func testEveryMomentMovesInFullAndChangesWithReduceMotion() {
        XCTAssertEqual(FeelMotion.Moment.allCases.count, 10, "one per row of the spec 4.1 table, and the hand over")
        for moment in FeelMotion.Moment.allCases {
            XCTAssertNotEqual(row(moment).full, FeelMotion.Motion.none, "\(moment)")
            XCTAssertNotEqual(row(moment).full, row(moment).reduced, "\(moment)")
        }
    }

    // MARK: The merge pop

    func testTheMergePopPeaksAtOnePointTwoForTierFour() {
        XCTAssertEqual(FeelMotion.mergePop(tier: 2), 1.16, accuracy: 0.0001)
        XCTAssertEqual(FeelMotion.mergePop(tier: 4), 1.20, accuracy: 0.0001)
        XCTAssertEqual(FeelMotion.mergePop(tier: 6), 1.24, accuracy: 0.0001)
    }

    func testAHigherTierPopsBigger() {
        for tier in 2...5 {
            XCTAssertGreaterThan(FeelMotion.mergePop(tier: tier + 1), FeelMotion.mergePop(tier: tier), "tier \(tier)")
        }
    }
}
