import MergevaleCore
import SwiftUI

/// A place on a screen that something flies to or the tutorial's hand points at. The view that owns the place marks itself
/// with `spot(_:)`, and the screen reads where each one is (`SpotKey`), so no view passes its frame around by hand.
enum Spot: Hashable {
    /// The board's grid of cells.
    case board
    /// The row with the Goal card and the order cards.
    case orderRow
    /// The coin count.
    case coins
    /// The Send to town button on the Goal card.
    case sendToTown
    /// The Build button on the Town tab.
    case build
    /// A piece's slot in the town's storage.
    case storage(Item)
    /// The view the town grid is centered in.
    case townGrid
}

/// The marked places, as anchors the screen turns into frames in its own space.
struct SpotKey: PreferenceKey {
    static let defaultValue: [Spot: Anchor<CGRect>] = [:]

    static func reduce(value: inout [Spot: Anchor<CGRect>], nextValue: () -> [Spot: Anchor<CGRect>]) {
        value.merge(nextValue()) { _, new in new }
    }
}

extension View {
    /// Marks this view as `spot`. Places marked inside it keep their own marks.
    func spot(_ spot: Spot) -> some View {
        transformAnchorPreference(key: SpotKey.self, value: .bounds) { spots, anchor in
            spots[spot] = anchor
        }
    }
}
