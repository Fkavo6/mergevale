import MergevaleCore

/// What the next tap on the town grid does.
enum TownMode: Equatable {
    case idle
    /// Choosing where a new blueprint goes.
    case placing(BuildingKind)
    /// A stored part is picked; tapping the blueprint puts it in.
    case part(index: Int)
    /// A stored producer piece (the Bakery oven) is picked; tapping a tile puts it there.
    case producer(index: Int)
    /// A building or blueprint is picked; tapping a tile moves it there.
    case building(id: Int)
    /// Laying and lifting road.
    case road
}

/// The coins just collected, for the number that rises from the bubble. `id` counts up so the same amount twice still
/// shows twice.
struct CollectFlash: Equatable {
    let id: Int
    let buildingID: Int
    let amount: Int
}
