/// The town's residents, Charm, points and level (phase 3 spec section 5.3). Worked out from the town each time, never
/// saved: finished buildings and decor are never removed, so the points and the level never drop. Which level's news was
/// already given is saved apart, in `GameState.levelReached`.
public struct TownLevel: Equatable, Sendable {
    /// 2 for each finished cottage.
    public let residents: Int
    /// 5 for each Park bed placed as decor. A Park bed inside a Town Hall is a part, not Charm.
    public let charm: Int

    /// The top level in phase 3.
    public static let topLevel = Economy.levelPoints.count + 1

    public init(town: Town) {
        residents = town.buildings.filter { $0.kind == .cottage && $0.isFinished }.count * Economy.residentsPerCottage
        charm = town.buildings.filter { $0.kind == .parkbed && $0.isFinished }.count * Economy.charmPerParkBed
    }

    /// Residents plus Charm.
    public var points: Int { residents + charm }

    /// 1 at the start, 2 from 6 points, 3 from 16 points.
    public var level: Int {
        1 + Economy.levelPoints.filter { points >= $0 }.count
    }

    /// The points that reach the next level, nil at the top level.
    public var nextLevelPoints: Int? {
        Economy.levelPoints.first { points < $0 }
    }
}

extension GameState {
    /// The town's residents, Charm, points and level right now.
    public var townLevel: TownLevel { TownLevel(town: town) }
}
