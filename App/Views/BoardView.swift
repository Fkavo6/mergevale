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
    /// How many times each cell has wiggled for the idle nudge (phase 5A plan D11). A cell's count is its wiggle's
    /// trigger and only goes up, so each nudge plays once and a redraw never plays it again.
    @State private var wiggles: [Coord: Int] = [:]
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
                // Tansy's line while the tutorial runs, whenever no notice needs the place.
                .background { TutorialSlot(line: model.notice == nil ? model.tutorialLine(onTownTab: false) : nil) }
                // Drawn over the grid, so a banner taller than its room (centered on it) shows over the top row instead of
                // under it. One and two line banners sit as before.
                .zIndex(1)
                grid(side: side)
                    .padding(trayPadding)
                    .background { FrostedPanel(cornerRadius: 22) }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        // After 10 seconds with no touch, the first two pieces that can merge wiggle once (phase 5 spec section 3).
        .modifier(IdleNudgeTimer(model: model, dragging: drag != nil) { pair in
            wiggles[pair.first, default: 0] += 1
            wiggles[pair.second, default: 0] += 1
        })
        // No story scene starts in the middle of a drag (phase 5 spec section 5.2).
        .onChange(of: drag != nil) { _, dragging in
            model.setDragging(dragging)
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
            let wanted = model.wantedCells
            ForEach(Board.allCoords, id: \.self) { c in
                cell(c, side: side, wantedBy: wanted[c])
            }
            // Above every cell, the dragged one included.
            ForEach(ghosts) { ghost in
                BoardGhostView(ghost: ghost, side: side)
                    .zIndex(4)
            }
        }
        .frame(width: length(Board.width, side), height: length(Board.height, side), alignment: .topLeading)
        .coordinateSpace(name: "board")
        .spot(.board)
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

    private func cell(_ c: Coord, side: CGFloat, wantedBy: Villager?) -> some View {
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
                wantedBy: wantedBy,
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
        // The idle nudge's wiggle: the cell turns a little either way and back, in half a second. Taps and drags work
        // as usual while it plays.
        .keyframeAnimator(initialValue: 0.0, trigger: wiggles[c, default: 0]) { content, degrees in
            content.rotationEffect(.degrees(degrees))
        } keyframes: { _ in
            KeyframeTrack {
                CubicKeyframe(IdleNudge.peakDegrees, duration: IdleNudge.wiggleSeconds * 0.2)
                CubicKeyframe(-IdleNudge.peakDegrees, duration: IdleNudge.wiggleSeconds * 0.25)
                CubicKeyframe(IdleNudge.peakDegrees * 0.5, duration: IdleNudge.wiggleSeconds * 0.2)
                CubicKeyframe(-IdleNudge.peakDegrees * 0.25, duration: IdleNudge.wiggleSeconds * 0.15)
                CubicKeyframe(0, duration: IdleNudge.wiggleSeconds * 0.2)
            }
        }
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
                          let target = BoardGeometry.coord(at: value.location, side: side) else {
                        // A drag from an empty cell, or one that ends in a gap or off the board, moves nothing, but it
                        // is still a touch, so the idle nudge waits again.
                        model.noteTouch()
                        return
                    }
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
