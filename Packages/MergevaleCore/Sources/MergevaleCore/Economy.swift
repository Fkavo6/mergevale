import Foundation

/// Town and shop numbers (spec section 3). Starting values to tune after testers play.
public enum Economy {
    /// Storage without a Warehouse. `GameState.storageCapacity` is the limit.
    public static let storageSize = 6
    /// Storage spaces a finished Warehouse adds.
    public static let warehouseStorage = 10
    /// The road a new town starts with: three tiles coming up from the bottom edge.
    public static let startingRoad: Set<Coord> = [Coord(3, 7), Coord(3, 8), Coord(3, 9)]
    /// Coins for one road tile.
    public static let roadPrice = 5
    /// Where shop pieces and bread baskets land: the empty cell nearest the middle of the board.
    public static let boardMiddle = Coord(3, 4)
    /// Pieces in a new bread basket.
    public static let basketPieces = 4
    /// What the shop asks for a tier 3 piece (Board stack, Brick, Tile stack) on the first buy of a day.
    public static let shopTier3StartPrice = 15
    /// What the shop asks for a tier 4 piece (Beam, Brick stack, Gutter) on the first buy of a day.
    public static let shopTier4StartPrice = 30
    /// Coins that buy the Warehouse blueprint before its level is reached.
    public static let warehouseBlueprintPrice = 120
    /// Builders a town has from the start (phase 3 spec section 3). A finished Town Hall adds `townHallBuilders`.
    public static let startingBuilders = 1
    /// Seconds a builder takes for a cottage. The town's first cottage takes none (phase 3 spec section 4.2).
    public static let cottageBuildSeconds: TimeInterval = 15 * 60
    /// Seconds a builder takes for the Warehouse.
    public static let warehouseBuildSeconds: TimeInterval = 60 * 60
    /// Seconds a builder takes for the Town Hall (phase 3 spec section 3).
    public static let townHallBuildSeconds: TimeInterval = 4 * 60 * 60
    /// Builders a finished Town Hall adds.
    public static let townHallBuilders = 1
    /// Residents each finished cottage brings (phase 3 spec section 5.3).
    public static let residentsPerCottage = 2
    /// Town Charm each Park bed placed as decor brings.
    public static let charmPerParkBed = 5
    /// Town points that reach level 2 and level 3. Level 1 needs none; level 3 is the top level in phase 3.
    public static let levelPoints = [6, 16]
    /// The town level at which the Flower basket arrives on the board.
    public static let flowerBasketLevel = 2
    /// The town level that makes the Warehouse blueprint free.
    public static let warehouseLevel = 2
    /// The town level that makes the Town Hall blueprint free.
    public static let townHallLevel = 3
    /// The town level from which the Town Hall blueprint can be bought. It needs a Park bed, which needs the Garden.
    public static let townHallBuyableFromLevel = 2
    /// Coins that buy the Town Hall blueprint before its level is reached.
    public static let townHallBlueprintPrice = 300
    /// Coins in the Town Hall's daily gift. The gift also drops one bread basket.
    public static let giftCoins = 25

    /// Coins for handing over a piece of `tier`: 1, 2, 4, 8 and 16 for tiers 1 to 5 (phase 5 spec section 3.1). Every order
    /// so pays about the same for each generator tap, and well under the Shop's price for the same piece.
    public static func orderReward(tier: Int) -> Int {
        1 << (tier - 1)
    }
}
