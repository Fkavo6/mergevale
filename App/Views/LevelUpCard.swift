import SwiftUI

/// The new town level card (phase 5 spec section 4.1, phase 5A plan D4): the level number, what the level brought, and a
/// short burst of confetti. With Reduce Motion it is the same card with no confetti and no grow. It covers both screens
/// and the tab bar like the notes card, and the model counts it as a cover, so the "Town level N!" banner waits until it
/// closes. Continue, a tap anywhere once it has been up for half a second, or the VoiceOver escape gesture closes it. The
/// level jingle and the success haptic play from `RootView`, not here. The text grows with the reader's text size; when
/// the card is taller than the screen it scrolls.
struct LevelUpCard: View {
    let moment: LevelMoment
    /// Closes the card: `LevelMomentLayer` passes `GameModel.closeLevelMoment()`.
    let onClose: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AccessibilityFocusState private var titleFocused: Bool
    /// False for the first half second, so a tap that was already on its way to the board does not close the card unseen.
    @State private var acceptsTaps = false
    /// True once the card has asked to close, so a second tap while it fades out does not ask again.
    @State private var closing = false
    /// False until the card is on screen. With full motion the panel grows from 85 percent as it turns true.
    @State private var shown = false

    /// The title: "Town level 2".
    static func title(level: Int) -> String {
        "Town level \(level)"
    }

    /// The button that closes the card.
    static let continueLabel = "Continue"
    /// How long the card ignores taps after it appears.
    static let tapDelay: Duration = .milliseconds(500)
    /// When VoiceOver moves to the title: once the card has faded in, since a move set at once is often lost.
    static let focusDelay: Duration = .milliseconds(400)

    var body: some View {
        ZStack {
            // Dims the game and takes the taps meant for it. Once taps are taken, a tap here closes the card.
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture { closeIfReady() }
                .accessibilityHidden(true)
            ViewThatFits(in: .vertical) {
                card
                ScrollView { card }
            }
            .frame(maxWidth: 420)
            .padding(24)
            .scaleEffect(shown || reduceMotion ? 1 : 0.85)
            // Drawn over the card, but it takes no taps, so Continue and the card still work under it.
            if FeelMotion.motion(for: .newLevel, reduceMotion: reduceMotion) == .cardWithConfetti {
                Confetti()
                    .ignoresSafeArea()
            }
        }
        .onAppear {
            withAnimation(.spring(duration: 0.35, bounce: 0.3)) { shown = true }
        }
        .task {
            try? await Task.sleep(for: Self.focusDelay)
            guard !Task.isCancelled else { return }
            titleFocused = true
        }
        .task {
            try? await Task.sleep(for: Self.tapDelay)
            guard !Task.isCancelled else { return }
            acceptsTaps = true
        }
    }

    private var card: some View {
        VStack(spacing: 14) {
            Image(systemName: "house.fill")
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(Palette.newGame)
                .accessibilityHidden(true)
            Text(Self.title(level: moment.level))
                .font(Typeface.scaled(Typeface.extraBold, size: 34, relativeTo: .largeTitle))
                .foregroundStyle(Palette.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($titleFocused)
            ForEach(Array(moment.lines.enumerated()), id: \.offset) { _, line in
                Text(line)
                    .font(Typeface.scaled(Typeface.text, size: 17, relativeTo: .body))
                    .foregroundStyle(Palette.ink)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Button {
                closeIfReady()
            } label: {
                Text(Self.continueLabel)
                    .font(Typeface.scaled(Typeface.bold, size: 17, relativeTo: .headline))
                    .foregroundStyle(Palette.ink)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(LinearGradient(colors: [Palette.bannerTop, Palette.bannerBottom], startPoint: .top, endPoint: .bottom))
                            .shadow(color: .black.opacity(0.2), radius: 4, y: 3)
                    )
            }
            .buttonStyle(PressFeel())
            .padding(.top, 4)
        }
        .padding(20)
        .background { FrostedPanel(cornerRadius: 20) }
        // A tap on the card itself closes it too; the Continue button keeps its own tap.
        .contentShape(Rectangle())
        .onTapGesture { closeIfReady() }
        // The text stops growing two sizes into the accessibility sizes, so the title still fits a phone's width in a
        // line or two. The card scrolls past that.
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        // VoiceOver stays inside the card until it is closed; the escape gesture (a two finger scrub) closes it.
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { closeIfReady() }
    }

    /// Closes the card once it has been up for half a second. An earlier tap does nothing, and so does a second one.
    private func closeIfReady() {
        guard acceptsTaps, !closing else { return }
        closing = true
        onClose()
    }
}

/// Shows `GameModel.levelMoment` as the level card over both screens and the tab bar (phase 5 spec section 4.1). It is a
/// view of its own so the fade belongs to the card alone and never animates the board or town change that reached the
/// level in the same update. A new moment (a level held under a cover, shown once the cover closes) gets a fresh card, so
/// its half second wait, VoiceOver focus and confetti start again.
struct LevelMomentLayer: View {
    let model: GameModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if let moment = model.levelMoment {
                LevelUpCard(moment: moment) { model.closeLevelMoment() }
                    .id(moment.id)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: reduceMotion ? 0.15 : 0.2), value: model.levelMoment?.id)
    }
}
