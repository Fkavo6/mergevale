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
    /// The generator had no empty cell to drop into. Nothing changed.
    case boardFull
    case spawned(at: Coord, item: Item)
}

/// Everything the game saves. Phase 1: the board and the items ever made.
public struct GameState: Hashable, Codable, Sendable {
    public var board: Board
    /// Every item that has ever been on this board, for "new piece" moments.
    public var discovered: Set<Item>

    public init(board: Board = Board(), discovered: Set<Item> = []) {
        self.board = board
        self.discovered = discovered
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
            let isNew = discovered.insert(up).inserted
            return .merged(into: b, item: up, isNewDiscovery: isNew)
        }
        board[a] = target
        board[b] = moving
        return .swapped(a, b)
    }

    /// Taps the cell `c`. A generator drops one item into the nearest empty cell.
    @discardableResult
    public mutating func tap(_ c: Coord, rng: inout SeededRNG) -> TapResult {
        guard Board.contains(c), case .generator(let generator)? = board[c] else {
            return .notAGenerator
        }
        guard let spot = board.nearestEmpty(to: c) else {
            return .boardFull
        }
        let weights = Catalog.generator(generator.chain).dropWeights
        let item = Item(chain: generator.chain, tier: rng.pickWeighted(weights) + 1)
        board[spot] = .item(item)
        discovered.insert(item)
        return .spawned(at: spot, item: item)
    }
}
