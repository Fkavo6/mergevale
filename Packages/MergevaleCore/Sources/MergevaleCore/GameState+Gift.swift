import Foundation

/// What tapping the Town Hall's gift did (phase 3 spec section 5.5).
public enum GiftResult: Equatable, Sendable {
    /// `Economy.giftCoins` coins went to the total and one bread basket to the board at `basketAt`.
    case collected(basketAt: Coord)
    /// No finished Town Hall, or today's gift was collected already. Nothing changed.
    case notReady
    /// The board has no empty cell. Nothing was given and the gift stays ready.
    case boardFull
}

extension GameState {
    /// True when the town has a finished Town Hall and no gift was collected on today's calendar date or a later one. The
    /// first gift is ready on the day the Town Hall finishes. A clock set back to an earlier date gives no extra gift.
    /// `calendar` sets when a day starts, as for the shop.
    public func giftIsReady(now: Date, calendar: Calendar) -> Bool {
        guard town.buildings.contains(where: { $0.kind == .townhall && $0.isFinished }) else { return false }
        guard let lastGiftDay else { return true }
        return ShopLedger.dayNumber(of: now, calendar: calendar) > lastGiftDay
    }

    /// Collects today's gift: the coins, and one bread basket in the empty cell nearest the middle. On a full board
    /// nothing is given. The town catches up first, so a Town Hall that has just finished has its gift ready.
    public mutating func collectGift(now: Date, calendar: Calendar) -> GiftResult {
        catchUp(now: now)
        guard giftIsReady(now: now, calendar: calendar) else { return .notReady }
        guard let spot = board.nearestEmpty(to: Economy.boardMiddle) else { return .boardFull }
        coins += Economy.giftCoins
        board[spot] = .basket(Basket())
        lastGiftDay = ShopLedger.dayNumber(of: now, calendar: calendar)
        return .collected(basketAt: spot)
    }
}
