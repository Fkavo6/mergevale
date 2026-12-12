import Foundation

/// The board pieces the shop sells and their prices (spec 2B section 4.7).
public enum Shop {
    /// In the order the sheet lists them: tier 3 and 4 of Lumber, Stone and Roofing.
    public static let pieces: [Item] = [
        Item(chain: .lumber, tier: 3), Item(chain: .lumber, tier: 4),
        Item(chain: .stone, tier: 3), Item(chain: .stone, tier: 4),
        Item(chain: .roofing, tier: 3), Item(chain: .roofing, tier: 4),
    ]

    /// The first price of the day: 15 coins for tier 3, 30 for tier 4. Nil for a piece the shop does not sell.
    public static func startPrice(of item: Item) -> Int? {
        guard pieces.contains(item) else { return nil }
        return item.tier == 3 ? 15 : 30
    }

    /// The price after `buys` buys today: each buy makes it 1.5 times the last price, rounded up to a multiple of 5
    /// (tier 3: 15, 25, 40, 60, 90). Nil for a piece the shop does not sell.
    public static func price(of item: Item, afterBuys buys: Int) -> Int? {
        guard var price = startPrice(of: item) else { return nil }
        for _ in 0..<max(0, buys) {
            price = (price * 3 + 9) / 10 * 5
        }
        return price
    }
}

/// What the shop sold on one day, per piece. Counts made on an earlier day than `now` do not count (spec 2B 4.7).
public struct ShopLedger: Hashable, Codable, Sendable {
    /// The start of the day the counts belong to. Nil before the first buy.
    public private(set) var day: Date?
    public private(set) var buys: [Item: Int]

    public init() {
        day = nil
        buys = [:]
    }

    /// How many of `item` were bought today. 0 once `now` is on a later day than the counts. A `now` on an earlier
    /// day (the clock was set back) keeps them, so going back never makes a piece cheaper.
    public func buys(of item: Item, now: Date, calendar: Calendar) -> Int {
        guard let day, calendar.startOfDay(for: now) <= day else { return 0 }
        return buys[item] ?? 0
    }

    /// Counts one buy of `item` at `now`, starting a new day's counts first when `now` is on a later day.
    public mutating func record(_ item: Item, now: Date, calendar: Calendar) {
        let today = calendar.startOfDay(for: now)
        if day == nil || today > day! {
            day = today
            buys = [:]
        }
        buys[item, default: 0] += 1
    }
}
