/// A merge piece: a chain and a tier from 1 to the chain's top tier.
public struct Item: Hashable, Codable, Sendable {
    public let chain: ChainID
    public let tier: Int

    /// `tier` must be in `1...topTier` of the chain.
    public init(chain: ChainID, tier: Int) {
        precondition((1...Catalog.chain(chain).topTier).contains(tier), "tier out of range")
        self.chain = chain
        self.tier = tier
    }

    private enum CodingKeys: String, CodingKey {
        case chain, tier
    }

    /// Refuses a saved tier outside the chain's range instead of crashing later.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let chain = try container.decode(ChainID.self, forKey: .chain)
        let tier = try container.decode(Int.self, forKey: .tier)
        guard (1...Catalog.chain(chain).topTier).contains(tier) else {
            throw DecodingError.dataCorruptedError(forKey: .tier, in: container, debugDescription: "tier out of range")
        }
        self.chain = chain
        self.tier = tier
    }

    public var name: String { Catalog.chain(chain).name(ofTier: tier) }

    /// True for the piece that goes to the town. Two of these do not merge.
    public var isTopTier: Bool { tier == Catalog.chain(chain).topTier }

    /// The item two of these merge into, or nil at the top tier.
    public var mergedUp: Item? {
        isTopTier ? nil : Item(chain: chain, tier: tier + 1)
    }
}

/// A generator on the board. Tapping it drops an item of its chain.
public struct Generator: Hashable, Codable, Sendable {
    public let chain: ChainID

    public init(chain: ChainID) {
        self.chain = chain
    }

    public var name: String { Catalog.generator(chain).name }
}

/// A bread basket from the Bakery oven (spec 2B section 4.3). Each tap drops one tier 2 piece; it is gone after the
/// last.
public struct Basket: Hashable, Codable, Sendable {
    /// Pieces still in it, from 1 to `Economy.basketPieces`.
    public let pieces: Int

    public init(pieces: Int = Economy.basketPieces) {
        precondition((1...Economy.basketPieces).contains(pieces), "basket count out of range")
        self.pieces = pieces
    }

    private enum CodingKeys: String, CodingKey {
        case pieces
    }

    /// Refuses a saved count outside the range instead of crashing later.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let pieces = try container.decode(Int.self, forKey: .pieces)
        guard (1...Economy.basketPieces).contains(pieces) else {
            throw DecodingError.dataCorruptedError(
                forKey: .pieces,
                in: container,
                debugDescription: "basket count out of range"
            )
        }
        self.pieces = pieces
    }
}

/// What can sit in a cell.
public enum Occupant: Hashable, Codable, Sendable {
    case item(Item)
    case generator(Generator)
    case basket(Basket)
}

/// The 7 by 9 merge board (spec section 2). Cells are stored row by row from the top left.
public struct Board: Hashable, Codable, Sendable {
    public static let width = 7
    public static let height = 9

    public private(set) var cells: [Occupant?]

    /// An empty board.
    public init() {
        cells = Array(repeating: nil, count: Board.width * Board.height)
    }

    private enum CodingKeys: String, CodingKey {
        case cells
    }

    /// Refuses saved data with the wrong number of cells.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let cells = try container.decode([Occupant?].self, forKey: .cells)
        guard cells.count == Board.width * Board.height else {
            throw DecodingError.dataCorruptedError(forKey: .cells, in: container, debugDescription: "wrong cell count")
        }
        self.cells = cells
    }

    /// Every cell, row by row from the top left. This order is also the tie order of `nearestEmpty`.
    public static let allCoords: [Coord] = (0..<Board.height).flatMap { y in (0..<Board.width).map { x in Coord(x, y) } }

    public static func contains(_ c: Coord) -> Bool {
        c.x >= 0 && c.x < width && c.y >= 0 && c.y < height
    }

    private static func index(_ c: Coord) -> Int {
        precondition(contains(c), "coord outside the board")
        return c.y * width + c.x
    }

    /// The occupant of a cell, nil when empty. `c` must be on the board.
    public subscript(_ c: Coord) -> Occupant? {
        get { cells[Board.index(c)] }
        set { cells[Board.index(c)] = newValue }
    }

    public var emptyCount: Int {
        cells.reduce(0) { $0 + ($1 == nil ? 1 : 0) }
    }

    /// The empty cell closest to `origin` by king moves. Ties go to the smallest row, then the smallest column.
    /// Nil when the board is full.
    public func nearestEmpty(to origin: Coord) -> Coord? {
        var best: Coord?
        var bestDistance = Int.max
        for c in Board.allCoords where self[c] == nil {
            let d = c.chebyshevDistance(to: origin)
            if d < bestDistance {
                best = c
                bestDistance = d
            }
        }
        return best
    }
}

/// Two cells whose items merge with each other, for the idle nudge (phase 5 spec section 4.1).
public struct MergeablePair: Hashable, Sendable {
    /// The pair's cell that comes first in reading order.
    public let first: Coord
    /// The later cell, holding an item equal to the one in `first`.
    public let second: Coord

    public init(first: Coord, second: Coord) {
        self.first = first
        self.second = second
    }
}

extension Board {
    /// The first two cells, in reading order, whose items merge: the earliest cell holding an item below the top tier that
    /// has an equal item later on the board, paired with the first such later cell. Generators and bread baskets never
    /// merge, so they are skipped. Nil when no two items merge. Used by the idle nudge (phase 5 spec section 4.1).
    public func firstMergeablePair() -> MergeablePair? {
        let coords = Board.allCoords
        for (index, first) in coords.enumerated() {
            guard case .item(let item)? = self[first], !item.isTopTier else { continue }
            if let second = coords[(index + 1)...].first(where: { self[$0] == .item(item) }) {
                return MergeablePair(first: first, second: second)
            }
        }
        return nil
    }
}

extension Board {
    /// The first cell, in reading order, that holds `item`; nil when none does. An order takes the piece from here (phase 5
    /// spec section 5.1).
    public func firstCell(of item: Item) -> Coord? {
        Board.allCoords.first { self[$0] == .item(item) }
    }

    /// True when the generator of `chain` is on the board. One that still waits for a free cell does not count.
    public func hasGenerator(_ chain: ChainID) -> Bool {
        cells.contains(.generator(Generator(chain: chain)))
    }
}
