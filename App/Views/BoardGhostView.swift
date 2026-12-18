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
