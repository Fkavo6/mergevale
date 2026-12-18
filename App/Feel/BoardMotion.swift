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

    /// Adds one feel's motion to `plan`. Town feels, generator landings and deliveries move nothing here: spec 4.1 gives a
    /// landing no motion, the town's moments play on the Town tab, and a handed over piece flies off the board to its card,
    /// which the board screen draws over both (`DeliveryFlights`).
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
        case .generatorLanded, .coinsCollected, .orderDelivered, .buildingFinished, .energyStarted:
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
