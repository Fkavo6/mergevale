import Foundation

/// A building or blueprint standing in the town. `origin` is its top left tile.
public struct Building: Hashable, Codable, Sendable, Identifiable {
    public let id: Int
    public let kind: BuildingKind
    public var origin: Coord
    /// The parts put in so far. It stays a blueprint until every part is in.
    public var parts: [Item]
    public var isFinished: Bool
    /// Coins or baskets waiting to be collected.
    public var bubble: Int
    /// The moment earning counts from. Nil while it is a blueprint.
    public var earningSince: Date?
    /// The moment a builder finishes it. Nil until a builder starts (phase 3 spec section 4.1), and nil again once it is
    /// finished.
    public var buildEndsAt: Date?

    private enum CodingKeys: String, CodingKey {
        case id, kind, origin, parts, isFinished, bubble, earningSince, buildEndsAt
    }

    /// Reads a building and checks it (phase 3 spec section 6). Some rules make the save unreadable and some clamp,
    /// because amounts and part lists are starting values to tune, while a shape that cannot exist means the file is
    /// broken:
    /// - Unreadable (the save goes to `.corrupt` and a new game starts): an origin or tile off the grid, and, for a
    ///   building that is not finished yet, a part its blueprint does not take, more of a part than it needs, or an end
    ///   moment with parts missing.
    /// - Clamped, so the save still reads: the bubble is held between 0 and the kind's cap, because a later change to a
    ///   cap must not send a real save away.
    /// - Not checked: the parts of a finished building. It is built; a later change to a part list must not undo it.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(Int.self, forKey: .id)
        kind = try c.decode(BuildingKind.self, forKey: .kind)
        origin = try c.decode(Coord.self, forKey: .origin)
        parts = try c.decode([Item].self, forKey: .parts)
        isFinished = try c.decode(Bool.self, forKey: .isFinished)
        // Read as saved first: the kind's cap is only known once every property is set.
        bubble = try c.decode(Int.self, forKey: .bubble)
        earningSince = try c.decodeIfPresent(Date.self, forKey: .earningSince)
        buildEndsAt = try c.decodeIfPresent(Date.self, forKey: .buildEndsAt)
        if let problem {
            throw DecodingError.dataCorruptedError(forKey: .id, in: c, debugDescription: "Building \(id): \(problem)")
        }
        bubble = min(max(bubble, 0), spec.bubbleCap)
    }

    /// Why this building cannot exist, nil when it can. Amounts are not here: they are clamped.
    private var problem: String? {
        // The origin first, so working out the other tiles cannot overflow.
        guard Town.contains(origin), tiles.allSatisfy(Town.contains) else { return "not on the grid" }
        // A finished building's parts are not looked at.
        guard !isFinished else { return nil }
        // The oven and the Park bed go on the town finished; they are never blueprints.
        guard Catalog.blueprintKinds.contains(kind) else { return "unfinished, but never a blueprint" }
        guard parts.allSatisfy({ spec.needed($0) > 0 }) else { return "a part its blueprint does not take" }
        guard spec.parts.allSatisfy({ stillNeeds($0.item) >= 0 }) else { return "more of a part than it needs" }
        if buildEndsAt != nil && !hasAllParts { return "being built without all its parts" }
        return nil
    }

    /// A new, empty blueprint.
    public init(id: Int, kind: BuildingKind, origin: Coord) {
        self.id = id
        self.kind = kind
        self.origin = origin
        parts = []
        isFinished = false
        bubble = 0
        earningSince = nil
        buildEndsAt = nil
    }

    public var spec: BuildingSpec { Catalog.building(kind) }

    /// Every tile it covers, row by row.
    public var tiles: [Coord] { Building.tiles(of: kind, at: origin) }

    /// The tiles a building of `kind` would cover with its top left corner on `origin`.
    public static func tiles(of kind: BuildingKind, at origin: Coord) -> [Coord] {
        let spec = Catalog.building(kind)
        return (0..<spec.height).flatMap { dy in
            (0..<spec.width).map { dx in Coord(origin.x + dx, origin.y + dy) }
        }
    }

    public func covers(_ c: Coord) -> Bool {
        tiles.contains(c)
    }

    /// How many more of `item` the blueprint takes.
    public func stillNeeds(_ item: Item) -> Int {
        spec.needed(item) - parts.filter { $0 == item }.count
    }

    /// The first part, in the blueprint's own order (walls, foundation, roof), that it is still missing. Nil once it
    /// is finished.
    public var nextMissingPart: Item? {
        guard !isFinished else { return nil }
        return spec.parts.first { stillNeeds($0.item) > 0 }?.item
    }
}

/// The town grid (spec section 4.4): 8 by 10 tiles, each empty, a road, or under a building.
public struct Town: Hashable, Codable, Sendable {
    public static let width = 8
    public static let height = 10

    public var roads: Set<Coord>
    /// Road tiles owned but not laid.
    public var roadStock: Int
    public var buildings: [Building]
    /// The id the next building gets. Ids are never reused.
    public var nextBuildingID: Int

    private enum CodingKeys: String, CodingKey {
        case roads, roadStock, buildings, nextBuildingID
    }

    /// The most road tiles a save may hold in stock. More reads as this many.
    static let maxRoadStock = 1_000_000
    /// The highest `nextBuildingID` a save may hold.
    static let maxBuildingID = 1_000_000_000

    /// Reads a town and checks it (phase 3 spec section 6), by the same two kinds of rule as `Building`:
    /// - Unreadable: a road tile off the grid, a `nextBuildingID` that is not above every building's id (the next building
    ///   would get an id already in use), or a `nextBuildingID` above `maxBuildingID`.
    /// - Clamped, so the save still reads: `roadStock` is held between 0 and `maxRoadStock`.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        roads = try c.decode(Set<Coord>.self, forKey: .roads)
        let savedStock = try c.decode(Int.self, forKey: .roadStock)
        buildings = try c.decode([Building].self, forKey: .buildings)
        nextBuildingID = try c.decode(Int.self, forKey: .nextBuildingID)
        guard roads.allSatisfy(Town.contains) else {
            throw DecodingError.dataCorruptedError(forKey: .roads, in: c, debugDescription: "a road is not on the grid")
        }
        guard nextBuildingID > (buildings.map(\.id).max() ?? Int.min), nextBuildingID <= Town.maxBuildingID else {
            throw DecodingError.dataCorruptedError(
                forKey: .nextBuildingID, in: c, debugDescription: "nextBuildingID is not above every building id, or is too large"
            )
        }
        roadStock = min(max(savedStock, 0), Town.maxRoadStock)
    }

    /// A new town: the starting road and nothing else.
    public init(
        roads: Set<Coord> = Economy.startingRoad,
        roadStock: Int = 0,
        buildings: [Building] = [],
        nextBuildingID: Int = 1
    ) {
        self.roads = roads
        self.roadStock = roadStock
        self.buildings = buildings
        self.nextBuildingID = nextBuildingID
    }

    public static func contains(_ c: Coord) -> Bool {
        c.x >= 0 && c.x < width && c.y >= 0 && c.y < height
    }

    /// Every tile, row by row from the top left.
    public static let allCoords: [Coord] = (0..<height).flatMap { y in (0..<width).map { x in Coord(x, y) } }

    public func building(at c: Coord) -> Building? {
        buildings.first { $0.covers(c) }
    }

    public func building(id: Int) -> Building? {
        buildings.first { $0.id == id }
    }

    public func index(of id: Int) -> Int? {
        buildings.firstIndex { $0.id == id }
    }

    /// The one blueprint still missing parts, if any. A building with every part in (waiting for a builder or being
    /// built) is not a blueprint any more (phase 3 spec section 4.1).
    public var blueprint: Building? {
        buildings.first { $0.buildState == .blueprint }
    }

    /// True when a building of `kind` with its top left corner on `origin` lies inside the grid, on tiles that are not
    /// road and not under another building. The building `ignoring` names may overlap its own tiles while it moves.
    public func fits(_ kind: BuildingKind, at origin: Coord, ignoring id: Int? = nil) -> Bool {
        Building.tiles(of: kind, at: origin).allSatisfy { c in
            guard Town.contains(c), !roads.contains(c) else { return false }
            guard let there = building(at: c) else { return true }
            return there.id == id
        }
    }

    /// True when a road tile shares a side with one of the building's tiles. Touching only at a corner does not count.
    public func touchesRoad(_ b: Building) -> Bool {
        b.tiles.contains { c in
            [Coord(c.x - 1, c.y), Coord(c.x + 1, c.y), Coord(c.x, c.y - 1), Coord(c.x, c.y + 1)]
                .contains { roads.contains($0) }
        }
    }
}
