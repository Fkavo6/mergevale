import SwiftUI

/// The frosted look of the Soft style: a thin material under a warm white tint, a soft neutral shadow and a thin white
/// highlight along the top edge. With Reduce Transparency it is one opaque warm color instead. The board tray and the
/// panel behind the hint both use it, so text and tiles stay readable wherever the scene behind them is dark.
struct FrostedPanel: View {
    var cornerRadius: CGFloat
    var shadowRadius: CGFloat = 15
    var shadowY: CGFloat = 10

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        ZStack {
            if !reduceTransparency {
                shape.fill(.ultraThinMaterial)
            }
            shape.fill(Palette.panelTint(reduceTransparency: reduceTransparency))
            shape.strokeBorder(
                LinearGradient(
                    colors: [.white.opacity(0.8), .white.opacity(0)],
                    startPoint: .top,
                    endPoint: UnitPoint(x: 0.5, y: 0.12)
                ),
                lineWidth: 1
            )
        }
        .shadow(color: .black.opacity(0.16), radius: shadowRadius, y: shadowY)
    }
}
