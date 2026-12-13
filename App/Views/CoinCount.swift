import SwiftUI

/// The coin total in a header: the coin picture and the number, on a small light pill so it reads over the sky.
struct CoinCount: View {
    let coins: Int

    var body: some View {
        HStack(spacing: 5) {
            Image(decorative: ArtNames.coin)
                .resizable()
                .scaledToFit()
                .frame(width: 24, height: 24)
            Text("\(coins)")
                .font(Typeface.scaled(Typeface.bold, size: 17, relativeTo: .headline))
                .foregroundStyle(Palette.ink)
                .monospacedDigit()
                .lineLimit(1)
        }
        .padding(.vertical, 4)
        .padding(.leading, 5)
        .padding(.trailing, 10)
        .background(Capsule().fill(Palette.panelTint(reduceTransparency: true)))
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(coins) coins")
    }
}
