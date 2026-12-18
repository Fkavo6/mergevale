import MergevaleCore
import SwiftUI

/// The rules of the idle nudge (phase 5 spec section 3 and the table in section 4.1, phase 5A plan D11): after 10 seconds
/// of wall time with no touch on the board screen, the first two pieces that can merge wiggle once. Only the next touch
/// starts a new wait, so it plays once per idle stretch. Kept out of the view so the tests can check when it may play.
enum IdleNudge {
    /// How long the board waits after the latest touch. Wall time, never the game clock, which holds after a restart.
    static let delay: Duration = .seconds(10)
    /// The furthest a wiggling piece turns either way, in degrees.
    static let peakDegrees: Double = 6
    /// How long one wiggle lasts, in seconds.
    static let wiggleSeconds: Double = 0.5

    /// What decides whether the board may wiggle, read when a wait starts. A change in any of them starts the wait again,
    /// so they hold for the whole wait and are still true when it ends.
    struct Conditions: Equatable {
        /// Touches the model has counted (`GameModel.touchCount`).
        var touches: Int
        /// The idle nudge's motion for the Reduce Motion setting: `.wiggle`, or `.none` with Reduce Motion on.
        var motion: FeelMotion.Motion
        /// True while the board is on screen: the Board tab shows.
        var boardOnScreen: Bool
        /// True while the app is in front.
        var appActive: Bool
        /// True while a sheet, a dialog, the notes card or the level card covers the screen.
        var covered: Bool
        /// True while a piece is picked.
        var picked: Bool
        /// True while a piece is being dragged.
        var dragging: Bool

        /// True when a wiggle may play: full motion, the board on screen, the app in front, nothing covering the screen, no
        /// piece picked and no drag under way.
        var allowWiggle: Bool {
            motion == .wiggle && boardOnScreen && appActive && !covered && !picked && !dragging
        }

        /// True when a wait may start: a wiggle may play, and there was a touch since the last one. `nudgedAt` is the touch
        /// count when the board last wiggled. A tab trip, a story scene or a sheet is not a touch.
        func startWait(nudgedAt: Int?) -> Bool {
            allowWiggle && touches != nudgedAt
        }
    }
}

/// Runs the idle nudge's wait for the board (phase 5A plan D11). The wait starts again whenever the conditions change: a
/// touch the model counts, a drag starting or ending, the board coming on screen, the app coming to the front, a cover
/// opening or closing, a pick, or Reduce Motion. When the wait ends, the pair is found on the board as it is then, since
/// pieces may have moved meanwhile. After a wiggle only a touch starts the next wait.
struct IdleNudgeTimer: ViewModifier {
    let model: GameModel
    /// True while a piece is being dragged.
    let dragging: Bool
    /// Called with the two cells to wiggle.
    let onNudge: (MergeablePair) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    /// True while the board is on screen. The tab bar keeps the board alive while the Town tab shows, and says so through
    /// onAppear and onDisappear (phase 5A plan D18).
    @State private var visible = false
    /// The touch count when the board last wiggled.
    @State private var nudgedAt: Int?

    func body(content: Content) -> some View {
        let conditions = IdleNudge.Conditions(
            touches: model.touchCount,
            motion: FeelMotion.motion(for: .idleNudge, reduceMotion: reduceMotion),
            boardOnScreen: visible,
            appActive: scenePhase == .active,
            covered: model.isScreenCovered,
            picked: model.selected != nil,
            dragging: dragging
        )
        return content
            .onAppear { visible = true }
            .onDisappear { visible = false }
            .task(id: conditions) {
                guard conditions.startWait(nudgedAt: nudgedAt) else { return }
                try? await Task.sleep(for: IdleNudge.delay)
                guard !Task.isCancelled, let pair = model.state.board.firstMergeablePair() else { return }
                nudgedAt = conditions.touches
                onNudge(pair)
            }
    }
}
