import Foundation
import MergevaleCore

/// A short note above the board after something happened. It stays for `GameModel.noticeSeconds(for:)`, or until a newer
/// one replaces it, so the next tap does not wipe it.
struct Notice: Equatable, Identifiable {
    enum Kind: Equatable {
        /// A top tier piece was made.
        case readyForTown
        /// A piece was made for the first time.
        case newPiece
        /// A generator or bread basket was tapped, or an oven collected, with no empty cell.
        case boardFull
        /// The game could not be written to disk.
        case saveFailed
        /// Something happened in the town or between board and town (a piece sent, a cottage finished, a generator arrived).
        case townNews
        /// An action was refused, with the reason: a town or send action, or a generator tap with no energy.
        case notAllowed
        /// What the energy count says when tapped (phase 4 spec section 4.2).
        case energy
        /// What a villager says with their order, beside their portrait (phase 5 spec section 5.1).
        case villager(Villager)

        /// Good news gets the gold banner; a problem gets the dark one.
        var isGoodNews: Bool {
            switch self {
            case .readyForTown, .newPiece, .townNews, .energy, .villager: return true
            case .boardFull, .saveFailed, .notAllowed: return false
            }
        }
    }

    /// Counts up for each notice, so a timer started for an older notice never clears a newer one.
    let id: Int
    let kind: Kind
    let text: String

    /// What VoiceOver reads: the text, after the speaker's name when a villager says it.
    var spokenText: String {
        if case .villager(let villager) = kind {
            return "\(villager.firstName) says: \(text)"
        }
        return text
    }
}
