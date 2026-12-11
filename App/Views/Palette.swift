import MergevaleCore
import SwiftUI

/// Placeholder colors and symbols for the prototype. Real art and fonts come in a later phase.
/// White text on the chain colors is above 4.5 to 1 contrast.
enum Palette {
    static let paper = Color(red: 0.96, green: 0.94, blue: 0.89)
    static let emptyCell = Color.black.opacity(0.06)
    static let selection = Color(red: 0.90, green: 0.45, blue: 0.10)
    static let topTier = Color(red: 0.85, green: 0.65, blue: 0.10)
    /// Dark text on the gold notice (about 6.9 to 1).
    static let ink = Color(red: 0.20, green: 0.13, blue: 0.06)
    /// The notice for a problem, with white text (about 13 to 1).
    static let problem = Color(red: 0.22, green: 0.18, blue: 0.15)

    static func color(for chain: ChainID) -> Color {
        switch chain {
        case .lumber:
            return Color(red: 0.55, green: 0.36, blue: 0.20)
        case .stone:
            return Color(red: 0.36, green: 0.42, blue: 0.50)
        }
    }

    static func generatorColor(for chain: ChainID) -> Color {
        switch chain {
        case .lumber:
            return Color(red: 0.36, green: 0.22, blue: 0.11)
        case .stone:
            return Color(red: 0.20, green: 0.25, blue: 0.32)
        }
    }

    static func symbol(for chain: ChainID) -> String {
        switch chain {
        case .lumber:
            return "tree.fill"
        case .stone:
            return "mountain.2.fill"
        }
    }

    static func generatorSymbol(for chain: ChainID) -> String {
        switch chain {
        case .lumber:
            return "hammer.fill"
        case .stone:
            return "cart.fill"
        }
    }
}
