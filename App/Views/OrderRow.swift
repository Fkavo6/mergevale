import MergevaleCore
import SwiftUI

/// The row above the board (phase 5 spec section 5.1): the Goal card and up to two order cards beside it, in place of the
/// hint panel phases 1 to 5A had. With no order open, and while a top piece is picked, the Goal card takes the whole row. The
/// row is as tall whatever it shows, so the board never moves.
struct OrderRow: View {
    let model: GameModel
    let openPoster: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The space between two cards, in points.
    static let gap: CGFloat = 8
    /// The text size at which the row stops growing: the cards' texts fit it and shrink past it, and the board keeps its room.
    static let largestGrowth: DynamicTypeSize = .xxLarge

    /// One place for an order card. `order` is nil for the place of a card that was just handed over, until the next order
    /// slides in.
    struct Place: Identifiable, Equatable {
        /// The order's number, or a number below 0 for an empty place, so a card keeps its identity when it moves over.
        let id: Int
        let order: Order?
    }

    /// The places the row shows, from left to right. None while a top piece is picked: Send to town needs the whole row.
    static func places(_ orders: [Order?], isSending: Bool) -> [Place] {
        guard !isSending else { return [] }
        return orders.enumerated().map { Place(id: $1?.id ?? -1 - $0, order: $1) }
    }

    static func places(for model: GameModel) -> [Place] {
        places(model.orderPlaces, isSending: model.selectedTopTierItem != nil)
    }

    /// The center of the card in place `slot` of `places`, counted from the left, in a row with `frame`. The cards sit at the
    /// row's right end.
    static func cardCenter(slot: Int, places: Int, in frame: CGRect) -> CGPoint {
        let fromRight = CGFloat(places - 1 - slot) * (OrderCard.width + gap) + OrderCard.width / 2
        return CGPoint(x: frame.maxX - fromRight, y: frame.midY)
    }

    var body: some View {
        let places = Self.places(for: model)
        ruler
            .frame(maxWidth: .infinity)
            .overlay {
                HStack(spacing: Self.gap) {
                    GoalCard(model: model, isAlone: places.isEmpty, openPoster: openPoster)
                    ForEach(places) { place in
                        if let order = place.order {
                            OrderCard(
                                order: order,
                                isReady: model.state.board.firstCell(of: order.item) != nil,
                                line: StoryText.chapter1.line(for: order)
                            ) {
                                model.handOver(order.id)
                                AccessibilityNotification.Announcement(Self.handedOver(order)).post()
                            } onTap: {
                                model.tapOrder(order.id)
                            }
                            .transition(reduceMotion ? .opacity : .asymmetric(
                                insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity
                            ))
                        } else {
                            Color.clear
                                .frame(width: OrderCard.width)
                                .transition(.identity)
                        }
                    }
                }
                .animation(reduceMotion ? .easeOut(duration: 0.15) : .spring(duration: 0.35, bounce: 0.2), value: places)
            }
    }

    /// What VoiceOver says after a delivery, since the card is gone by then.
    static func handedOver(_ order: Order) -> String {
        "\(order.villager.firstName) has the \(order.item.name). \(order.coins == 1 ? "1 coin" : "\(order.coins) coins")."
    }

    /// Three hidden lines of the old hint panel's text and its padding: the row's height, whatever the cards show.
    private var ruler: some View {
        Text(" ")
            .font(Typeface.scaled(Typeface.text, size: 15, relativeTo: .subheadline))
            .lineLimit(3, reservesSpace: true)
            .dynamicTypeSize(...Self.largestGrowth)
            .frame(minHeight: 44)
            .padding(.vertical, 8)
            .hidden()
            .accessibilityHidden(true)
    }
}
