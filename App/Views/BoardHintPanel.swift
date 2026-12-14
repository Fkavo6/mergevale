import MergevaleCore
import SwiftUI

/// The frosted panel above the board: the rest hint, the picked hint, or "<piece> is ready for the town." with the
/// "Send to town" button.
struct BoardHintPanel: View {
    let model: GameModel

    var body: some View {
        // All three are laid out in the same spot and only one shows, so the panel always has the tallest one's
        // height and the board does not move when a piece is picked.
        ZStack(alignment: .topLeading) {
            hintText(Self.restHint, showing: model.selected == nil)
            hintText(Self.pickedHint, showing: model.selected != nil && !model.canSendSelected)
            sendRow
        }
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .topLeading)
        // A frosted panel behind the hint keeps it readable where it runs over the dark pines.
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background { FrostedPanel(cornerRadius: 14, shadowRadius: 6, shadowY: 3) }
    }

    private static let longestTopTierName = ChainID.allCases
        .map { Catalog.chain($0).tierNames.last ?? "" }
        .max { $0.count < $1.count } ?? ""

    private static let restHint = "Tap the Tool shed, Clay pit or Quarry cart for pieces. Drag two matching pieces together to merge them."
    private static let pickedHint = "Tap another cell to move, merge or swap."

    /// "<piece> is ready for the town." with the "Send to town" button, in the same spot as the hints (so the board
    /// does not move) and shown while a top tier piece is picked. The button sits in the panel, never over a cell, so a
    /// tap on another cell still moves, merges or swaps the piece.
    private var sendRow: some View {
        let item = model.selectedTopTierItem
        return HStack(spacing: 12) {
            // Hidden, it still lays out the longest top tier name, so the panel never grows when it shows.
            hintText("\(item?.name ?? Self.longestTopTierName) is ready for the town.", showing: true)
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
            // Its sound is the send to town sound from the feel log (Task 7), so the button plays none (contract D12).
            .buttonStyle(PressFeel())
            .layoutPriority(1)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        }
        .opacity(item == nil ? 0 : 1)
        .allowsHitTesting(item != nil)
        .accessibilityHidden(item == nil)
    }

    /// The hint grows up to the first accessibility text size and stops there. Past it, the short picked hint would
    /// fill its 3 lines at full size and, hidden or not, push the board down by about 90 points. A long hint shrinks
    /// until it fits 3 lines.
    private func hintText(_ text: String, showing: Bool) -> some View {
        Text(text)
            .font(Typeface.scaled(Typeface.text, size: 15, relativeTo: .subheadline))
            .foregroundStyle(Palette.hint)
            .lineLimit(3)
            .minimumScaleFactor(0.3)
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .opacity(showing ? 1 : 0)
            .accessibilityHidden(!showing)
    }
}
