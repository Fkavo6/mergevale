### Task 11: Board motion

The board plays its four moments from spec 4.1, each with its Reduce Motion version taken from `FeelMotion` (Task 8): a generator tap (the piece arcs in and the generator squashes; reduced: the piece fades in), a refused tap (the generator shakes once; reduced: nothing, the banner as today), a merge (by tap, copies of the two lower pieces pull together, then the new piece pops to `FeelMotion.mergePop(tier:)` with a sparkle; by drag, only the pop and the sparkle; reduced: the new piece fades in) and send to town (a copy flies off and fades; reduced: it fades out where it was). A basket's last piece lands in the basket's own cell (`from == to`), so it pops in place.

How it works: a pure planner, `BoardMotion.plan(for:after:side:reduceMotion:)`, turns the feels past the view's cursor into a `BoardMotionPlan`: a `CellMotion` per moving cell and a list of `BoardGhost`s (piece copies and sparkles drawn over the cells). `BoardView` keeps `@State` cursor, `visible`, `motions` and `ghosts`. Each cell is wrapped in a `KeyframeAnimator` keyed on its motion's id, which hands `CellView` a `PiecePose` for the picture and badge only. The tile, its border, its tap area and its accessibility element never move, the picture takes no taps, and no `.animation(_:value:)` is tied to board state. A cell's motion is removed just after it ends, so a cell is drawn above the others only while its piece flies. The animator's value starts and ends at 1, which is the rest pose, so a motion that is missed, cut short or replaced leaves the piece simply showing. Ghosts never take taps, are hidden from VoiceOver and are removed after `BoardMotion.longestSeconds`. The board state changes at once as it does today; motion only draws on top.

Send to town, choice: the copy flies inside the board's own coordinate space toward `BoardMotion.townward(side:)` (half a cell below the board, three quarters across, which is the Town tab's side of the bar) and fades on the way. It does not fly in a RootView overlay. Why: an overlay would need the grid's global frame passed up to RootView through a new observable or preference, and RootView is already changed by Tasks 9, 13, 14 and 16. The end point is an estimate either way (D8: there is no tab bar frame API, and the iOS 26 floating bar sits elsewhere). The copy fades out before it reaches the bar, so a board-local flight looks the same with no new plumbing. The Town tab badge that says where the piece went is Task 14's.

**Files:**
- Create: `App/Feel/BoardMotion.swift` (`CellMotion`, `PiecePose`, `View.piecePose(_:)`, `BoardGhost`, `BoardMotionPlan`, `BoardMotion`)
- Create: `App/Views/Sparkle.swift`
- Create: `App/Views/BoardGhostView.swift`
- Modify: `App/Views/CellView.swift` (lines 8 to 12 the stored properties; lines 62 to 64 the end of `picture`, which also stops taking taps; lines 76 to 77 the end of `badge`)
- Modify: `App/Views/BoardView.swift` (the whole file, as Task 10 left it)
- Test: `AppTests/BoardMotionTests.swift` (new)

- [ ] **Step 1: Write the failing test**

Create `AppTests/BoardMotionTests.swift`:

```swift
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
```

- [ ] **Step 2: Run it and see it fail**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/BoardMotionTests 2>&1 | tail -30
```

Expected: the test target does not build. The tail lists `Cannot find 'CellMotion' in scope`, `Cannot find 'BoardMotion' in scope`, `Cannot find 'BoardGhost' in scope` and `Cannot find 'PiecePose' in scope`, then `Testing cancelled because the build failed.`, `** TEST FAILED **` and `The following build commands failed:` naming `BoardMotionTests.swift`.

- [ ] **Step 3: Write the planner**

Create `App/Feel/BoardMotion.swift`:

```swift
import MergevaleCore
import SwiftUI

/// How a piece moves inside its cell for one board moment (phase 5 spec section 4.1). The tile, its border and its tap
/// area stay where they are; only the picture and its badge move. Every kind ends with the piece at rest, so a motion
/// that is cut short, or never starts, leaves the piece simply showing.
struct CellMotion: Equatable, Sendable {
    /// The feel that started it. A new id plays the motion again, even when the kind is the same.
    let id: Int
    /// How the piece moves.
    let kind: Kind

    /// The kinds of cell motion.
    enum Kind: Equatable, Sendable {
        /// The piece flies in from `from` away (the generator's center minus this cell's center) along an arc, growing
        /// from small to full size.
        case arrive(from: CGSize)
        /// The generator squashes a little as it drops a piece.
        case squash
        /// The generator shakes once: the tap was refused.
        case shake
        /// The piece stays hidden for `delay` seconds while the two merging copies pull together, then pops up to `peak`
        /// times its size and back.
        case pop(peak: CGFloat, delay: Double)
        /// The piece fades in: the Reduce Motion version of a spawn or a merge.
        case fadeIn
    }
}

/// A piece's offset, scale and opacity at one moment of a motion.
struct PiecePose: Equatable, Sendable {
    /// How far the piece is from its place, in points.
    var offset: CGSize = .zero
    /// The piece's width as a share of its size at rest.
    var scaleX: CGFloat = 1
    /// The piece's height as a share of its size at rest.
    var scaleY: CGFloat = 1
    /// How much of the piece shows, from 0 (none) to 1.
    var opacity: Double = 1

    /// The piece in place at full size.
    static let still = PiecePose()
}

extension View {
    /// Squashes, moves and fades this picture by `pose`, around its own center.
    func piecePose(_ pose: PiecePose) -> some View {
        scaleEffect(x: pose.scaleX, y: pose.scaleY)
            .offset(pose.offset)
            .opacity(pose.opacity)
    }
}

extension CellMotion.Kind {
    /// How long the motion runs, in seconds.
    var duration: Double {
        switch self {
        case .arrive: return BoardMotion.arriveSeconds
        case .squash: return BoardMotion.squashSeconds
        case .shake: return BoardMotion.shakeSeconds
        case .pop(_, let delay): return delay + BoardMotion.popSeconds
        case .fadeIn: return BoardMotion.fadeSeconds
        }
    }

    /// True for a piece that flies over other cells, so its cell is drawn above them.
    var raisesCell: Bool {
        if case .arrive = self { return true }
        return false
    }

    /// Where the piece is when `progress` of the motion has run: 0 at the start, 1 (or more) at the end, where every kind
    /// is at rest.
    func pose(at progress: Double) -> PiecePose {
        guard progress < 1 else { return .still }
        let t = CGFloat(max(0, progress))
        switch self {
        case .arrive(let from):
            let eased = 1 - (1 - t) * (1 - t)
            let lift = BoardMotion.arcLift(for: from)
            let scale = 0.4 + 0.6 * eased
            return PiecePose(
                offset: CGSize(width: from.width * (1 - eased), height: from.height * (1 - eased) - lift * 4 * t * (1 - t)),
                scaleX: scale,
                scaleY: scale
            )
        case .squash:
            let amount = sin(CGFloat.pi * t)
            return PiecePose(scaleX: 1 + 0.08 * amount, scaleY: 1 - 0.1 * amount)
        case .shake:
            return PiecePose(offset: CGSize(width: 7 * sin(t * 6 * CGFloat.pi) * (1 - t), height: 0))
        case .pop(let peak, let delay):
            let seconds = t * CGFloat(duration)
            guard seconds >= CGFloat(delay) else { return PiecePose(opacity: 0) }
            let u = min(1, (seconds - CGFloat(delay)) / CGFloat(BoardMotion.popSeconds))
            let scale = 1 + (peak - 1) * sin(CGFloat.pi * u)
            return PiecePose(scaleX: scale, scaleY: scale)
        case .fadeIn:
            return PiecePose(opacity: Double(t))
        }
    }
}

/// A short lived picture drawn above the cells for one moment: a copy of a piece that moves and then goes, or a sparkle.
/// It is drawn from the feel itself, because the board has already changed when the view sees the feel.
struct BoardGhost: Equatable, Identifiable, Sendable {
    /// The feel that made a ghost and its place among that feel's ghosts, so every ghost has its own id.
    struct Key: Hashable, Sendable {
        /// The feel's id.
        let feel: Int
        /// 0 for the feel's first ghost, 1 for its second, and so on.
        let slot: Int
    }

    /// Which feel made it, and which of that feel's ghosts it is.
    let id: Key
    /// What it draws and how it moves.
    let kind: Kind

    /// The kinds of ghost.
    enum Kind: Equatable, Sendable {
        /// A copy of `item` going from `from` to `to` (board points) in `seconds`, shrinking to `endScale` and fading on the
        /// way when `fades` is true. It is gone once it gets there.
        case piece(item: Item, from: CGPoint, to: CGPoint, seconds: Double, endScale: CGFloat, fades: Bool)
        /// A small burst of sparkles at `at` for a merge to `tier`, starting after `delay` seconds.
        case sparkle(at: CGPoint, tier: Int, delay: Double)
    }
}

extension BoardGhost.Kind {
    /// How long the ghost waits before it starts, in seconds.
    var delay: Double {
        switch self {
        case .piece: return 0
        case .sparkle(_, _, let delay): return delay
        }
    }

    /// How long the ghost runs once it starts, in seconds.
    var seconds: Double {
        switch self {
        case .piece(_, _, _, let seconds, _, _): return seconds
        case .sparkle: return BoardMotion.sparkleSeconds
        }
    }

    /// For a piece copy: how far it has moved from its start, its size and how much of it shows when `progress` (0 to 1)
    /// of its run has played. It shrinks toward its end size, fades on the way when it fades, and is gone once it gets
    /// there. The easing comes from the animation's timing curve. A sparkle draws itself from the progress, so it gets
    /// the rest pose.
    func piecePose(at progress: Double) -> PiecePose {
        guard case .piece(_, let from, let to, _, let endScale, let fades) = self else { return .still }
        guard progress < 1 else { return PiecePose(opacity: 0) }
        let t = CGFloat(max(0, progress))
        let scale = 1 + (endScale - 1) * t
        return PiecePose(
            offset: CGSize(width: (to.x - from.x) * t, height: (to.y - from.y) * t),
            scaleX: scale,
            scaleY: scale,
            opacity: fades ? Double(1 - t) : 1
        )
    }
}

/// The motion for a batch of feels: the cells that move and the ghosts to draw over them.
struct BoardMotionPlan: Equatable {
    /// The motion of each cell that moves.
    var cells: [Coord: CellMotion] = [:]
    /// The copies and sparkles to draw over the cells, in order.
    var ghosts: [BoardGhost] = []

    /// True when nothing on the board moves.
    var isEmpty: Bool { cells.isEmpty && ghosts.isEmpty }
}

/// Turns the game's feels into board motion (phase 5 spec section 4.1), as pure math the tests can check. The full or the
/// Reduce Motion version of each moment comes from `FeelMotion`. The board view keeps a cursor and hands over the feels
/// past it; the model and the board state never wait for any of this.
enum BoardMotion {
    /// A spawned piece's flight from the generator to its cell, in seconds.
    static let arriveSeconds: Double = 0.32
    /// The generator's squash as it drops a piece.
    static let squashSeconds: Double = 0.24
    /// The refused generator's shake.
    static let shakeSeconds: Double = 0.36
    /// The two copies of a tap merge pulling together, before the new piece pops.
    static let pullSeconds: Double = 0.16
    /// The new piece's pop, after any pull.
    static let popSeconds: Double = 0.3
    /// Every Reduce Motion fade, in or out.
    static let fadeSeconds: Double = 0.2
    /// A piece sent to the town flying off the board.
    static let flySeconds: Double = 0.45
    /// The sparkle burst over a merged piece.
    static let sparkleSeconds: Double = 0.45
    /// Longer than any motion above with its delay, after which the view removes the ghosts.
    static let longestSeconds: Double = 0.8
    /// How far the target's copy in a tap merge moves toward the moving one, as a share of the distance between them, so
    /// both pieces pull together (spec 4.1).
    static let meetShare: CGFloat = 0.25

    /// The motion for the feels past `cursor`, in order; a later feel replaces an earlier one's motion in the same cell.
    /// `side` is the cell side in points.
    static func plan(for feels: [Feel], after cursor: Int, side: CGFloat, reduceMotion: Bool) -> BoardMotionPlan {
        var plan = BoardMotionPlan()
        for feel in feels where feel.id > cursor {
            add(feel, to: &plan, side: side, reduceMotion: reduceMotion)
        }
        return plan
    }

    /// Where a piece sent to the town heads: half a cell past the board's bottom edge, three quarters of the way across,
    /// which is the Town tab's side of the two tab bar. An estimate, since the system tab bar gives no position (phase 5A
    /// decision D8); the piece fades out before it gets there.
    static func townward(side: CGFloat) -> CGPoint {
        let corner = BoardGeometry.center(Coord(Board.width - 1, Board.height - 1), side: side)
        return CGPoint(x: (corner.x + side / 2) * 0.75, y: corner.y + side)
    }

    /// How far a piece arriving at `to` starts from its cell: the center of `from` minus the center of `to`.
    static func offset(from: Coord, to: Coord, side: CGFloat) -> CGSize {
        let start = BoardGeometry.center(from, side: side)
        let end = BoardGeometry.center(to, side: side)
        return CGSize(width: start.x - end.x, height: start.y - end.y)
    }

    /// How high a flying piece arcs above the straight line: more for a longer flight, from 24 to 90 points.
    static func arcLift(for offset: CGSize) -> CGFloat {
        min(max(hypot(offset.width, offset.height) * 0.3, 24), 90)
    }

    /// Adds one feel's motion to `plan`. Town feels and generator landings move nothing on the board: spec 4.1 gives a
    /// landing no motion, and the town's moments play on the Town tab.
    private static func add(_ feel: Feel, to plan: inout BoardMotionPlan, side: CGFloat, reduceMotion: Bool) {
        let id = feel.id
        switch feel.event {
        case .spawned(let from, let to, let item):
            switch FeelMotion.motion(for: .generatorTap, reduceMotion: reduceMotion) {
            case .arcAndSquash where from == to:
                // A bread basket's last piece lands in the basket's own cell: nothing to fly, so it pops in place.
                plan.cells[to] = CellMotion(id: id, kind: .pop(peak: FeelMotion.mergePop(tier: item.tier), delay: 0))
            case .arcAndSquash:
                plan.cells[to] = CellMotion(id: id, kind: .arrive(from: offset(from: from, to: to, side: side)))
                plan.cells[from] = CellMotion(id: id, kind: .squash)
            case .fadeIn:
                plan.cells[to] = CellMotion(id: id, kind: .fadeIn)
            default:
                break
            }
        case .refused(let at, _):
            if FeelMotion.motion(for: .refusedTap, reduceMotion: reduceMotion) == .shake {
                plan.cells[at] = CellMotion(id: id, kind: .shake)
            }
        case .merged(let from, let into, let item, _, let byDrag):
            switch FeelMotion.motion(for: .merge, reduceMotion: reduceMotion) {
            case .pullAndPop:
                addMerge(id: id, from: from, into: into, item: item, byDrag: byDrag, to: &plan, side: side)
            case .fadeIn:
                plan.cells[into] = CellMotion(id: id, kind: .fadeIn)
            default:
                break
            }
        case .sentToTown(let from, let item):
            let start = BoardGeometry.center(from, side: side)
            switch FeelMotion.motion(for: .sendToTown, reduceMotion: reduceMotion) {
            case .flyToTab:
                let flight = BoardGhost.Kind.piece(
                    item: item, from: start, to: townward(side: side), seconds: flySeconds, endScale: 0.4, fades: true
                )
                plan.ghosts.append(BoardGhost(id: BoardGhost.Key(feel: id, slot: 0), kind: flight))
            case .fadeOutWithBadge:
                let fade = BoardGhost.Kind.piece(
                    item: item, from: start, to: start, seconds: fadeSeconds, endScale: 1, fades: true
                )
                plan.ghosts.append(BoardGhost(id: BoardGhost.Key(feel: id, slot: 0), kind: fade))
            default:
                break
            }
        case .generatorLanded, .coinsCollected, .buildingFinished, .energyStarted:
            break
        }
    }

    /// A full motion merge. By tap, copies of the two lower pieces pull together, then the new piece pops with a sparkle.
    /// By drag, the finger already brought the piece over the target, so the new piece only pops.
    private static func addMerge(
        id: Int, from: Coord, into: Coord, item: Item, byDrag: Bool, to plan: inout BoardMotionPlan, side: CGFloat
    ) {
        let peak = FeelMotion.mergePop(tier: item.tier)
        let target = BoardGeometry.center(into, side: side)
        guard !byDrag, from != into, item.tier > 1 else {
            plan.cells[into] = CellMotion(id: id, kind: .pop(peak: peak, delay: 0))
            plan.ghosts.append(
                BoardGhost(id: BoardGhost.Key(feel: id, slot: 0), kind: .sparkle(at: target, tier: item.tier, delay: 0))
            )
            return
        }
        let source = BoardGeometry.center(from, side: side)
        let meet = CGPoint(x: target.x + (source.x - target.x) * meetShare, y: target.y + (source.y - target.y) * meetShare)
        let lower = Item(chain: item.chain, tier: item.tier - 1)
        plan.cells[into] = CellMotion(id: id, kind: .pop(peak: peak, delay: pullSeconds))
        plan.ghosts += [
            BoardGhost(
                id: BoardGhost.Key(feel: id, slot: 0),
                kind: .piece(item: lower, from: source, to: meet, seconds: pullSeconds, endScale: 1, fades: false)
            ),
            BoardGhost(
                id: BoardGhost.Key(feel: id, slot: 1),
                kind: .piece(item: lower, from: target, to: meet, seconds: pullSeconds, endScale: 1, fades: false)
            ),
            BoardGhost(id: BoardGhost.Key(feel: id, slot: 2), kind: .sparkle(at: target, tier: item.tier, delay: pullSeconds)),
        ]
    }
}
```

- [ ] **Step 4: Run it and see it pass**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/BoardMotionTests 2>&1 | tail -30
```

Expected: `Executed 18 tests, with 0 failures` and `** TEST SUCCEEDED **`.

- [ ] **Step 5: Commit the planner**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Feel/BoardMotion.swift AppTests/BoardMotionTests.swift && git commit -m "App: board motion plans for each board feel, full and Reduce Motion" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

- [ ] **Step 6: Add the sparkle and the ghost view**

Create `App/Views/Sparkle.swift`:

```swift
import SwiftUI

/// A small burst of sparkles over a piece that was just merged (phase 5 spec section 4.1): a few gold and orange stars fly
/// out from the middle of the cell, grow, then shrink and fade. A higher tier sends them a little farther. Decorative:
/// hidden from VoiceOver and never takes a tap.
struct Sparkle: View {
    /// The tier of the merged piece.
    let tier: Int
    /// The cell side, in points.
    let side: CGFloat
    /// How far the burst has run: 0 at the start, where nothing shows yet, and 1 at the end, where it is gone.
    let progress: Double

    /// How many stars one burst has.
    static let count = 6

    var body: some View {
        let reach = Self.reach(tier: tier, side: side) * CGFloat(min(max(progress, 0), 1))
        ZStack {
            ForEach(0..<Self.count, id: \.self) { i in
                let angle = Self.angle(of: i)
                Image(systemName: "sparkle")
                    .font(.system(size: side * 0.24, weight: .bold))
                    .foregroundStyle(i.isMultiple(of: 2) ? Palette.topBorder : Palette.selection)
                    .scaleEffect(Self.starScale(at: progress))
                    .offset(x: cos(angle) * reach, y: sin(angle) * reach)
            }
        }
        .opacity(Self.opacity(at: progress))
        .frame(width: side, height: side)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    /// The direction of star `i`, in radians: spread evenly around the circle and turned a little, so no star points
    /// straight up.
    static func angle(of i: Int) -> CGFloat {
        CGFloat(i) / CGFloat(count) * 2 * .pi + 0.35
    }

    /// How far the stars fly from the middle of the cell: just past its edge, a little farther for a higher tier.
    static func reach(tier: Int, side: CGFloat) -> CGFloat {
        side * (0.42 + 0.03 * CGFloat(tier))
    }

    /// A star's size at `progress`: nothing at the start and the end, full size halfway.
    static func starScale(at progress: Double) -> CGFloat {
        CGFloat(sin(Double.pi * min(max(progress, 0), 1)))
    }

    /// How much of the burst shows at `progress`: all of it for the first half, then less until nothing at the end.
    static func opacity(at progress: Double) -> Double {
        progress < 0.5 ? 1 : max(0, 2 - 2 * progress)
    }
}
```

Create `App/Views/BoardGhostView.swift`:

```swift
import MergevaleCore
import SwiftUI

/// One short lived picture over the board's cells (phase 5 spec section 4.1): a copy of a piece sliding from one point to
/// another, or a sparkle burst. It plays once, from the moment it appears, and `BoardView` removes it after
/// `BoardMotion.longestSeconds`. Decorative: hidden from VoiceOver and never takes a tap, so play goes on under it.
struct BoardGhostView: View {
    /// What to draw and how it moves.
    let ghost: BoardGhost
    /// The cell side, in points.
    let side: CGFloat

    /// Turns true once on appear, which starts the one run.
    @State private var started = false

    var body: some View {
        KeyframeAnimator(initialValue: 0.0, trigger: started) { progress in
            picture(at: progress)
        } keyframes: { _ in
            KeyframeTrack {
                LinearKeyframe(0.0, duration: ghost.kind.delay)
                LinearKeyframe(1.0, duration: ghost.kind.seconds, timingCurve: .easeOut)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear { started = true }
    }

    /// The ghost when `progress` of its run has played.
    @ViewBuilder private func picture(at progress: Double) -> some View {
        switch ghost.kind {
        case .piece(let item, let from, _, _, _, _):
            Image(decorative: ArtNames.item(item))
                .resizable()
                .scaledToFit()
                .frame(width: side * CellView.artShare, height: side * CellView.artShare)
                .piecePose(ghost.kind.piecePose(at: progress))
                .position(from)
        case .sparkle(let at, let tier, _):
            Sparkle(tier: tier, side: side, progress: progress)
                .position(at)
        }
    }
}
```

- [ ] **Step 7: Give CellView a pose for its picture and badge**

In `App/Views/CellView.swift`, make three edits. The memberwise initializer keeps working for callers that pass no pose, since the new property has a default.

Replace (lines 8 to 12):

```swift
    let occupant: Occupant?
    let isSelected: Bool
    /// What a basket tap would give; only a basket's label reads it. It is the next part's chain at tier 2, and nil
    /// when no blueprint is waiting.
    let basketGives: Item?
```

with:

```swift
    let occupant: Occupant?
    let isSelected: Bool
    /// What a basket tap would give; only a basket's label reads it. It is the next part's chain at tier 2, and nil
    /// when no blueprint is waiting.
    let basketGives: Item?
    /// Where the picture and its badge are during a board moment (phase 5 spec section 4.1). The tile, its border, its
    /// tap area and its VoiceOver element never move. At rest unless the board is playing a moment.
    var pose: PiecePose = .still
```

Replace (lines 62 to 64, the end of `picture`):

```swift
            .frame(width: side * Self.artShare, height: side * Self.artShare)
            .frame(width: side, height: side)
    }
```

with:

```swift
            .frame(width: side * Self.artShare, height: side * Self.artShare)
            .frame(width: side, height: side)
            .piecePose(pose)
            // A picture flying in over other cells must never catch their taps; the tile under it takes the cell's own.
            .allowsHitTesting(false)
    }
```

Replace (lines 76 to 77, in `badge`):

```swift
            .frame(width: side, height: side, alignment: .bottomTrailing)
            .accessibilityHidden(true)
```

with:

```swift
            .frame(width: side, height: side, alignment: .bottomTrailing)
            .piecePose(pose)
            .accessibilityHidden(true)
```

- [ ] **Step 8: Play the motion in BoardView**

Replace the whole of `App/Views/BoardView.swift` (as Task 10 left it) with:

```swift
import MergevaleCore
import SwiftUI

/// The 7 by 9 board, with the notice banner just above it. Pieces move by drag, or by tapping one cell and then
/// another. A generator or a bread basket spawns on a tap, so it is picked up with a long press or the VoiceOver action
/// "Pick up to move" instead (so no move needs dragging).
///
/// The board's moments move its pieces (phase 5 spec section 4.1): a spawned piece arcs in from its generator, a refused
/// generator shakes, a merge pulls together and pops with a sparkle, and a piece sent to the town flies off toward the
/// Town tab. Each has its Reduce Motion version. The board state has already changed when a moment plays and the motion
/// is drawn on top of it, so a moment that is missed or cut short leaves the piece simply showing, and no motion ever
/// holds up a tap.
struct BoardView: View {
    let model: GameModel

    private struct DragInfo: Equatable {
        let from: Coord
        var offset: CGSize
    }

    /// Resets by itself when the gesture ends or is cancelled (a call, the app leaving), so a piece never stays lifted.
    @GestureState private var drag: DragInfo?
    private let bannerGap: CGFloat = 8
    /// Space between the grid and the edge of the tray.
    private let trayPadding: CGFloat = 8

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// True while the board is on screen. The tab view keeps this view alive behind the Town tab, where its moments must
    /// not play unseen (phase 5A decision D18).
    @State private var visible = false
    /// The id of the last feel this view has handled. It jumps to the newest feel on appear, so moments from before (at
    /// launch, or while the Town tab showed) never replay (phase 5A decision D2).
    @State private var cursor = 0
    /// The motion each cell is playing. A motion is removed once it has run, so a cell raised for a flight drops back to
    /// the others' level before the next piece flies across it.
    @State private var motions: [Coord: CellMotion] = [:]
    /// The piece copies and sparkles drawn over the cells, each removed once it has played.
    @State private var ghosts: [BoardGhost] = []

    var body: some View {
        GeometryReader { geo in
            let trayInset = trayPadding * 2
            let side = BoardGeometry.side(for: CGSize(
                width: geo.size.width - trayInset,
                height: geo.size.height - NoticeBanner.height - bannerGap - trayInset
            ))
            VStack(spacing: bannerGap) {
                NoticeBanner(notice: model.notice) { id in
                    model.dismissNotice(id: id)
                }
                .frame(height: NoticeBanner.height)
                // Drawn over the grid, so a banner taller than its room (centered on it) shows over the top row instead of
                // under it. One and two line banners sit as before.
                .zIndex(1)
                grid(side: side)
                    .padding(trayPadding)
                    .background { FrostedPanel(cornerRadius: 22) }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .onAppear {
            visible = true
            cursor = model.feels.last?.id ?? cursor
        }
        .onDisappear {
            visible = false
        }
    }

    private func grid(side: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            ForEach(Board.allCoords, id: \.self) { c in
                cell(c, side: side)
            }
            // Above every cell, the dragged one included.
            ForEach(ghosts) { ghost in
                BoardGhostView(ghost: ghost, side: side)
                    .zIndex(4)
            }
        }
        .frame(width: length(Board.width, side), height: length(Board.height, side), alignment: .topLeading)
        .coordinateSpace(name: "board")
        // Every feel past the cursor plays, so the feels of one action (a merge and a landing) or of two quick actions
        // in one update all count.
        .onChange(of: model.feels.last?.id) {
            play(side: side)
        }
    }

    /// What a bread basket would drop now: the next part's chain at tier 2. Nil with no blueprint waiting.
    private var basketGives: Item? {
        model.state.nextNeededPart.map { Item(chain: $0.chain, tier: 2) }
    }

    private func cell(_ c: Coord, side: CGFloat) -> some View {
        let dragged = drag?.from == c
        let motion = motions[c]
        // Read here, not inside the animator, which redraws the cell on every frame of a motion.
        let occupant = model.state.board[c]
        let isSelected = model.selected == c
        let gives = basketGives
        return KeyframeAnimator(initialValue: 1.0, trigger: motion?.id) { progress in
            CellView(
                occupant: occupant,
                isSelected: isSelected,
                basketGives: gives,
                pose: motion?.kind.pose(at: progress) ?? .still
            )
        } keyframes: { _ in
            // From the start of the motion to its end. Progress 1 is the piece at rest, and a cell with no motion draws its
            // piece at rest whatever the progress, so a run cut short, never started or cleared leaves the piece showing.
            KeyframeTrack {
                MoveKeyframe(0.0)
                LinearKeyframe(1.0, duration: motion?.kind.duration ?? 0)
            }
        }
        .frame(width: side, height: side)
        .scaleEffect(dragged ? 1.1 : 1)
        .offset(dragged ? (drag?.offset ?? .zero) : .zero)
        .onTapGesture {
            model.tapCell(c)
        }
        .onLongPressGesture(minimumDuration: 0.4) {
            model.pick(c)
        }
        .gesture(
            DragGesture(minimumDistance: 6, coordinateSpace: .named("board"))
                .updating($drag) { value, state, _ in
                    guard model.state.board[c] != nil else { return }
                    state = DragInfo(from: c, offset: value.translation)
                }
                .onEnded { value in
                    guard model.state.board[c] != nil,
                          let target = BoardGeometry.coord(at: value.location, side: side) else { return }
                    model.drop(from: c, to: target)
                }
        )
        .accessibilityAction(named: "Pick up to move") {
            model.pick(c)
        }
        .accessibilityActions {
            if case .item(let item)? = model.state.board[c], item.isTopTier {
                Button("Send to town") { model.sendToTown(from: c) }
            }
        }
        .position(BoardGeometry.center(c, side: side))
        // The dragged piece above all, then a piece flying in from its generator above the cells it crosses.
        .zIndex(dragged ? 3 : (motion?.kind.raisesCell == true ? 2 : 0))
    }

    /// Plays the feels past the cursor and moves the cursor to the newest. Off screen it only moves the cursor, so nothing
    /// plays late when the board comes back.
    private func play(side: CGFloat) {
        let feels = model.feels
        guard let newest = feels.last?.id, newest > cursor else { return }
        let after = cursor
        cursor = newest
        guard visible else { return }
        let plan = BoardMotion.plan(for: feels, after: after, side: side, reduceMotion: reduceMotion)
        motions.merge(plan.cells) { _, new in new }
        for (c, motion) in plan.cells {
            Task {
                // A little past the motion's end. A cell whose motion was replaced meanwhile keeps the newer one.
                try? await Task.sleep(for: .seconds(motion.kind.duration + 0.05))
                if motions[c]?.id == motion.id {
                    motions[c] = nil
                }
            }
        }
        guard !plan.ghosts.isEmpty else { return }
        ghosts += plan.ghosts
        let played = Set(plan.ghosts.map(\.id))
        Task {
            try? await Task.sleep(for: .seconds(BoardMotion.longestSeconds))
            ghosts.removeAll { played.contains($0.id) }
        }
    }

    /// The length of `count` cells of `side` points and the gaps between them.
    private func length(_ count: Int, _ side: CGFloat) -> CGFloat {
        CGFloat(count) * side + CGFloat(count - 1) * BoardGeometry.gap
    }
}
```

What changed from Task 10's file: the doc comment's second paragraph; the `reduceMotion`, `visible`, `cursor`, `motions` and `ghosts` properties; `onAppear` and `onDisappear` on the GeometryReader; the ghost layer and the `onChange` in `grid`; the `KeyframeAnimator` around `CellView` in `cell`, with the dragged cell's zIndex raised from 1 to 3 so a piece flying in (zIndex 2) never covers it; and the new `play(side:)`, which removes each cell's motion just after it ends (so a cell is raised only while its piece flies) and each ghost after `BoardMotion.longestSeconds`. The gestures, the VoiceOver actions and the layout are unchanged. Task 15's idle nudge keeps its own `visible` flag and does not read this one.

- [ ] **Step 9: Build and run the whole app suite**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test 2>&1 | tail -30
```

Expected: `** TEST SUCCEEDED **` with 0 failures. No existing test changes: no test builds a `CellView`, and no model code changed.

- [ ] **Step 10: Manual check on the spare simulator**

Build, install and open the app on the spare iPhone 17e only (never 60D753E3):

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' -derivedDataPath /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/dd-5a build 2>&1 | tail -3
xcrun simctl boot E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED 2>/dev/null; open -a Simulator --args -CurrentDeviceUDID E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED
xcrun simctl install E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/dd-5a/Build/Products/Debug-iphonesimulator/Mergevale.app
xcrun simctl launch E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale
```

Expected: `** BUILD SUCCEEDED **`, then the app opens on the Board tab. Start a new game (the New game icon in the header, then Start over) and look at each of these:

1. At rest: every piece sits centered in its tile at full size, nothing faded. Nothing plays on launch.
2. Generator tap: tap the Tool shed. The new piece leaves the shed small, arcs up and lands in its cell at full size; the shed's picture squashes a little. The flying piece passes over the cells in its way, never under them.
3. Rapid taps: tap the Tool shed about eight times fast. Every tap spawns (none ignored), each piece arcs in, and when the taps stop no piece is left small, faded or off center.
4. Tap merge: tap one Twig, then the other. Two Twig copies pull toward each other, then a Plank pops (grows about a fifth and settles) in the second cell with a few gold and orange sparkles. The first cell is empty at once.
5. Drag merge: drag one piece onto an equal one. Only the pop and the sparkles play; the dragged piece does not snap back. Merge up to a higher tier (Beam, Frame): the pop is a little bigger.
6. Drag during a flight: tap a generator and at once drag the arriving piece. The drag picks it up and follows the finger, and the dragged piece draws above every other cell.
7. Refused tap: fill the board (or run out of energy) and tap a generator. Its picture shakes sideways once and the banner shows as before; the tile and its border stay put.
8. Send to town: get a top tier piece (merge up, or buy tier 4 pieces in the Shop on the Town tab and merge them), pick it and press Send to town. A copy flies down toward the right (the Town tab's side), shrinks and fades. The cell is empty at once.
9. Tab switch: spawn and merge a few times, switch to the Town tab, collect coins or wait, then come back to the Board tab. Nothing replays on return.
10. VoiceOver (Settings > Accessibility > VoiceOver on the simulator): focus moves cell by cell as before and never lands on a flying copy or a sparkle.
11. Reduce Motion: in the simulator's own Settings app, Accessibility > Motion > Reduce Motion on, then back to Mergevale. A spawned piece fades in (no arc, no squash); a refused tap does not shake (the banner still shows); a merged piece fades in (no pull, pop or sparkle) for both tap and drag; a sent piece fades out in its cell. Turn Reduce Motion off again afterwards.

Not checkable here: how smooth it feels on a real phone (Flynn's device test in Task 17), and the sounds and haptics that go with each moment (Task 9, RootView).

- [ ] **Step 11: Commit**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Views/Sparkle.swift App/Views/BoardGhostView.swift App/Views/CellView.swift App/Views/BoardView.swift && git commit -m "App: board moments move (spawn arc, refused shake, merge pull and pop, send to town flight)" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

