import Foundation

/// The board pieces the shop sells and their prices (spec 2B section 4.7).
public enum Shop {
    /// In the order the sheet lists them: tier 3 and 4 of Lumber, Stone and Roofing.
    public static let pieces: [Item] = [
        Item(chain: .lumber, tier: 3), Item(chain: .lumber, tier: 4),
        Item(chain: .stone, tier: 3), Item(chain: .stone, tier: 4),
        Item(chain: .roofing, tier: 3), Item(chain: .roofing, tier: 4),
    ]

    /// The most buys that raise a price. A larger count (a damaged save) costs the same as this many, so the price
    /// can never overflow or take long to work out.
    static let buysCounted = 20

    /// The first price of the day: `Economy.shopTier3StartPrice` for tier 3, `Economy.shopTier4StartPrice` for tier 4.
    /// Nil for a piece the shop does not sell.
    public static func startPrice(of item: Item) -> Int? {
        guard pieces.contains(item) else { return nil }
        return item.tier == 3 ? Economy.shopTier3StartPrice : Economy.shopTier4StartPrice
    }

    /// The price after `buys` buys today: each buy makes it 1.5 times the last price, rounded up to a multiple of 5
    /// (tier 3: 15, 25, 40, 60, 90). Counts past 20 cost the same as 20. Nil for a piece the shop does not sell.
    public static func price(of item: Item, afterBuys buys: Int) -> Int? {
        guard var price = startPrice(of: item) else { return nil }
        for _ in 0..<min(max(0, buys), buysCounted) {
            price = (price * 3 + 9) / 10 * 5
        }
        return price
    }
}

/// What the shop sold on one calendar date, per piece. Counts made on an earlier date than `now` do not count (spec 2B
/// 4.7).
public struct ShopLedger: Hashable, Codable, Sendable {
    /// The date the counts belong to, as year * 10000 + month * 100 + day (December 12, 2026 is 20261212). Nil before
    /// the first buy.
    public private(set) var day: Int?
    public private(set) var buys: [Item: Int]

    public init() {
        day = nil
        buys = [:]
    }

    /// The calendar date of `date` as read in `calendar`'s time zone, always on the Gregorian calendar. The Town Hall's
    /// daily gift uses the same date key.
    static func dayNumber(of date: Date, calendar: Calendar) -> Int {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        let parts = gregorian.dateComponents([.year, .month, .day], from: date)
        return (parts.year ?? 0) * 10_000 + (parts.month ?? 0) * 100 + (parts.day ?? 0)
    }

    /// How many of `item` were bought today. 0 once `now` is on a later date than the counts. A `now` on an earlier
    /// date (the clock was set back) keeps them, so going back never makes a piece cheaper. The same date in another
    /// time zone keeps them too.
    public func buys(of item: Item, now: Date, calendar: Calendar) -> Int {
        guard let day, ShopLedger.dayNumber(of: now, calendar: calendar) <= day else { return 0 }
        return buys[item] ?? 0
    }

    /// Counts one buy of `item` at `now`, starting a new date's counts first when `now` is on a later date.
    public mutating func record(_ item: Item, now: Date, calendar: Calendar) {
        let today = ShopLedger.dayNumber(of: now, calendar: calendar)
        // The same date, or an earlier one after the clock was set back, keeps the counts.
        let keepsCounts = day.map { today <= $0 } ?? false
        if !keepsCounts {
            day = today
            buys = [:]
        }
        buys[item, default: 0] += 1
    }

    // MARK: Saving

    private enum CodingKeys: String, CodingKey {
        case day, buys
    }

    /// One piece's count as saved: `{"item": {...}, "count": n}`.
    private struct Entry: Codable {
        let item: Item
        let count: Int
    }

    /// Reads the saved shape. An entry with a count below 1 or a piece the shop does not sell is dropped, a missing
    /// `buys` reads as empty, and a count is held at the most the price counts, so a damaged save cannot overflow later.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        day = try container.decodeIfPresent(Int.self, forKey: .day)
        buys = [:]
        for entry in try container.decodeIfPresent([Entry].self, forKey: .buys) ?? [] {
            guard entry.count >= 1, Shop.pieces.contains(entry.item) else { continue }
            buys[entry.item] = max(buys[entry.item] ?? 0, min(entry.count, Shop.buysCounted))
        }
    }

    /// Writes `day` and `buys` as a list of `{"item": {...}, "count": n}` in the order the shop lists its pieces.
    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(day, forKey: .day)
        let entries = buys.keys.sorted(by: ShopLedger.listsBefore).map { Entry(item: $0, count: buys[$0] ?? 0) }
        try container.encode(entries, forKey: .buys)
    }

    /// The shop's own pieces come in the shop's order, then any other piece by chain and tier.
    private static func listsBefore(_ a: Item, _ b: Item) -> Bool {
        let first = Shop.pieces.firstIndex(of: a)
        let second = Shop.pieces.firstIndex(of: b)
        switch (first, second) {
        case let (i?, j?): return i < j
        case (_?, nil): return true
        case (nil, _?): return false
        case (nil, nil): return (a.chain.rawValue, a.tier) < (b.chain.rawValue, b.tier)
        }
    }
}
