import Foundation

/// The eight lines of Tansy's poster, in printed order (phase 5 spec section 5.3). Whether a line is true is worked out from
/// the town (`GameState.isTrue`), never saved. Finished buildings are never removed, so a true line stays true.
public enum PosterLine: Int, CaseIterable, Sendable {
    case bakersCottage = 1
    case shopCottage
    case bread
    case gardener
    case park
    case warehouse
    case townHall
    case bell

    /// The printed words.
    public var text: String {
        switch self {
        case .bakersCottage: return "A cottage for the baker"
        case .shopCottage: return "A roadside cottage for the shop"
        case .bread: return "The finest bread in three valleys"
        case .gardener: return "Room for a gardener"
        case .park: return "A park in flower"
        case .warehouse: return "A warehouse for town supplies"
        case .townHall: return "A town hall at the crossroads"
        case .bell: return "A bell you can hear from either road"
        }
    }
}

extension GameState {
    /// True when the town has a finished building of `kind`.
    public func hasFinished(_ kind: BuildingKind) -> Bool {
        town.buildings.contains { $0.kind == kind && $0.isFinished }
    }

    /// True when the town has kept the poster's `line` (phase 5 spec section 5.3).
    public func isTrue(_ line: PosterLine) -> Bool {
        switch line {
        case .bakersCottage: return finishedCottages >= 1
        case .shopCottage: return finishedCottages >= 2
        case .bread: return hasFinished(.oven)
        case .gardener: return townLevel.level >= 2
        case .park: return hasFinished(.parkbed)
        case .warehouse: return hasFinished(.warehouse)
        case .townHall, .bell: return hasFinished(.townhall)
        }
    }

    /// True when all eight lines are.
    public var posterIsTrue: Bool {
        PosterLine.allCases.allSatisfy(isTrue)
    }
}

/// What the Goal card asks for next (phase 5 spec sections 5.1 and 5.3). The app turns it into words.
public enum GoalStep: Equatable, Sendable {
    /// Make this town piece on the board.
    case make(Item)
    /// The piece is made and still on the board: send it to the town.
    case send(Item)
    /// The piece is in storage and the open blueprint of this kind takes it.
    case putIn(Item, BuildingKind)
    /// The Bakery oven or a Park bed is in storage: place it on the town.
    case place(Item)
    /// A blueprint the player has can go down. `cottage` is 1, 2 or 3 for the cottage that keeps a poster line, nil for any
    /// other blueprint.
    case putDown(BuildingKind, cottage: Int?)
    /// A blueprint that must be bought for `price` coins or waits for town level `freeAtLevel`.
    case getBlueprint(BuildingKind, price: Int, freeAtLevel: Int)
    /// Nothing can be worked on until this building is finished. `endsAt` is nil while it waits for a builder.
    case wait(BuildingKind, endsAt: Date?)
    /// Every line is true, and the town needs this many more points for the top level.
    case reachTopLevel(points: Int)
}

/// The Goal card: a line of the poster that is not true yet, and what makes it true next.
public struct Goal: Equatable, Sendable {
    /// Nil for a building that keeps no line (a fourth cottage), and once every line is true.
    public let line: PosterLine?
    public let step: GoalStep

    public init(line: PosterLine?, step: GoalStep) {
        self.line = line
        self.step = step
    }
}

extension GameState {
    /// What the Goal card shows now (phase 5 spec section 5.3): the open blueprint's own line and next part; otherwise the
    /// first line, in printed order, that can be worked on; otherwise the first line being built; and once every line is
    /// true, the points to the top level, then a plain cottage.
    public var goal: Goal {
        if let blueprint = town.blueprint {
            return Goal(line: line(keptBy: blueprint), step: nextPartStep(for: blueprint))
        }
        let open = PosterLine.allCases.filter { !isTrue($0) }
        for line in open {
            if let step = workableStep(for: line) { return Goal(line: line, step: step) }
        }
        for line in open {
            if let building = buildingUnderWay(for: line) {
                return Goal(line: line, step: .wait(building.kind, endsAt: building.buildEndsAt))
            }
        }
        // Only a line whose generator still waits for a free cell is left.
        if let line = open.first { return Goal(line: line, step: .make(GameState.piece(for: line))) }
        if let needed = townLevel.nextLevelPoints {
            return Goal(line: nil, step: .reachTopLevel(points: needed - townLevel.points))
        }
        return Goal(line: nil, step: .putDown(.cottage, cottage: nil))
    }

    /// Cottages whose parts are all in, finished or not. The next cottage is this many plus one.
    private var cottagesStarted: Int {
        town.buildings.filter { $0.kind == .cottage && ($0.isFinished || $0.hasAllParts) }.count
    }

    /// The line that cottage number `n` keeps: 1, 2 and 4 for the first three, none after that.
    private static func line(ofCottage n: Int) -> PosterLine? {
        switch n {
        case 1: return .bakersCottage
        case 2: return .shopCottage
        case 3: return .gardener
        default: return nil
        }
    }

    /// The line an open blueprint will make true, nil for a cottage past the third.
    private func line(keptBy blueprint: Building) -> PosterLine? {
        switch blueprint.kind {
        case .cottage: return GameState.line(ofCottage: cottagesStarted + 1).flatMap { isTrue($0) ? nil : $0 }
        case .warehouse: return .warehouse
        case .townhall: return .townHall
        case .oven, .parkbed: return nil
        }
    }

    /// The next part of an open blueprint: one already in storage first, then one waiting on the board, then the first
    /// missing one to make. Parts go in the blueprint's own order.
    private func nextPartStep(for blueprint: Building) -> GoalStep {
        let missing = blueprint.spec.parts.map(\.item).filter { blueprint.stillNeeds($0) > 0 }
        if let stored = missing.first(where: storage.contains) { return .putIn(stored, blueprint.kind) }
        if let made = missing.first(where: { board.firstCell(of: $0) != nil }) { return .send(made) }
        // A blueprint always misses a part; once it has them all it is not a blueprint any more.
        return .make(missing.first ?? blueprint.spec.parts[0].item)
    }

    /// The town piece that keeps line 3 or line 5; a Timber wall, the cottage's first part, for the others.
    private static func piece(for line: PosterLine) -> Item {
        switch line {
        case .bread: return Item(chain: .bakery, tier: 6)
        case .park: return Item(chain: .garden, tier: 6)
        default: return Item(chain: .lumber, tier: 6)
        }
    }

    /// What to do for `line` now, nil when it cannot be worked on: its building is already being built, its generator is
    /// not on the board, or the town's level is too low.
    private func workableStep(for line: PosterLine) -> GoalStep? {
        switch line {
        case .bakersCottage: return cottagesStarted < 1 ? .putDown(.cottage, cottage: 1) : nil
        case .shopCottage: return cottagesStarted < 2 ? .putDown(.cottage, cottage: 2) : nil
        case .gardener: return cottagesStarted < 3 ? .putDown(.cottage, cottage: 3) : nil
        case .bread, .park:
            let piece = GameState.piece(for: line)
            guard board.hasGenerator(piece.chain) else { return nil }
            if storage.contains(piece) { return .place(piece) }
            return board.firstCell(of: piece) == nil ? .make(piece) : .send(piece)
        case .warehouse: return blueprintStep(.warehouse)
        case .townHall, .bell:
            return townLevel.level >= Economy.townHallBuyableFromLevel ? blueprintStep(.townhall) : nil
        }
    }

    /// Put blueprint `kind` down, or how to get it first. Nil when the town already has it.
    private func blueprintStep(_ kind: BuildingKind) -> GoalStep? {
        switch blueprintStatus(kind) {
        case .ready: return .putDown(kind, cottage: nil)
        case .toGet(let price, let levelNeeded, _, _):
            return .getBlueprint(kind, price: price, freeAtLevel: levelNeeded)
        case .alreadyInTown, .notABlueprint: return nil
        }
    }

    /// The building that will make `line` true and has all its parts. For a cottage line it is the cottage with the lowest
    /// id that is not finished.
    private func buildingUnderWay(for line: PosterLine) -> Building? {
        let kind: BuildingKind
        switch line {
        case .bakersCottage, .shopCottage, .gardener: kind = .cottage
        case .warehouse: kind = .warehouse
        case .townHall, .bell: kind = .townhall
        case .bread, .park: return nil
        }
        return town.buildings
            .filter { $0.kind == kind && !$0.isFinished && $0.hasAllParts }
            .min { $0.id < $1.id }
    }
}
