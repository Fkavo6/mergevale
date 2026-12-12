import Foundation

/// What "Send to town" did (spec section 4.2).
public enum SendResult: Equatable, Sendable {
    /// The cell holds no top tier item. Nothing changed.
    case notTopTier
    /// Storage has no room. Nothing changed.
    case storageFull
    case sent(Item)
}

extension GameState {
    /// Moves the top tier item in `c` into storage and empties the cell.
    public mutating func sendToTown(from c: Coord) -> SendResult {
        guard Board.contains(c), case .item(let item)? = board[c], item.isTopTier else { return .notTopTier }
        guard storage.count < Economy.storageSize else { return .storageFull }
        board[c] = nil
        storage.append(item)
        return .sent(item)
    }
}
