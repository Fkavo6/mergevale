import MergevaleCore
import SwiftUI

/// One villager's wish (phase 5 spec section 5.1): their portrait with the coins it pays, and the piece they want, ticked
/// once one is on the board. Then the piece's name gives way to the Hand over button, whose touch area is the lower 44
/// points of the card. A tap anywhere else has the villager say their line in the banner.
struct OrderCard: View {
    let order: Order
    /// True while a piece it wants is on the board.
    let isReady: Bool
    /// The villager's line, which VoiceOver reads with the card.
    let line: String
    let onHandOver: () -> Void
    let onTap: () -> Void

    /// The card's width: two of them and a readable Goal card fit the narrowest phone (measured; phase 5B plan, D6).
    static let width: CGFloat = 76
    static let handOver = "Hand over"

    /// What VoiceOver reads: who, their line, what it pays, and whether the piece is there.
    static func spoken(_ order: Order, line: String, isReady: Bool) -> String {
        let coins = order.coins == 1 ? "1 coin" : "\(order.coins) coins"
        return "\(order.villager.name): \(line) Pays \(coins)." + (isReady ? " A \(order.item.name) is on the board." : "")
    }

    var body: some View {
        VStack(spacing: 2) {
            HStack(spacing: 0) {
                VillagerHead(villager: order.villager, side: 34)
                    .overlay(alignment: .bottomLeading) { pay.offset(x: -3, y: 4) }
                Image(decorative: ArtNames.item(order.item))
                    .resizable()
                    .scaledToFit()
                    .frame(width: 34, height: 34)
                    .overlay(alignment: .topTrailing) {
                        if isReady {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(.white, Palette.trueTick)
                                .offset(x: 2, y: -2)
                        }
                    }
            }
            .frame(maxHeight: .infinity)
            if isReady {
                // Keeps the room; the button itself is drawn in the overlay with its full touch area.
                Color.clear.frame(height: Self.buttonHeight)
            } else {
                Text(order.item.name)
                    .font(Typeface.scaled(Typeface.bold, size: 12, relativeTo: .subheadline))
                    .foregroundStyle(Palette.ink)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                    .multilineTextAlignment(.center)
                    .frame(height: Self.buttonHeight)
            }
        }
        .padding(5)
        .frame(width: Self.width)
        .frame(maxHeight: .infinity)
        .background { FrostedPanel(cornerRadius: 14, shadowRadius: 6, shadowY: 3) }
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
        .overlay(alignment: .bottom) {
            if isReady { handOverButton }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Self.spoken(order, line: line, isReady: isReady))
        .accessibilityHint(isReady ? "Hands it over" : "Says it again in the banner")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { isReady ? onHandOver() : onTap() }
        // Voice Control: "Tap Hand over", or the villager's name.
        .accessibilityInputLabels(isReady ? [Self.handOver, order.villager.firstName] : [order.villager.firstName])
        .accessibilityShowsLargeContentViewer {
            Text("\(order.villager.firstName): \(order.item.name), \(order.coins) coins")
        }
    }

    /// How tall the visible button is. Its touch area is 44.
    private static let buttonHeight: CGFloat = 24

    private var handOverButton: some View {
        Button(action: onHandOver) {
            Text(Self.handOver)
                .font(Typeface.scaled(Typeface.bold, size: 13, relativeTo: .subheadline))
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 3)
                .frame(maxWidth: .infinity)
                .frame(height: Self.buttonHeight)
                .background(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(LinearGradient(colors: [Palette.bannerTop, Palette.bannerBottom], startPoint: .top, endPoint: .bottom))
                        .shadow(color: .black.opacity(0.2), radius: 2, y: 1)
                )
                .padding(.horizontal, 5)
                .padding(.bottom, 5)
                .frame(height: 44, alignment: .bottom)
                .contentShape(Rectangle())
        }
        // Its sound is the order delivered sound from the feel log, so the button plays none (phase 5A contract D12).
        .buttonStyle(PressFeel())
    }

    /// The coins it pays, on a small light pill over the portrait's corner.
    private var pay: some View {
        HStack(spacing: 1) {
            Image(decorative: ArtNames.coin)
                .resizable()
                .scaledToFit()
                .frame(width: 11, height: 11)
            Text("\(order.coins)")
                .font(Typeface.fixed(Typeface.bold, size: 11))
                .foregroundStyle(Palette.ink)
        }
        .padding(.leading, 2)
        .padding(.trailing, 4)
        .padding(.vertical, 1)
        .background(Capsule().fill(Palette.panelTint(reduceTransparency: true)).shadow(color: .black.opacity(0.25), radius: 1, y: 1))
    }
}
