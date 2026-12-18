import SwiftUI

/// The game's own card that asks once whether to send notes (phase 4 spec section 5.2): "Yes" shows the system's prompt,
/// "Not now" closes it. It covers both screens and the tab bar, so nothing under it can be tapped until it is answered.
/// The text grows with the reader's text size; when the card is taller than the screen it scrolls.
struct NotesAskCard: View {
    let model: GameModel
    /// The button sound for Yes and Not now (phase 5 spec section 4.3).
    let sounds: ViewSounds
    @AccessibilityFocusState private var questionFocused: Bool

    static let question = "Get a note when energy is full or a build finishes?"
    static let yes = "Yes"
    static let notNow = "Not now"

    var body: some View {
        ZStack {
            // Dims the game and takes the taps meant for it.
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture {}
                .accessibilityHidden(true)
            ViewThatFits(in: .vertical) {
                card
                ScrollView { card }
            }
            .frame(maxWidth: 420)
            .padding(24)
        }
        // VoiceOver moves to the question once the card has faded in; set at once, the move is often lost.
        .task {
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            questionFocused = true
        }
    }

    private var card: some View {
        VStack(spacing: 16) {
            Image(systemName: "bell.fill")
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(Palette.newGame)
                .accessibilityHidden(true)
            Text(Self.question)
                .font(Typeface.scaled(Typeface.bold, size: 20, relativeTo: .title3))
                .foregroundStyle(Palette.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($questionFocused)
            Button {
                sounds.play(.button)
                model.answerNotesAsk(yes: true)
            } label: {
                Text(Self.yes)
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
            Button {
                sounds.play(.button)
                model.answerNotesAsk(yes: false)
            } label: {
                Text(Self.notNow)
                    .font(Typeface.scaled(Typeface.bold, size: 16, relativeTo: .callout))
                    .foregroundStyle(Palette.newGame)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressFeel())
        }
        .padding(20)
        .background { FrostedPanel(cornerRadius: 20) }
        // VoiceOver stays inside the card until it is answered.
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
    }
}
