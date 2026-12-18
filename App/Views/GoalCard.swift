import MergevaleCore
import SwiftUI

/// Tansy's poster as a card (phase 5 spec section 5.1): one printed line that is not true yet and, under it, what makes it
/// true next. A line that just became true shows ticked for a moment before the card moves on. While a top piece is picked
/// the card offers to send it to the town instead. A tap away from that button opens the whole poster.
struct GoalCard: View {
    let model: GameModel
    /// True while the card has the row to itself, so its text can be as large as the old hint's.
    let isAlone: Bool
    let openPoster: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The lines that were true when the card last moved on. One that is true now and not in here has its tick to show.
    @State private var movedPast: Set<PosterLine>?
    @State private var onScreen = false

    /// How long a line that just became true stays, ticked, in seconds.
    static let tickSeconds: Double = 1.2

    /// The first line that is true now but was not when the card last moved on, nil when there is none.
    static func newlyTrue(_ trueLines: Set<PosterLine>, movedPast: Set<PosterLine>?) -> PosterLine? {
        guard let movedPast else { return nil }
        return trueLines.subtracting(movedPast).min { $0.rawValue < $1.rawValue }
    }

    private var trueLines: Set<PosterLine> {
        Set(PosterLine.allCases.filter(model.state.isTrue))
    }

    /// The tick's wait starts again when any of these changes: it runs only while the card can be seen.
    private struct TickKey: Equatable {
        let line: PosterLine?
        let canBeSeen: Bool
    }

    /// False while something covers the screen, and while the Send to town row has the card's place.
    private var canBeSeen: Bool {
        onScreen && !model.isScreenCovered && model.selectedTopTierItem == nil
    }

    var body: some View {
        let ticked = Self.newlyTrue(trueLines, movedPast: movedPast)
        Group {
            if let item = model.selectedTopTierItem {
                sendRow(item)
            } else {
                // Wakes twice a minute for the time left on a build; drawing never changes the game.
                TimelineView(.periodic(from: .now, by: 30)) { _ in
                    goal(ticked: ticked)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .background { FrostedPanel(cornerRadius: 14, shadowRadius: 6, shadowY: 3) }
        .contentShape(Rectangle())
        .onTapGesture {
            model.noteTouch()
            openPoster()
        }
        .animation(.easeOut(duration: reduceMotion ? 0.15 : 0.25), value: ticked)
        .onAppear {
            onScreen = true
            if movedPast == nil { movedPast = trueLines }
        }
        .onDisappear { onScreen = false }
        // Start over: lines that were true are not any more.
        .onChange(of: trueLines) { _, now in movedPast?.formIntersection(now) }
        .task(id: TickKey(line: ticked, canBeSeen: canBeSeen)) {
            guard let ticked, canBeSeen else { return }
            try? await Task.sleep(for: .seconds(Self.tickSeconds))
            guard !Task.isCancelled else { return }
            movedPast?.insert(ticked)
        }
    }

    private var titleSize: CGFloat { isAlone ? 17 : 14 }

    private func goal(ticked: PosterLine?) -> some View {
        let card = GoalText.card(for: model.state, timeLeft: model.goalTimeLeft)
        return VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                if ticked != nil {
                    Image(systemName: "checkmark.circle.fill")
                        .font(Typeface.scaled(Typeface.bold, size: titleSize, relativeTo: .subheadline))
                        .foregroundStyle(Palette.trueTick)
                }
                Text(ticked?.text ?? card.title)
                    .font(Typeface.scaled(Typeface.bold, size: titleSize, relativeTo: .subheadline))
                    .foregroundStyle(Palette.ink)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
            }
            if ticked == nil {
                Text(card.next)
                    .font(Typeface.scaled(Typeface.text, size: isAlone ? 15 : 12, relativeTo: .subheadline))
                    .foregroundStyle(Palette.hint)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
            }
        }
        .padding(.vertical, 5)
        .id(ticked)
        .transition(.opacity)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(ticked.map { PosterSheet.spoken($0, isTrue: true) } ?? "Poster: \(card.title). \(card.next)")
        .accessibilityHint("Opens the whole poster")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { openPoster() }
        // The card's text stops growing with the text size, so a long press shows it large.
        .accessibilityShowsLargeContentViewer {
            Text("\(card.title). \(card.next)")
        }
    }

    /// "<piece> is ready for the town." with the Send to town button, as the hint panel had it. The button sits in the card,
    /// never over a cell, so a tap on another cell still moves, merges or swaps the piece.
    private func sendRow(_ item: Item) -> some View {
        HStack(spacing: 12) {
            Text("\(item.name) is ready for the town.")
                .font(Typeface.scaled(Typeface.text, size: 15, relativeTo: .subheadline))
                .foregroundStyle(Palette.hint)
                .lineLimit(3)
                .minimumScaleFactor(0.3)
                .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button {
                model.sendSelectedToTown()
            } label: {
                Text("Send to town")
                    .font(Typeface.scaled(Typeface.bold, size: 15, relativeTo: .subheadline))
                    .foregroundStyle(Palette.ink)
                    .lineLimit(1)
                    .padding(.horizontal, 12)
                    .frame(minHeight: 44)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(LinearGradient(colors: [Palette.bannerTop, Palette.bannerBottom], startPoint: .top, endPoint: .bottom))
                            .shadow(color: .black.opacity(0.2), radius: 4, y: 3)
                    )
            }
            // Its sound is the send to town sound from the feel log, so the button plays none (phase 5A contract D12).
            .buttonStyle(PressFeel())
            .spot(.sendToTown)
            .layoutPriority(1)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
    }
}
