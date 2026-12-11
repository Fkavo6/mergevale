import Foundation

/// A short note above the board after something happened. It stays for `GameModel.noticeSeconds`, or until a newer one
/// replaces it, so the next tap does not wipe it.
struct Notice: Equatable, Identifiable {
    enum Kind: Equatable {
        /// A top tier piece was made.
        case readyForTown
        /// A piece was made for the first time.
        case newPiece
        /// A generator was tapped with no empty cell.
        case boardFull
        /// The game could not be written to disk.
        case saveFailed

        /// Good news gets the gold banner; a problem gets the dark one.
        var isGoodNews: Bool {
            switch self {
            case .readyForTown, .newPiece: return true
            case .boardFull, .saveFailed: return false
            }
        }
    }

    /// Counts up for each notice, so a timer started for an older notice never clears a newer one.
    let id: Int
    let kind: Kind
    let text: String
}
