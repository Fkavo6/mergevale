import MergevaleCore
import XCTest
@testable import Mergevale

/// The board's motion plans (phase 5 spec section 4.1, and section 10's "Reduce Motion versions of each moment"): which
/// cells move and how for each board feel, with full motion and with Reduce Motion, and that every motion ends with the
/// piece at rest. Cells are 46 points, so the centers of two neighbors are 52 points apart.
@MainActor
final class BoardMotionTests: XCTestCase {
    private let side: CGFloat = 46
    private let toolShed = Coord(2, 8)
    private let twig = Item(chain: .lumber, tier: 1)
    private let boardStack = Item(chain: .lumber, tier: 3)
    private let beam = Item(chain: .lumber, tier: 4)
    private let wall = Item(chain: .lumber, tier: 6)

    /// The plan for `events`, numbered from 1, with the cursor at 0.
    private func plan(_ events: [FeelEvent], reduceMotion: Bool = false) -> BoardMotionPlan {
        BoardMotion.plan(for: feels(events), after: 0, side: side, reduceMotion: reduceMotion)
    }

    /// `events` as feels numbered from 1.
    private func feels(_ events: [FeelEvent]) -> [Feel] {
        events.enumerated().map { Feel(id: $0.offset + 1, event: $0.element) }
    }

    // MARK: Generator tap

    func testAGeneratorTapFliesThePieceInFromTheGeneratorAndSquashesTheGenerator() {
        let p = plan([.spawned(from: toolShed, to: Coord(1, 7), item: twig)])
        XCTAssertEqual(p.cells, [
            Coord(1, 7): CellMotion(id: 1, kind: .arrive(from: CGSize(width: 52, height: 52))),
            toolShed: CellMotion(id: 1, kind: .squash),
        ])
        XCTAssertEqual(p.ghosts, [])
    }

    func testWithReduceMotionASpawnedPieceOnlyFadesIn() {
        let p = plan([.spawned(from: toolShed, to: Coord(1, 7), item: twig)], reduceMotion: true)
        XCTAssertEqual(p.cells, [Coord(1, 7): CellMotion(id: 1, kind: .fadeIn)])
        XCTAssertEqual(p.ghosts, [])
    }

    func testABasketsLastPieceLandsInTheBasketsOwnCellAndPopsInPlace() {
        let flour = Item(chain: .bakery, tier: 2)
        let p = plan([.spawned(from: Coord(3, 3), to: Coord(3, 3), item: flour)])
        XCTAssertEqual(p.cells, [Coord(3, 3): CellMotion(id: 1, kind: .pop(peak: FeelMotion.mergePop(tier: 2), delay: 0))])
        XCTAssertEqual(p.ghosts, [])
    }

    // MARK: Refused tap

    func testARefusedTapShakesTheGeneratorAndWithReduceMotionNothingMoves() {
        for reason in [RefusedTap.boardFull, .outOfEnergy, .clockHolds] {
            XCTAssertEqual(plan([.refused(at: toolShed, reason: reason)]).cells, [toolShed: CellMotion(id: 1, kind: .shake)])
            XCTAssertTrue(plan([.refused(at: toolShed, reason: reason)], reduceMotion: true).isEmpty, "the banner alone tells it")
        }
    }

    // MARK: Merge

    func testATapMergePullsTwoCopiesOfTheLowerPieceTogetherThenPopsWithASparkle() {
        let p = plan([.merged(from: Coord(1, 1), into: Coord(3, 1), item: beam, isNewDiscovery: false, byDrag: false)])
        XCTAssertEqual(p.cells, [
            Coord(3, 1): CellMotion(id: 1, kind: .pop(peak: FeelMotion.mergePop(tier: 4), delay: BoardMotion.pullSeconds)),
        ])
        // The centers are (75, 75) and (179, 75); the copies meet a quarter of the way from the target to the source.
        let source = CGPoint(x: 75, y: 75)
        let target = CGPoint(x: 179, y: 75)
        let meet = CGPoint(x: 153, y: 75)
        let pull = BoardMotion.pullSeconds
        XCTAssertEqual(p.ghosts.map(\.kind), [
            .piece(item: boardStack, from: source, to: meet, seconds: pull, endScale: 1, fades: false),
            .piece(item: boardStack, from: target, to: meet, seconds: pull, endScale: 1, fades: false),
            .sparkle(at: target, tier: 4, delay: pull),
        ])
        XCTAssertEqual(Set(p.ghosts.map(\.id)).count, 3, "each ghost has its own id")
    }

    func testADragMergeOnlyPopsWithASparkleSinceTheFingerBroughtThePieceOver() {
        let p = plan([.merged(from: Coord(1, 1), into: Coord(3, 1), item: beam, isNewDiscovery: true, byDrag: true)])
        XCTAssertEqual(p.cells, [Coord(3, 1): CellMotion(id: 1, kind: .pop(peak: FeelMotion.mergePop(tier: 4), delay: 0))])
        XCTAssertEqual(p.ghosts.map(\.kind), [.sparkle(at: CGPoint(x: 179, y: 75), tier: 4, delay: 0)])
    }

    func testWithReduceMotionAMergedPieceOnlyFadesIn() {
        for byDrag in [false, true] {
            let merged = FeelEvent.merged(from: Coord(1, 1), into: Coord(3, 1), item: beam, isNewDiscovery: false, byDrag: byDrag)
            let p = plan([merged], reduceMotion: true)
            XCTAssertEqual(p.cells, [Coord(3, 1): CellMotion(id: 1, kind: .fadeIn)])
            XCTAssertEqual(p.ghosts, [])
        }
    }

    // MARK: Send to town

    func testASentPieceFliesOffTowardTheTownTabShrinkingAndFading() {
        let p = plan([.sentToTown(from: Coord(1, 1), item: wall)])
        XCTAssertEqual(p.cells, [:])
        XCTAssertEqual(p.ghosts.map(\.kind), [
            .piece(
                item: wall, from: CGPoint(x: 75, y: 75), to: CGPoint(x: 268.5, y: 485),
                seconds: BoardMotion.flySeconds, endScale: 0.4, fades: true
            ),
        ])
    }

    func testWithReduceMotionASentPieceFadesOutWhereItWas() {
        let p = plan([.sentToTown(from: Coord(1, 1), item: wall)], reduceMotion: true)
        XCTAssertEqual(p.cells, [:])
        XCTAssertEqual(p.ghosts.map(\.kind), [
            .piece(
                item: wall, from: CGPoint(x: 75, y: 75), to: CGPoint(x: 75, y: 75),
                seconds: BoardMotion.fadeSeconds, endScale: 1, fades: true
            ),
        ])
    }

    func testTheTownwardPointIsOnTheTownTabsSideJustBelowTheBoard() {
        // The board is 7 * 46 + 6 * 6 = 358 points wide and 9 * 46 + 8 * 6 = 462 points tall.
        XCTAssertEqual(BoardMotion.townward(side: side), CGPoint(x: 268.5, y: 485))
    }

    // MARK: Other feels and the cursor

    func testTownMomentsAndGeneratorLandingsMoveNothingOnTheBoard() {
        let p = plan([
            .generatorLanded(chain: .stone, at: Coord(0, 0)),
            .coinsCollected(amount: 20, source: .building(id: 1)),
            .buildingFinished(id: 1),
            .energyStarted,
        ])
        XCTAssertTrue(p.isEmpty)
    }

    func testFeelsAtOrBeforeTheCursorDoNotPlayAgain() {
        let log = feels([.refused(at: toolShed, reason: .boardFull), .refused(at: Coord(0, 0), reason: .boardFull)])
        XCTAssertEqual(
            BoardMotion.plan(for: log, after: 1, side: side, reduceMotion: false).cells,
            [Coord(0, 0): CellMotion(id: 2, kind: .shake)]
        )
        XCTAssertTrue(BoardMotion.plan(for: log, after: 2, side: side, reduceMotion: false).isEmpty)
    }

    func testALaterFeelReplacesAnEarlierMotionInTheSameCell() {
        let p = plan([
            .spawned(from: toolShed, to: Coord(1, 7), item: twig),
            .refused(at: toolShed, reason: .boardFull),
        ])
        XCTAssertEqual(p.cells[toolShed], CellMotion(id: 2, kind: .shake))
        XCTAssertEqual(p.cells[Coord(1, 7)]?.id, 1)
    }

    // MARK: Poses

    func testEveryCellMotionEndsWithThePieceAtRest() {
        let kinds: [CellMotion.Kind] = [
            .arrive(from: CGSize(width: 52, height: 52)), .squash, .shake, .pop(peak: 1.2, delay: 0.16), .fadeIn,
        ]
        for kind in kinds {
            XCTAssertEqual(kind.pose(at: 1), .still, "\(kind)")
        }
    }

    func testAnArrivingPieceStartsSmallOnTheGeneratorAndOnlyItsCellIsRaised() {
        let arrive = CellMotion.Kind.arrive(from: CGSize(width: 52, height: 52))
        XCTAssertEqual(arrive.pose(at: 0), PiecePose(offset: CGSize(width: 52, height: 52), scaleX: 0.4, scaleY: 0.4))
        XCTAssertTrue(arrive.raisesCell)
        XCTAssertFalse(CellMotion.Kind.squash.raisesCell)
        XCTAssertFalse(CellMotion.Kind.pop(peak: 1.2, delay: 0).raisesCell)
    }

    func testAPopAfterAPullHidesTheNewPieceUntilTheCopiesMeetThenPeaksHalfwayThroughThePop() {
        let pop = CellMotion.Kind.pop(peak: 1.2, delay: BoardMotion.pullSeconds)
        XCTAssertEqual(pop.duration, BoardMotion.pullSeconds + BoardMotion.popSeconds, accuracy: 0.0001)
        XCTAssertEqual(pop.pose(at: 0).opacity, 0)
        let halfway = pop.pose(at: (BoardMotion.pullSeconds + BoardMotion.popSeconds / 2) / pop.duration)
        XCTAssertEqual(halfway.opacity, 1)
        XCTAssertEqual(halfway.scaleX, 1.2, accuracy: 0.001)
    }

    func testWithReduceMotionAPieceFadesInFromNothing() {
        XCTAssertEqual(CellMotion.Kind.fadeIn.pose(at: 0).opacity, 0)
        XCTAssertEqual(CellMotion.Kind.fadeIn.pose(at: 0.5).opacity, 0.5)
    }

    func testAPieceCopyStartsWhereItLeftAndIsGoneOnceItArrives() {
        let flight = BoardGhost.Kind.piece(
            item: wall, from: CGPoint(x: 75, y: 75), to: CGPoint(x: 268.5, y: 485), seconds: 0.45, endScale: 0.4, fades: true
        )
        XCTAssertEqual(flight.piecePose(at: 0), .still)
        XCTAssertEqual(flight.piecePose(at: 1).opacity, 0)
        let pull = BoardGhost.Kind.piece(
            item: boardStack, from: CGPoint(x: 75, y: 75), to: CGPoint(x: 153, y: 75), seconds: 0.16, endScale: 1, fades: false
        )
        XCTAssertEqual(pull.piecePose(at: 0.99).opacity, 1, "a pulling copy stays solid until it meets the other")
        XCTAssertEqual(pull.piecePose(at: 1).opacity, 0)
    }
}
