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

/// What handing over an order's piece did.
public enum DeliverResult: Equatable, Sendable {
    /// No open order has that number. Nothing changed.
    case noSuchOrder
    /// The wanted piece is not on the board. Nothing changed.
    case pieceMissing
    /// The piece left the board from `from` and its coins went to the total.
    case delivered(Order, from: Coord)
}

extension GameState {
    /// The highest tier a filler order may ask for: 3 at town level 1, 4 at level 2, 5 at level 3 (phase 5 spec section 3).
    public var topOrderTier: Int {
        min(townLevel.level, TownLevel.topLevel) + 2
    }

    /// Brings the cards up to date (phase 5 spec section 5.1): open story orders first, in the villagers' order, then the
    /// filler orders already showing that still fit, then new ones made with `rng`. Filler orders need energy to be on.
    /// Safe to call after every action; with nothing to change it changes nothing and draws no random number.
    public mutating func refreshOrders(rng: inout SeededRNG) {
        var cards: [Order] = []
        for villager in openStoryOrders.prefix(OrderBook.slots) {
            let shown = orders.open.first { $0.kind == .story && $0.villager == villager }
            cards.append(shown ?? makeOrder(for: villager, item: villager.storyItem, kind: .story))
        }
        if energy != nil {
            for old in orders.open where old.kind == .filler && cards.count < OrderBook.slots {
                if canAsk(old.villager, for: old.item), fits(old.villager, old.item, beside: cards) { cards.append(old) }
            }
            while cards.count < OrderBook.slots, let new = makeFiller(beside: cards, rng: &rng) { cards.append(new) }
        }
        orders.open = cards
    }

    /// Hands over the piece order `id` wants: the first matching one on the board in reading order. Pieces in the town's
    /// storage do not count. The order's card leaves; `refreshOrders` brings the next one.
    public mutating func deliver(_ id: Int) -> DeliverResult {
        guard let i = orders.open.firstIndex(where: { $0.id == id }) else { return .noSuchOrder }
        let order = orders.open[i]
        guard let spot = board.firstCell(of: order.item) else { return .pieceMissing }
        board[spot] = nil
        coins += order.coins
        orders.open.remove(at: i)
        if order.kind == .story { orders.delivered.insert(order.villager) }
        return .delivered(order, from: spot)
    }

    /// Villagers whose story order is open, in the order the cards show them.
    private var openStoryOrders: [Villager] {
        Villager.allCases.filter { !orders.delivered.contains($0) && storyOrderOpens($0) }
    }

    /// When each story order opens (the table in spec section 5.3). Ada's and Bryn's wait for their generator to land.
    private func storyOrderOpens(_ villager: Villager) -> Bool {
        switch villager {
        case .mavis: return story.hasMerged || finishedCottages >= 1
        case .tansy: return orders.delivered.contains(.mavis)
        case .otto, .ada, .len, .bryn:
            return isInTown(villager) && board.hasGenerator(villager.storyItem.chain)
        }
    }

    /// True when `villager` may have a filler order for `item`: in town, from an own chain whose generator is on the board.
    private func canAsk(_ villager: Villager, for item: Item) -> Bool {
        isInTown(villager) && villager.orderChains.contains(item.chain) && board.hasGenerator(item.chain)
    }

    /// No two cards ask for the same piece, and no two come from the same villager.
    private func fits(_ villager: Villager, _ item: Item, beside cards: [Order]) -> Bool {
        !cards.contains { $0.villager == villager || $0.item == item }
    }

    /// A new filler order: a villager picked evenly among those who can ask for something, then a piece picked evenly among
    /// theirs. Nil when nobody can ask.
    private mutating func makeFiller(beside cards: [Order], rng: inout SeededRNG) -> Order? {
        let wishes = Villager.allCases.map { villager in
            villager.orderChains
                .flatMap { chain in (2...topOrderTier).map { Item(chain: chain, tier: $0) } }
                .filter { canAsk(villager, for: $0) && fits(villager, $0, beside: cards) }
        }
        let able = Villager.allCases.indices.filter { !wishes[$0].isEmpty }
        guard let who = rng.pick(able), let item = rng.pick(wishes[who]) else { return nil }
        return makeOrder(for: Villager.allCases[who], item: item, kind: .filler)
    }

    private mutating func makeOrder(for villager: Villager, item: Item, kind: Order.Kind) -> Order {
        let id = orders.nextID
        // Past a billion orders the count stands still, as a saved one would.
        orders.nextID = min(id + 1, OrderBook.maxID)
        return Order(id: id, villager: villager, item: item, coins: Economy.orderReward(tier: item.tier), kind: kind)
    }
}
