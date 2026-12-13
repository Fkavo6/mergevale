import MergevaleCore

/// The picture behind both screens (spec 2B section 4.6, phase 3 spec section 5.6): the quarry while the blueprint's next
/// part is a Stone foundation or a Roof, the meadow while it is a Park bed, the lumberyard otherwise.
enum SceneKind: Equatable, CaseIterable {
    case lumberyard
    case quarry
    case meadow

    init(nextPart: Item?) {
        switch nextPart?.chain {
        case .stone?, .roofing?: self = .quarry
        case .garden?: self = .meadow
        case .lumber?, .bakery?, nil: self = .lumberyard
        }
    }
}
