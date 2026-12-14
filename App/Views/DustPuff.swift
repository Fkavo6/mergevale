import SwiftUI

/// A puff of dust at the foot of a building that just finished (phase 5 spec section 4.1): five soft clouds that grow
/// outward and fade in under a second. Decorative: hidden from VoiceOver, takes no taps. The town screen shows it only
/// with Reduce Motion off, and takes it away when it is done.
struct DustPuff: View {
    /// The building's footprint width, so the puff spans its front edge.
    let width: CGFloat
    /// How long the puff lasts.
    static let seconds: Double = 0.7
    /// Where each cloud sits along the front edge (0 is the left end, 1 the right) and how wide it grows, as a share of
    /// `width`. The middle ones are the biggest.
    private static let clouds: [(place: CGFloat, size: CGFloat)] = [
        (0.1, 0.3), (0.3, 0.4), (0.5, 0.46), (0.7, 0.4), (0.9, 0.3),
    ]
    @State private var spread = false

    var body: some View {
        ZStack {
            ForEach(Self.clouds.indices, id: \.self) { i in
                let cloud = Self.clouds[i]
                Circle()
                    .fill(Palette.paper)
                    .frame(width: width * cloud.size, height: width * cloud.size)
                    .scaleEffect(spread ? 1 : 0.35)
                    .offset(x: (cloud.place - 0.5) * width * (spread ? 1.3 : 0.8), y: spread ? -width * 0.1 : 0)
                    .opacity(spread ? 0 : 0.9)
            }
        }
        .frame(width: width, height: width * 0.4)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            withAnimation(.easeOut(duration: Self.seconds)) { spread = true }
        }
    }
}
