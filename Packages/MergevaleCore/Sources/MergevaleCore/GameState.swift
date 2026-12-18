import Foundation

/// What a move did (spec section 2).
public enum MoveResult: Equatable, Sendable {
    /// Nothing changed: same cell, empty source, or a cell off the board.
    case nothing
    case moved(from: Coord, to: Coord)
    /// Two items became `item` in the target cell. `isNewDiscovery` is true the first time this item was ever made.
    case merged(into: Coord, item: Item, isNewDiscovery: Bool)
    case swapped(Coord, Coord)
}

/// What a tap on a cell did.
public enum TapResult: Equatable, Sendable {
    case notAGenerator
    /// The generator or bread basket had no empty cell to drop into. Nothing changed.
    case boardFull
    /// A generator tap with no energy left (phase 4 spec section 4.1). `nextIn` is the seconds until the next point.
    /// Nothing changed.
    case outOfEnergy(nextIn: TimeInterval)
    case spawned(at: Coord, item: Item)
}

/// A waiting generator that found a cell.
public struct GeneratorLanding: Equatable, Sendable {
    public let chain: ChainID
    public let at: Coord

    public init(chain: ChainID, at: Coord) {
        self.chain = chain
        self.at = at
    }
}

/// Everything the game saves (spec section 5).
public struct GameState: Hashable, Codable, Sendable {
    /// The save format: 1 was phase 1 (written without this key), 2 was phase 2A (the town), 3 was phase 2B (bakery,
    /// blueprints, shop), 4 was phase 3A (build timers), 5 was phase 3B (town levels and the daily gift). 6 is phase 4A
    /// (energy), 7 is phase 5B (the orders and the story).
    public static let currentVersion = 7

    public private(set) var version: Int
    public var board: Board
    /// Every item that has ever been on this board, for "new piece" moments.
    public var discovered: Set<Item>
    public var town: Town
    /// Town pieces sent from the board, oldest first. At most `storageCapacity`.
    public var storage: [Item]
    public var coins: Int
    /// Generators that could not land because the board was full. They land in the next freed cell.
    public var pendingGenerators: [ChainID]
    /// Blueprints earned or bought. The cottage is always available and never listed.
    public var ownedBlueprints: Set<BuildingKind>
    /// The shop's buy counts for the date they were made on, for the rising prices.
    public var shop: ShopLedger
    /// The highest town level whose news was given (phase 3 spec sections 5.3 and 6). The level itself is worked out from
    /// the town (`townLevel`); this only remembers what the player was told, so each level's news comes once.
    public var levelReached: Int
    /// The calendar date the Town Hall's gift was last collected on, as the shop's date key (20261212 for 12 December
    /// 2026). Nil before the first gift.
    public var lastGiftDay: Int?
    /// Energy (phase 4 spec section 4.1). Nil until the town's first cottage is finished; generator taps are free until
    /// then.
    public var energy: Energy?
    /// The scenes seen and the tutorial's progress (phase 5 spec section 7).
    public var story: StoryState
    /// The open orders and the story orders already handed over (phase 5 spec section 5.1).
    public var orders: OrderBook

    public init(
        board: Board = Board(),
        discovered: Set<Item> = [],
        town: Town = Town(),
        storage: [Item] = [],
        coins: Int = 0,
        pendingGenerators: [ChainID] = [],
        ownedBlueprints: Set<BuildingKind> = [],
        shop: ShopLedger = ShopLedger(),
        levelReached: Int = 1,
        lastGiftDay: Int? = nil,
        energy: Energy? = nil,
        story: StoryState = StoryState(),
        orders: OrderBook = OrderBook()
    ) {
        version = GameState.currentVersion
        self.board = board
        self.discovered = discovered
        self.town = town
        self.storage = storage
        self.coins = coins
        self.pendingGenerators = pendingGenerators
        self.ownedBlueprints = ownedBlueprints
        self.shop = shop
        self.levelReached = levelReached
        self.lastGiftDay = lastGiftDay
        self.energy = energy
        self.story = story
        self.orders = orders
    }

    private enum CodingKeys: String, CodingKey {
        case version, board, discovered, town, storage, coins, pendingGenerators, ownedBlueprints, shop, levelReached
        case lastGiftDay, energy, story, orders
    }

    /// The most coins a save may hold. More reads as this many, and a negative count as 0: an amount is a number to
    /// tune, so a strange one is held in range instead of sending the save away.
    static let maxCoins = 1_000_000_000

    /// Reads saves from every phase (spec section 5). A phase 1 save has no version, town, storage or coins. It loads
    /// with its board and discovered pieces unchanged, a new town, and the Clay pit added to the board. A save before
    /// version 5 has no `levelReached` and reads it as 1, so a town that already has the points hears its level news once,
    /// from the first catch-up. A saved level outside 1 to the top level is held in range. A save before version 6 has no
    /// energy and reads with energy off; the first catch-up turns it on when a cottage is finished. Energy with no
    /// finished cottage cannot be read. A save before version 7 has no story and no orders: it gets a story that
    /// fits its town (`moveStoryIn`), and its orders are made by the app's first look at the game. Milestones (the Flour sack, the Flower basket, levels, blueprints) are not handed
    /// out here: the app runs `catchUp(now:)` after reading a save and shows what it finds.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let savedVersion = try container.decodeIfPresent(Int.self, forKey: .version) ?? 1
        board = try container.decode(Board.self, forKey: .board)
        discovered = try container.decode(Set<Item>.self, forKey: .discovered)
        town = try container.decodeIfPresent(Town.self, forKey: .town) ?? Town()
        storage = try container.decodeIfPresent([Item].self, forKey: .storage) ?? []
        coins = min(max(try container.decodeIfPresent(Int.self, forKey: .coins) ?? 0, 0), GameState.maxCoins)
        pendingGenerators = try container.decodeIfPresent([ChainID].self, forKey: .pendingGenerators) ?? []
        ownedBlueprints = try container.decodeIfPresent(Set<BuildingKind>.self, forKey: .ownedBlueprints) ?? []
        shop = try container.decodeIfPresent(ShopLedger.self, forKey: .shop) ?? ShopLedger()
        let savedLevel = try container.decodeIfPresent(Int.self, forKey: .levelReached) ?? 1
        levelReached = min(max(savedLevel, 1), TownLevel.topLevel)
        lastGiftDay = try container.decodeIfPresent(Int.self, forKey: .lastGiftDay)
        energy = try container.decodeIfPresent(Energy.self, forKey: .energy)
        story = try container.decodeIfPresent(StoryState.self, forKey: .story) ?? StoryState()
        orders = try container.decodeIfPresent(OrderBook.self, forKey: .orders) ?? OrderBook()
        version = GameState.currentVersion
        if energy != nil, finishedCottages == 0 {
            throw DecodingError.dataCorruptedError(
                forKey: .energy,
                in: container,
                debugDescription: "energy is on but no cottage is finished"
            )
        }
        if savedVersion < 2 {
            pendingGenerators.append(.roofing)
            landPendingGenerators()
        }
        if savedVersion < 7 {
            moveStoryIn()
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(version, forKey: .version)
        try container.encode(board, forKey: .board)
        try container.encode(discovered, forKey: .discovered)
        try container.encode(town, forKey: .town)
        try container.encode(storage, forKey: .storage)
        try container.encode(coins, forKey: .coins)
        try container.encode(pendingGenerators, forKey: .pendingGenerators)
        try container.encode(ownedBlueprints, forKey: .ownedBlueprints)
        try container.encode(shop, forKey: .shop)
        try container.encode(levelReached, forKey: .levelReached)
        try container.encodeIfPresent(lastGiftDay, forKey: .lastGiftDay)
        try container.encodeIfPresent(energy, forKey: .energy)
        try container.encode(story, forKey: .story)
        try container.encode(orders, forKey: .orders)
    }

    /// Where the starting generators sit: the bottom row, either side of the middle.
    public static let toolShedStart = Coord(2, 8)
    public static let quarryCartStart = Coord(4, 8)
    /// The Clay pit sits between the other two. Old saves get it in the empty cell nearest this spot.
    public static let clayPitStart = Coord(3, 8)

    /// A new game: all three generators on the bottom row and two Twigs to show the first merge.
    public static func newGame() -> GameState {
        var board = Board()
        board[toolShedStart] = .generator(Generator(chain: .lumber))
        board[quarryCartStart] = .generator(Generator(chain: .stone))
        board[clayPitStart] = .generator(Generator(chain: .roofing))
        let twig = Item(chain: .lumber, tier: 1)
        board[Coord(2, 4)] = .item(twig)
        board[Coord(4, 4)] = .item(twig)
        return GameState(board: board, discovered: [twig])
    }

    /// Moves the piece in `a` to `b`: into an empty cell, merging with an equal item below the top tier, or swapping.
    @discardableResult
    public mutating func move(from a: Coord, to b: Coord) -> MoveResult {
        guard Board.contains(a), Board.contains(b), a != b, let moving = board[a] else {
            return .nothing
        }
        guard let target = board[b] else {
            board[b] = moving
            board[a] = nil
            return .moved(from: a, to: b)
        }
        if case .item(let first) = moving, case .item(let second) = target, first == second, let up = first.mergedUp {
            board[a] = nil
            board[b] = .item(up)
            story.hasMerged = true
            let isNew = discovered.insert(up).inserted
            return .merged(into: b, item: up, isNewDiscovery: isNew)
        }
        board[a] = target
        board[b] = moving
        return .swapped(a, b)
    }

    /// The chains a bread basket picks from when no blueprint is waiting.
    public static let basketChains: [ChainID] = [.lumber, .stone, .roofing]

    /// Taps the cell `c` at `now`. A generator drops one item into the nearest empty cell and uses 1 energy once energy is
    /// on; with none left the tap is refused. A bread basket drops one tier 2 piece of the next part's chain (random among
    /// the building chains with no blueprint) and uses no energy; its last piece lands in its own cell. A refused tap
    /// changes nothing.
    @discardableResult
    public mutating func tap(_ c: Coord, now: Date, rng: inout SeededRNG) -> TapResult {
        guard Board.contains(c) else { return .notAGenerator }
        switch board[c] {
        case .generator(let generator)?:
            guard let spot = board.nearestEmpty(to: c) else { return .boardFull }
            if var meter = energy {
                guard meter.spend(now: now) else {
                    return .outOfEnergy(nextIn: meter.secondsToNext(at: now) ?? Energy.secondsPerPoint)
                }
                energy = meter
            }
            let weights = Catalog.generator(generator.chain).dropWeights
            let item = Item(chain: generator.chain, tier: rng.pickWeighted(weights) + 1)
            board[spot] = .item(item)
            discovered.insert(item)
            if generator.chain == .lumber { story.hasTappedToolShed = true }
            return .spawned(at: spot, item: item)
        case .basket(let basket)?:
            let spot: Coord
            if basket.pieces == 1 {
                spot = c
            } else {
                guard let empty = board.nearestEmpty(to: c) else { return .boardFull }
                spot = empty
                board[c] = .basket(Basket(pieces: basket.pieces - 1))
            }
            let chain = nextNeededPart?.chain ?? (rng.pick(GameState.basketChains) ?? .lumber)
            let item = Item(chain: chain, tier: 2)
            board[spot] = .item(item)
            discovered.insert(item)
            return .spawned(at: spot, item: item)
        default:
            return .notAGenerator
        }
    }

    /// Puts waiting generators, oldest first, in the empty cells nearest the Clay pit's start. Returns where each landed;
    /// empty when nothing was waiting or the board is full.
    @discardableResult
    public mutating func landPendingGenerators() -> [GeneratorLanding] {
        var landed: [GeneratorLanding] = []
        while let chain = pendingGenerators.first, let spot = board.nearestEmpty(to: GameState.clayPitStart) {
            board[spot] = .generator(Generator(chain: chain))
            pendingGenerators.removeFirst()
            landed.append(GeneratorLanding(chain: chain, at: spot))
        }
        return landed
    }
}
