/// One villager's wish for one board piece (phase 5 spec sections 3 and 5.1).
public struct Order: Hashable, Codable, Sendable, Identifiable {
    /// Which rules made the order.
    public enum Kind: String, Codable, Sendable {
        /// The villager's one fixed order of chapter 1.
        case story
        /// Made from the villager's own chains, once energy is on.
        case filler
    }

    /// Counts up for each order made in this game, so a card keeps its identity while it shows.
    public let id: Int
    public let villager: Villager
    /// The piece wanted, always below the top tier: orders never ask for a town piece.
    public let item: Item
    /// Coins paid when it is handed over.
    public let coins: Int
    public let kind: Kind

    public init(id: Int, villager: Villager, item: Item, coins: Int, kind: Kind) {
        self.id = id
        self.villager = villager
        self.item = item
        self.coins = coins
        self.kind = kind
    }
}

/// The open orders and who got their story order (phase 5 spec section 7).
public struct OrderBook: Hashable, Codable, Sendable {
    /// The most orders open at once: two cards beside the Goal card.
    public static let slots = 2
    /// The most coins a saved order may pay, and the highest order number a save may hold. Both are far past anything the
    /// game makes; they only keep a strange file from overflowing a sum.
    static let maxCoins = 1_000
    static let maxID = 1_000_000_000

    /// The cards, left to right.
    public internal(set) var open: [Order]
    /// The number the next order gets.
    public internal(set) var nextID: Int
    /// Villagers whose story order was handed over: their copy of the poster is ticked.
    public internal(set) var delivered: Set<Villager>

    public init(open: [Order] = [], nextID: Int = 1, delivered: Set<Villager> = []) {
        self.open = open
        self.nextID = nextID
        self.delivered = delivered
    }

    private enum CodingKeys: String, CodingKey {
        case open, nextID, delivered
    }

    /// Reads a saved book. Orders are made again whenever they do not fit the game, so a strange one is dropped instead of
    /// making the save unreadable: one that asks for a town piece, one with a number already used, and any past the two
    /// slots. A strange reward or next number is held in range.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        delivered = try container.decode(Set<Villager>.self, forKey: .delivered)
        var kept: [Order] = []
        for order in try container.decode([Order].self, forKey: .open)
        where kept.count < OrderBook.slots && !order.item.isTopTier && (1..<OrderBook.maxID).contains(order.id)
            && !kept.contains(where: { $0.id == order.id }) {
            kept.append(Order(
                id: order.id,
                villager: order.villager,
                item: order.item,
                coins: min(max(order.coins, 0), OrderBook.maxCoins),
                kind: order.kind
            ))
        }
        open = kept
        let saved = min(max(try container.decode(Int.self, forKey: .nextID), 1), OrderBook.maxID)
        nextID = max(saved, (kept.map(\.id).max() ?? 0) + 1)
    }
}
