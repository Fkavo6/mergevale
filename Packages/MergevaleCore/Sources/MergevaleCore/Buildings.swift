/// A building the town can hold. Phase 2A has one.
public enum BuildingKind: String, Codable, CaseIterable, Sendable {
    case cottage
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
                output: .coins(perHour: 10, cap: 30, starting: 20)
            )
        }
    }
}
