import MergevaleCore

/// The picture behind both screens (spec 2B section 4.6): the quarry while the blueprint's next part is a Stone
/// foundation or a Roof, the lumberyard otherwise.
enum SceneKind: Equatable {
    case lumberyard
    case quarry

    init(nextPart: Item?) {
        switch nextPart?.chain {
        case .stone?, .roofing?: self = .quarry
        default: self = .lumberyard
        }
    }
}
