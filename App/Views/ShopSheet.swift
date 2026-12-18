import MergevaleCore
import SwiftUI

/// The coin shop: road tiles (spec 2A section 4.6) and the pieces for the board (spec 2B section 4.7). The title and the
/// coins stay put while the rows scroll, so the coins are in view next to every buy button.
struct ShopSheet: View {
    let model: GameModel
    /// The button sound for every buy (phase 5 spec section 4.3).
    let sounds: ViewSounds
    @Environment(\.dismiss) private var dismiss
    /// Counts up when the calendar day changes, so a sheet left open past midnight works out today's prices again.
    @State private var dayTick = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 8)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    roadRow
                    Text("Pieces")
                        .font(Typeface.scaled(Typeface.bold, size: 17, relativeTo: .headline))
                        .foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                    ForEach(Shop.pieces, id: \.self) { item in
                        pieceRow(item)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
        }
        .background(Palette.paper)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
            dayTick += 1
        }
    }

    /// Who keeps the shop: Len, from the day he arrives (phase 5 spec section 2.2, item 8). Nil before.
    static func keeper(in state: GameState) -> Villager? {
        state.isInTown(.len) ? .len : nil
    }

    private var header: some View {
        HStack {
            if let keeper = Self.keeper(in: model.state) {
                VillagerHead(villager: keeper, side: 44)
                    .accessibilityElement()
                    .accessibilityLabel("\(keeper.name) keeps the shop")
            }
            Text("Shop")
                .font(Typeface.scaled(Typeface.extraBold, size: 28, relativeTo: .title))
                .foregroundStyle(Palette.ink)
            Spacer()
            CoinCount(coins: model.state.coins)
            Button("Close") { dismiss() }
                .font(Typeface.scaled(Typeface.bold, size: 16, relativeTo: .callout))
                .foregroundStyle(Palette.newGame)
                .frame(minWidth: 44, minHeight: 44)
        }
    }

    private var roadRow: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(hex: 0xD9C29A))
                .frame(width: 44, height: 44)
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color(hex: 0xC4AA7C), lineWidth: 2))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("Road tile")
                    .font(Typeface.scaled(Typeface.bold, size: 17, relativeTo: .headline))
                    .foregroundStyle(Palette.ink)
                Text("You have \(model.state.town.roadStock) to lay. Buildings earn only when they touch a road.")
                    .font(Typeface.scaled(Typeface.text, size: 14, relativeTo: .footnote))
                    .foregroundStyle(Palette.hint)
            }
            Spacer(minLength: 8)
            buyButton(
                "Buy, \(Economy.roadPrice) coins",
                enabled: model.state.coins >= Economy.roadPrice,
                label: Self.roadBuyLabel
            ) {
                model.buyRoad()
            }
        }
    }

    /// What VoiceOver reads on the road button, with too few coins as well (the button is dimmed then, like a piece's).
    static var roadBuyLabel: String {
        "Buy road tile, \(Economy.roadPrice) coins"
    }

    /// Today's price of `item`. Reading `dayTick` here makes the rows work their prices out again after midnight.
    private func todaysPrice(of item: Item) -> Int {
        _ = dayTick
        return model.price(of: item) ?? 0
    }

    /// A piece the shop sells: its picture on the cell fill, its name, where it lands and the buy button with today's
    /// price. The button is off with too few coins, and says "Board full" when no cell is free. At the largest text
    /// sizes the button drops under the name, so neither is cut off.
    private func pieceRow(_ item: Item) -> some View {
        let price = todaysPrice(of: item)
        let boardFull = model.state.board.emptyCount == 0
        let button = buyButton(
            boardFull ? "Board full" : "Buy, \(price) coins",
            enabled: !boardFull && model.state.coins >= price,
            label: boardFull ? "Buy \(item.name), board full" : "Buy \(item.name), \(price) coins"
        ) {
            model.buyPiece(item)
        }
        .fixedSize()
        let who = HStack(spacing: 12) {
            Image(decorative: ArtNames.item(item))
                .resizable()
                .scaledToFit()
                .padding(2)
                .frame(width: 44, height: 44)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Palette.cellFill(reduceTransparency: true)))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.name)
                    .font(Typeface.scaled(Typeface.bold, size: 17, relativeTo: .headline))
                    .foregroundStyle(Palette.ink)
                Text("Lands on the board")
                    .font(Typeface.scaled(Typeface.text, size: 14, relativeTo: .footnote))
                    .foregroundStyle(Palette.hint)
            }
            .fixedSize(horizontal: true, vertical: false)
        }
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                who
                Spacer(minLength: 8)
                button
            }
            VStack(alignment: .leading, spacing: 8) {
                who
                button.frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
    }

    /// The gold button. Off and dimmed when `enabled` is false. `label` is what VoiceOver reads when the words on the
    /// button alone do not say what it buys. Every buy plays the button sound and nothing else (contract D12); an off
    /// button cannot be tapped, so it stays silent.
    private func buyButton(
        _ title: String,
        enabled: Bool,
        label: String? = nil,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            sounds.play(.button)
            action()
        } label: {
            Text(title)
                .font(Typeface.scaled(Typeface.bold, size: 15, relativeTo: .subheadline))
                .foregroundStyle(Palette.ink)
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(LinearGradient(colors: [Palette.bannerTop, Palette.bannerBottom], startPoint: .top, endPoint: .bottom))
                )
        }
        .buttonStyle(PressFeel())
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.5)
        .accessibilityLabel(label ?? title)
    }
}
