import SwiftUI

/// The coin total in a header: the coin picture and the number, on a small light pill so it reads over the sky. Where
/// coins fly to it (the town header, phase 5 spec section 4.1) a rise rolls up as they land; everywhere else, and with
/// Reduce Motion, the number changes at once, as before phase 5.
struct CoinCount: View {
    let coins: Int
    /// Seconds a rise waits before it rolls up, so the digits turn as the flying coins land. Nil (the Board header and
    /// the Shop) shows every change at once, with no roll.
    var rollDelay: Double? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The number still on show while a rise waits for its coins to land; nil while the count shows `coins`.
    @State private var lagging: Int? = nil
    /// The wait before the roll, cancelled when the total changes again.
    @State private var roll: Task<Void, Never>? = nil

    var body: some View {
        HStack(spacing: 5) {
            Image(decorative: ArtNames.coin)
                .resizable()
                .scaledToFit()
                .frame(width: 24, height: 24)
            number(lagging ?? coins)
        }
        .padding(.vertical, 4)
        .padding(.leading, 5)
        .padding(.trailing, 10)
        .background(Capsule().fill(Palette.panelTint(reduceTransparency: true)))
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityElement(children: .ignore)
        // VoiceOver always reads the real total, never the number still waiting to roll.
        .accessibilityLabel("\(coins) coins")
        .onChange(of: coins) { old, new in
            roll?.cancel()
            let from = lagging ?? old
            guard Self.rollsUp(from: from, to: new, rollDelay: rollDelay, reduceMotion: reduceMotion),
                  let rollDelay else {
                lagging = nil
                return
            }
            // Two quick collects: the number from before the first stays up, so one roll covers both.
            lagging = from
            roll = Task {
                try? await Task.sleep(for: .seconds(rollDelay))
                guard !Task.isCancelled else { return }
                withAnimation(.snappy(duration: 0.45)) { lagging = nil }
            }
        }
    }

    /// The number on the pill. Its digits roll only where a rise rolls up (`rollDelay` set, Reduce Motion off);
    /// anywhere else it is the plain text it was before phase 5, with no content transition of its own.
    @ViewBuilder private func number(_ shown: Int) -> some View {
        let text = Text("\(shown)")
            .font(Typeface.scaled(Typeface.bold, size: 17, relativeTo: .headline))
            .foregroundStyle(Palette.ink)
            .monospacedDigit()
            .lineLimit(1)
        if rollDelay != nil && !reduceMotion {
            text.contentTransition(.numericText(value: Double(shown)))
        } else {
            text
        }
    }

    /// True when a change from `old` to `new` coins rolls up after the flight (phase 5 spec section 4.1): only a rise,
    /// only where coins fly to this count (`rollDelay` set), and not with Reduce Motion, where the count changes at
    /// once. A spend always changes at once.
    static func rollsUp(from old: Int, to new: Int, rollDelay: Double?, reduceMotion: Bool) -> Bool {
        rollDelay != nil && new > old
            && FeelMotion.motion(for: .collectCoins, reduceMotion: reduceMotion) == .coinFlightAndRoll
    }
}
