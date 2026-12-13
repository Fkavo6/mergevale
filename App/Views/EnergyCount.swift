import SwiftUI

/// Energy in the board header (phase 4 spec section 4.2): the bolt and the points on a light pill like the coins. Hidden
/// until energy is on. A tap says how long until it is full. It redraws every few seconds, since energy comes back with
/// time, and reads the clock without changing the game.
struct EnergyCount: View {
    let model: GameModel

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
