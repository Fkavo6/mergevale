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
    /// Coins that buy the Warehouse blueprint before its goal is reached.
    public static let warehouseBlueprintPrice = 120
    /// Finished cottages that make the Warehouse blueprint free.
    public static let warehouseCottageGoal = 3
    /// Builders a town has from the start (phase 3 spec section 3). The Town Hall adds one in 3B.
    public static let startingBuilders = 1
    /// Seconds a builder takes for a cottage. The town's first cottage takes none (phase 3 spec section 4.2).
    public static let cottageBuildSeconds: TimeInterval = 15 * 60
    /// Seconds a builder takes for the Warehouse.
    public static let warehouseBuildSeconds: TimeInterval = 60 * 60
}
