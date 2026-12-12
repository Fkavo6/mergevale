import MergevaleCore
import SwiftUI

/// The coin shop. In 2A it sells road tiles (spec section 4.6).
struct ShopSheet: View {
    let model: GameModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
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
                Button {
                    model.buyRoad()
                } label: {
                    Text("Buy, \(Economy.roadPrice) coins")
                        .font(Typeface.scaled(Typeface.bold, size: 15, relativeTo: .subheadline))
                        .foregroundStyle(Palette.ink)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 44)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(LinearGradient(colors: [Palette.bannerTop, Palette.bannerBottom], startPoint: .top, endPoint: .bottom))
                        )
                }
                .buttonStyle(.plain)
                .disabled(model.state.coins < Economy.roadPrice)
                .opacity(model.state.coins < Economy.roadPrice ? 0.5 : 1)
            }
            Spacer()
        }
        .padding(20)
        .background(Palette.paper)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }
}
