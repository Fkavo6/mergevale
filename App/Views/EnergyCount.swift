import SwiftUI

/// Energy in the board header (phase 4 spec section 4.2): the bolt and the points on a light pill like the coins. Hidden
/// until energy is on. A tap says how long until it is full. It redraws every few seconds, since energy comes back with
/// time, and reads the clock without changing the game. After a refill it pulses once (phase 5 spec section 4.1).
struct EnergyCount: View {
    let model: GameModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The last `GameModel.energyPulse` this count has taken care of. The model's counter grows when the New town
    /// level card closes after a refill (phase 5 decision D5), which is usually on the Town tab: the pulse then waits
    /// and plays when this count is next on screen.
    @State private var playedPulse = 0
    /// The pulse's trigger: each change plays it once.
    @State private var pulse = 0
    /// True while the Board tab, and so this count, is on screen.
    @State private var onScreen = false

    var body: some View {
        // Checked outside the timeline, so before energy is on there is no view at all and the header keeps its spacing.
        if model.state.energy != nil {
            TimelineView(.periodic(from: .now, by: 5)) { _ in
                if let reading = model.energyNow() {
                    Button {
                        model.tapEnergy()
                    } label: {
                        pill(reading)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(EnergyText.spoken(reading))
                    .accessibilityHint("Says when energy is full")
                }
            }
            // Outside the timeline's closure, so its redraw every 5 seconds never restarts the pulse. A scale takes no
            // layout room, so the header keeps its spacing.
            .keyframeAnimator(initialValue: 1.0, trigger: pulse) { content, scale in
                content.scaleEffect(scale)
            } keyframes: { _ in
                SpringKeyframe(1.18, duration: 0.18)
                SpringKeyframe(1.0, duration: 0.3)
            }
            .onAppear {
                onScreen = true
                playWaitingPulse()
            }
            .onDisappear { onScreen = false }
            .onChange(of: model.energyPulse) {
                if onScreen { playWaitingPulse() }
            }
        }
    }

    /// Plays the energy pulse once for refills not shown yet (phase 5 spec section 4.1), a moment after the level card
    /// has faded. With Reduce Motion there is no pulse: the number changing to 100 says it.
    private func playWaitingPulse() {
        guard model.energyPulse > playedPulse else { return }
        playedPulse = model.energyPulse
        guard FeelMotion.motion(for: .energyRefilled, reduceMotion: reduceMotion) == .pulse else { return }
        Task {
            try? await Task.sleep(for: .seconds(0.3))
            pulse += 1
        }
    }

    private func pill(_ reading: EnergyReading) -> some View {
        HStack(spacing: 4) {
            Image(decorative: ArtNames.energy)
                .resizable()
                .scaledToFit()
                .frame(width: 22, height: 22)
            Text("\(reading.points)")
                .font(Typeface.scaled(Typeface.bold, size: 17, relativeTo: .headline))
                .foregroundStyle(Palette.ink)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.vertical, 4)
        .padding(.leading, 5)
        .padding(.trailing, 10)
        .background(Capsule().fill(Palette.panelTint(reduceTransparency: true)))
        // 44 points of tap room around the pill.
        .frame(minWidth: 44, minHeight: 44)
        .contentShape(Rectangle())
        // It stops growing one text size before the coins do, so at the largest sizes it stays a little smaller.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }
}
