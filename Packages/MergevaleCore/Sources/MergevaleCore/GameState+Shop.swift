import Foundation

/// What buying a shop piece did (spec 2B section 4.7).
public enum ShopBuyResult: Equatable, Sendable {
    case bought(at: Coord)
    /// The shop does not sell that piece. Nothing changed.
    case notSold
    /// Fewer coins than today's price. Nothing changed.
    case notEnoughCoins(price: Int)
    /// No empty cell for the piece. Nothing changed.
    case boardFull
}

extension GameState {
    /// Today's price of a shop piece, nil for a piece the shop does not sell. `calendar` sets when a day starts.
    public func price(of item: Item, now: Date, calendar: Calendar) -> Int? {
        Shop.price(of: item, afterBuys: shop.buys(of: item, now: now, calendar: calendar))
    }

    /// Buys one `item` at today's price and puts it on the board in the empty cell nearest the middle.
    public mutating func buyPiece(_ item: Item, now: Date, calendar: Calendar) -> ShopBuyResult {
        catchUp(now: now)
        guard let price = price(of: item, now: now, calendar: calendar) else { return .notSold }
        guard coins >= price else { return .notEnoughCoins(price: price) }
        guard let spot = board.nearestEmpty(to: Economy.boardMiddle) else { return .boardFull }
        coins -= price
        board[spot] = .item(item)
        discovered.insert(item)
        shop.record(item, now: now, calendar: calendar)
        return .bought(at: spot)
    }
}
