import MergevaleCore
import SwiftUI

/// Tansy's whole poster (phase 5 spec section 5.1), opened from the Goal card: the town's name, the eight lines with the true
/// ones ticked, and below them the villagers in town, each ticked once their own order was handed over (their copy of the
/// poster). The words are live text over a paper picture, so they follow the reader's text size, and VoiceOver reads each
/// line with "true" or "not yet".
struct PosterSheet: View {
    let state: GameState
    @Environment(\.dismiss) private var dismiss

    static let close = "Close"
    static let copiesTitle = "Who has a copy"

    /// What VoiceOver reads for `line`: "A cottage for the baker, true".
    static func spoken(_ line: PosterLine, isTrue: Bool) -> String {
        "\(line.text), \(isTrue ? "true" : "not yet")"
    }

    /// What VoiceOver reads for a villager's copy.
    static func spoken(_ villager: Villager, ticked: Bool) -> String {
        ticked ? "\(villager.name), order handed over" : "\(villager.name), order not handed over yet"
    }

    /// The villagers below the lines: everyone in town, in the order they came.
    static func copies(in state: GameState) -> [Villager] {
        Villager.allCases.filter(state.isInTown)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                poster
                copies
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        // Stays put while the poster scrolls.
        .safeAreaInset(edge: .top, spacing: 0) {
            HStack {
                Spacer()
                Button(Self.close) { dismiss() }
                    .font(Typeface.scaled(Typeface.bold, size: 16, relativeTo: .callout))
                    .foregroundStyle(Palette.newGame)
                    .frame(minWidth: 44, minHeight: 44)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .background(Palette.paper)
        }
        .background(Palette.paper)
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    private var poster: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(TownName.current)
                .font(Typeface.scaled(Typeface.extraBold, size: 34, relativeTo: .largeTitle))
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(.isHeader)
            ForEach(PosterLine.allCases, id: \.self) { line in
                row(line)
            }
        }
        // Inside the printed border of the paper picture.
        .padding(.horizontal, 36)
        .padding(.top, 48)
        .padding(.bottom, 44)
        .frame(maxWidth: .infinity)
        .background { paper }
    }

    /// The paper stretches to the words, so larger text gets a longer poster.
    @ViewBuilder private var paper: some View {
        if StoryArt.has(ArtNames.posterPaper) {
            Image(decorative: ArtNames.posterPaper)
                .resizable()
                .shadow(color: .black.opacity(0.18), radius: 6, y: 4)
        } else {
            RoundedRectangle(cornerRadius: 6)
                .fill(Palette.topFillTop)
                .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Palette.newGame.opacity(0.4), lineWidth: 2).padding(12))
                .shadow(color: .black.opacity(0.18), radius: 6, y: 4)
        }
    }

    private func row(_ line: PosterLine) -> some View {
        let isTrue = state.isTrue(line)
        return HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: isTrue ? "checkmark.circle.fill" : "circle")
                .font(Typeface.scaled(Typeface.bold, size: 17, relativeTo: .body))
                .foregroundStyle(isTrue ? Palette.trueTick : Palette.hint.opacity(0.5))
            Text(line.text)
                .font(Typeface.scaled(Typeface.text, size: 17, relativeTo: .body))
                .foregroundStyle(Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Self.spoken(line, isTrue: isTrue))
    }

    private var copies: some View {
        VStack(spacing: 10) {
            Text(Self.copiesTitle)
                .font(Typeface.scaled(Typeface.bold, size: 17, relativeTo: .headline))
                .foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 88), spacing: 12)], spacing: 14) {
                ForEach(Self.copies(in: state), id: \.self) { villager in
                    copy(of: villager)
                }
            }
        }
    }

    private func copy(of villager: Villager) -> some View {
        let ticked = state.orders.delivered.contains(villager)
        return VStack(spacing: 4) {
            VillagerHead(villager: villager, face: ticked ? .happy : .calm, side: 64)
                .overlay(alignment: .bottomTrailing) {
                    if ticked {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(.white, Palette.trueTick)
                    }
                }
            Text(villager.firstName)
                .font(Typeface.scaled(Typeface.text, size: 15, relativeTo: .subheadline))
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Self.spoken(villager, ticked: ticked))
    }
}
