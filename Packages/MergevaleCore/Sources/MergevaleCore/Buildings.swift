import Foundation

/// A building the town can hold. Phase 2B adds the oven and the Warehouse; phase 3B the Park bed and the Town Hall.
public enum BuildingKind: String, Codable, CaseIterable, Sendable {
    case cottage
    case oven
    case warehouse
    /// A Park bed placed on the town as decor. It raises Town Charm (phase 3 spec section 5.1).
    case parkbed
    case townhall
}

/// How many of one town piece a blueprint needs.
public struct PartNeed: Hashable, Sendable {
    public let item: Item
    public let count: Int

    public init(item: Item, count: Int) {
        self.item = item
        self.count = count
    }
}

/// How a blueprint that is not there from the start is earned (phase 3 spec section 5.4): free once the town reaches
/// level `levelNeeded`, or bought sooner for `price` coins from level `buyableFromLevel`.
public struct BlueprintUnlock: Hashable, Sendable {
    public let levelNeeded: Int
    public let price: Int
    public let buyableFromLevel: Int

    public init(levelNeeded: Int, price: Int, buyableFromLevel: Int) {
        self.levelNeeded = levelNeeded
        self.price = price
        self.buyableFromLevel = buyableFromLevel
    }
}

/// What a finished building makes over time into its bubble (spec 2B section 7).
public enum BuildingOutput: Hashable, Sendable {
    /// Coins: `perHour` while it touches a road, up to `cap`, with `starting` in the bubble when it is finished.
    case coins(perHour: Int, cap: Int, starting: Int)
    /// Bread baskets: one every `secondsEach` while it touches a road, up to `cap`, with `starting` ready when placed.
    case breadBaskets(secondsEach: Double, cap: Int, starting: Int)
    /// Nothing over time (the Warehouse gives storage instead).
    case nothing
}

/// Fixed facts about a kind of building (spec 2A sections 3 and 4.5, 2B section 7). The numbers are starting values to
/// tune.
public struct BuildingSpec: Sendable {
    public let kind: BuildingKind
    public let name: String
    /// Footprint in town tiles.
    public let width: Int
    public let height: Int
    /// The parts the blueprint needs, in the order they are shown.
    public let parts: [PartNeed]
    public let output: BuildingOutput
    /// Seconds a builder takes once every part is in. 0 for the oven, which is finished the moment it is placed.
    public let buildSeconds: TimeInterval

    /// Every part the blueprint takes, counted.
    public var partCount: Int { parts.reduce(0) { $0 + $1.count } }

    /// How many of `item` the blueprint needs in all, 0 when it needs none.
    public func needed(_ item: Item) -> Int {
        parts.first { $0.item == item }?.count ?? 0
    }

    /// The most the bubble holds (coins or baskets), 0 for a building that makes nothing.
    public var bubbleCap: Int {
        switch output {
        case .coins(_, let cap, _), .breadBaskets(_, let cap, _): return cap
        case .nothing: return 0
        }
    }

    /// What is already in the bubble the moment the building is finished.
    public var startingAmount: Int {
        switch output {
        case .coins(_, _, let starting), .breadBaskets(_, _, let starting): return starting
        case .nothing: return 0
        }
    }

    /// Seconds of earning for one coin or one basket. Nil for a building that makes nothing.
    public var secondsPerUnit: Double? {
        switch output {
        case .coins(let perHour, _, _): return 3600 / Double(perHour)
        case .breadBaskets(let seconds, _, _): return seconds
        case .nothing: return nil
        }
    }

    /// True when the building makes coins or baskets, so it needs a road to work.
    public var makesSomething: Bool { output != .nothing }
}

extension Catalog {
    public static func building(_ kind: BuildingKind) -> BuildingSpec {
        switch kind {
        case .cottage:
            return BuildingSpec(
                kind: .cottage,
                name: "Cottage",
                width: 2,
                height: 2,
                parts: [
                    PartNeed(item: Item(chain: .lumber, tier: 6), count: 2),
                    PartNeed(item: Item(chain: .stone, tier: 6), count: 1),
                    PartNeed(item: Item(chain: .roofing, tier: 6), count: 1),
                ],
                output: .coins(perHour: 10, cap: 30, starting: 20),
                buildSeconds: Economy.cottageBuildSeconds
            )
        case .oven:
            return BuildingSpec(
                kind: .oven,
                name: "Bakery oven",
                width: 1,
                height: 1,
                parts: [PartNeed(item: Item(chain: .bakery, tier: 6), count: 1)],
                output: .breadBaskets(secondsEach: 4 * 3600, cap: 2, starting: 1),
                buildSeconds: 0
            )
        case .warehouse:
            return BuildingSpec(
                kind: .warehouse,
                name: "Warehouse",
                width: 3,
                height: 2,
                parts: [
                    PartNeed(item: Item(chain: .lumber, tier: 6), count: 4),
                    PartNeed(item: Item(chain: .stone, tier: 6), count: 2),
                    PartNeed(item: Item(chain: .roofing, tier: 6), count: 1),
                ],
                output: .nothing,
                buildSeconds: Economy.warehouseBuildSeconds
            )
        case .parkbed:
            return BuildingSpec(
                kind: .parkbed,
                name: "Park bed",
                width: 1,
                height: 1,
                parts: [PartNeed(item: Item(chain: .garden, tier: 6), count: 1)],
                output: .nothing,
                buildSeconds: 0
            )
        case .townhall:
            return BuildingSpec(
                kind: .townhall,
                name: "Town Hall",
                width: 3,
                height: 3,
                parts: [
                    PartNeed(item: Item(chain: .lumber, tier: 6), count: 4),
                    PartNeed(item: Item(chain: .stone, tier: 6), count: 3),
                    PartNeed(item: Item(chain: .roofing, tier: 6), count: 2),
                    PartNeed(item: Item(chain: .garden, tier: 6), count: 1),
                ],
                output: .nothing,
                buildSeconds: Economy.townHallBuildSeconds
            )
        }
    }

    /// The blueprints the Build menu can offer, in menu order. The oven and the Park bed are never blueprints: their
    /// pieces go straight onto the town.
    public static let blueprintKinds: [BuildingKind] = [.cottage, .warehouse, .townhall]

    /// The level and price of a blueprint that must be earned, nil for one there from the start (the cottage) and for a
    /// kind that is not a blueprint.
    public static func unlock(_ kind: BuildingKind) -> BlueprintUnlock? {
        switch kind {
        case .warehouse:
            return BlueprintUnlock(levelNeeded: Economy.warehouseLevel, price: Economy.warehouseBlueprintPrice, buyableFromLevel: 1)
        case .townhall:
            return BlueprintUnlock(
                levelNeeded: Economy.townHallLevel,
                price: Economy.townHallBlueprintPrice,
                buyableFromLevel: Economy.townHallBuyableFromLevel
            )
        case .cottage, .oven, .parkbed:
            return nil
        }
    }

    /// True for a building the town may have only one of, blueprint or finished.
    public static func isOnePerTown(_ kind: BuildingKind) -> Bool {
        kind == .warehouse || kind == .townhall
    }

    /// The building a top tier piece becomes when it is put straight onto the town: the Bakery oven becomes the oven, a
    /// Park bed becomes a Park bed (decor). Nil for a building part or a piece below the top tier.
    public static func producerBuilding(for item: Item) -> BuildingKind? {
        guard item.isTopTier, chain(item.chain).townPieceKind != .buildingPart else { return nil }
        switch item.chain {
        case .bakery: return .oven
        case .garden: return .parkbed
        case .lumber, .stone, .roofing: return nil
        }
    }
}
