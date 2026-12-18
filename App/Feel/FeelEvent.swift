import MergevaleCore

/// Why a generator or bread basket tap was refused. Each one shakes the piece that was tapped (phase 5 spec section 4.1).
enum RefusedTap: Equatable, Sendable {
    /// No empty cell to drop into.
    case boardFull
    /// A generator tap with no energy left (phase 4 spec section 4.1).
    case outOfEnergy
    /// The game clock holds after a restart, so the tap waits (phase 4 spec section 5.1). The spec lists only the first two;
    /// this is a refused tap all the same, so it shakes too.
    case clockHolds
}

/// Where collected coins came from, so they can fly from that spot to the coin count (phase 5 spec section 4.1).
enum CoinSource: Equatable, Sendable {
    /// A building's coin bubble.
    case building(id: Int)
    /// The Town Hall's daily gift. The id is the finished Town Hall's, nil when none is found.
    case gift(buildingID: Int?)
}

/// One moment the player should see, hear or feel (phase 5 spec section 4). The game model adds these to its feel log; the
/// board and town views animate the ones they own, and the root view plays the sounds and haptics. Each event carries the
/// cells and pieces it needs, because the board has already changed by the time a view reads it.
enum FeelEvent: Equatable, Sendable {
    /// A generator or bread basket at `from` dropped `item` into `to`. The last piece of a basket lands in the basket's own
    /// cell, so `from` and `to` are then the same.
    case spawned(from: Coord, to: Coord, item: Item)
    /// The generator or bread basket at `at` was tapped and refused.
    case refused(at: Coord, reason: RefusedTap)
    /// The piece from `from` merged into `into`, making `item`. `isNewDiscovery` is true the first time `item` was ever
    /// made. `byDrag` is true when a drag brought the piece over (it is already there, so only the pop plays) and false
    /// for a pick and a tap (both pieces pull together first).
    case merged(from: Coord, into: Coord, item: Item, isNewDiscovery: Bool, byDrag: Bool)
    /// The top tier `item` in `from` went into storage.
    case sentToTown(from: Coord, item: Item)
    /// A generator of `chain` landed in cell `at`: one that waited for a free cell, or a milestone's new generator (the
    /// Flour sack, the Flower basket) that found one at once.
    case generatorLanded(chain: ChainID, at: Coord)
    /// `amount` coins went into the total.
    case coinsCollected(amount: Int, source: CoinSource)
    /// The piece in `from` went to a villager for their order, which paid `coins` (phase 5 spec section 5.1). `slot` is the
    /// place the order's card had in the row, 0 or 1, because the card has already gone when a view reads this.
    case orderDelivered(from: Coord, item: Item, slot: Int, coins: Int)
    /// Building `id` finished.
    case buildingFinished(id: Int)
    /// Energy turned on with the first cottage (phase 4 spec section 4.1).
    case energyStarted
}

/// A feel event with its number in the game model's log. Numbers count up from 1 and are never reused, even after Start
/// over, so a reader keeps the last number it handled and acts only on newer ones.
struct Feel: Equatable, Identifiable, Sendable {
    let id: Int
    let event: FeelEvent
}
