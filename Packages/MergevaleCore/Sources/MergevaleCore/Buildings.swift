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

/// Fixed facts about a kind of building (spec sections 3 and 4.5). The numbers are starting values to tune.
public struct BuildingSpec: Sendable {
    public let kind: BuildingKind
    public let name: String
    /// Footprint in town tiles.
    public let width: Int
    public let height: Int
    /// The parts the blueprint needs, in the order they are shown.
    public let parts: [PartNeed]
    public let coinsPerHour: Int
    /// The most coins the bubble holds.
    public let bubbleCap: Int
    /// Coins already in the bubble the moment the building is finished.
    public let startingCoins: Int

    /// Every part the blueprint takes, counted.
    public var partCount: Int { parts.reduce(0) { $0 + $1.count } }

    /// How many of `item` the blueprint needs in all, 0 when it needs none.
    public func needed(_ item: Item) -> Int {
        parts.first { $0.item == item }?.count ?? 0
    }

    /// Seconds of earning for one coin.
    public var secondsPerCoin: Double { 3600 / Double(coinsPerHour) }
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
                coinsPerHour: 10,
                bubbleCap: 30,
                startingCoins: 20
            )
        }
    }
}
