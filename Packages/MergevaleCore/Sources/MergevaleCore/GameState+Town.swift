import Foundation

/// What "Send to town" did (spec section 4.2).
public enum SendResult: Equatable, Sendable {
    /// The cell holds no top tier item. Nothing changed.
    case notTopTier
    /// Storage has no room. Nothing changed.
    case storageFull
    case sent(Item)
}

/// What placing a blueprint did (spec section 4.5).
public enum PlaceResult: Equatable, Sendable {
    case placed(id: Int)
    /// Another blueprint is still waiting for parts. Nothing changed.
    case blueprintExists
    /// Off the grid, on a road or over a building. Nothing changed.
    case doesNotFit
    /// The blueprint is not owned yet, or the kind is not a blueprint at all (the oven). Nothing changed.
    case notOwned
    /// The town already has its one building of this kind, as a blueprint or finished. Nothing changed.
    case alreadyInTown
}

/// What putting a piece straight onto the town did: the Bakery oven (spec 2B section 4.2) or a Park bed as decor (phase 3
/// spec section 5.2).
public enum PlaceProducerResult: Equatable, Sendable {
    /// The oven is on the town.
    case placed(id: Int)
    /// A Park bed is on the town as decor. Its Charm can reach a town level: `news` is what that handed out (empty when
    /// it reached none).
    case decorPlaced(id: Int, news: MilestoneNews)
    case noSuchPiece
    /// The stored piece is a building part, which goes into a blueprint instead. Nothing changed.
    case notAProducer
    /// Off the grid, on a road or over a building. Nothing changed.
    case doesNotFit
}

/// What putting a stored part into the blueprint did.
public enum AddPartResult: Equatable, Sendable {
    case noSuchPart
    case noBlueprint
    /// The blueprint already has all of these. The part stays in storage.
    case notNeeded(Item)
    case added(Item)
    /// That part was the last one. `news` is what the catch-up after it found: the town's first cottage finishes at once
    /// (its id is in `news.finished`); any other building is now being built, or waits for a builder.
    case allPartsIn(id: Int, news: TownNews)
}

/// What moving a town building did (spec section 4.8).
public enum TownMoveResult: Equatable, Sendable {
    case noSuchBuilding
    case doesNotFit
    case moved
}

/// What removing a blueprint did.
public enum RemoveResult: Equatable, Sendable {
    case noSuchBlueprint
    /// Parts are in it. In 2A a blueprint with parts can move but not go away.
    case hasParts
    case removed
}

/// What laying or lifting road did (spec section 4.6).
public enum RoadResult: Equatable, Sendable {
    case laid
    case lifted
    case offGrid
    /// A road or a building is already on that tile.
    case occupied
    /// No road on that tile to lift.
    case notARoad
    /// No road tiles left to lay.
    case noStock
}

public enum BuyResult: Equatable, Sendable {
    case bought
    case notEnoughCoins
}

public enum CollectResult: Equatable, Sendable {
    case noSuchBuilding
    case nothingToCollect
    case collected(Int)
    /// Bread baskets went to the board, into `placed`; `left` stayed in the oven because the board filled up.
    case baskets(placed: [Coord], left: Int)
    /// Baskets are waiting but the board has no empty cell. Nothing moved.
    case boardFull
}

extension GameState {
    /// How many town pieces storage holds: 6, plus 10 once a Warehouse is finished (spec 2B section 4.5).
    public var storageCapacity: Int {
        let hasWarehouse = town.buildings.contains { $0.kind == .warehouse && $0.isFinished }
        return Economy.storageSize + (hasWarehouse ? Economy.warehouseStorage : 0)
    }

    /// Moves the top tier item in `c` into storage and empties the cell. A storage that is exactly full still takes one
    /// piece the open blueprint needs more of than storage holds, so storage full of other parts can never strand a
    /// blueprint that has parts in it (and so cannot be removed). Storage then holds one over its size, and takes nothing
    /// more until a piece leaves it.
    public mutating func sendToTown(from c: Coord) -> SendResult {
        guard Board.contains(c), case .item(let item)? = board[c], item.isTopTier else { return .notTopTier }
        let stillWanted = (town.blueprint?.stillNeeds(item) ?? 0) > storage.filter { $0 == item }.count
        guard storage.count < storageCapacity || (storage.count == storageCapacity && stillWanted) else {
            return .storageFull
        }
        board[c] = nil
        storage.append(item)
        return .sent(item)
    }

    /// Puts a new blueprint with its top left corner on `origin`.
    public mutating func placeBlueprint(_ kind: BuildingKind, at origin: Coord) -> PlaceResult {
        guard Catalog.blueprintKinds.contains(kind), owns(kind) else { return .notOwned }
        guard !Catalog.isOnePerTown(kind) || !town.buildings.contains(where: { $0.kind == kind }) else {
            return .alreadyInTown
        }
        guard town.blueprint == nil else { return .blueprintExists }
        guard town.fits(kind, at: origin) else { return .doesNotFit }
        let id = town.nextBuildingID
        town.nextBuildingID += 1
        town.buildings.append(Building(id: id, kind: kind, origin: origin))
        return .placed(id: id)
    }

    /// Puts the oven or Park bed piece at storage `index` on the town with its top left corner on `origin`. It is finished
    /// at once; the oven starts making at `now`, with its starting amount already waiting. A Park bed raises the town's
    /// Charm, so the milestones are handed out again and come back in `.decorPlaced`.
    public mutating func placeProducer(fromStorage index: Int, at origin: Coord, now: Date) -> PlaceProducerResult {
        catchUp(now: now)
        guard storage.indices.contains(index) else { return .noSuchPiece }
        guard let kind = Catalog.producerBuilding(for: storage[index]) else { return .notAProducer }
        guard town.fits(kind, at: origin) else { return .doesNotFit }
        let piece = storage.remove(at: index)
        let id = town.nextBuildingID
        town.nextBuildingID += 1
        var building = Building(id: id, kind: kind, origin: origin)
        building.parts = [piece]
        building.isFinished = true
        building.bubble = building.spec.startingAmount
        building.earningSince = now
        town.buildings.append(building)
        guard kind == .parkbed else { return .placed(id: id) }
        return .decorPlaced(id: id, news: reachMilestones(now: now))
    }

    /// Moves the stored part at `index` into the blueprint. With the last part in, a free builder starts at `now` (phase 3
    /// spec section 4.2).
    public mutating func addPart(fromStorage index: Int, now: Date) -> AddPartResult {
        catchUp(now: now)
        guard storage.indices.contains(index) else { return .noSuchPart }
        guard let blueprint = town.blueprint, let i = town.index(of: blueprint.id) else { return .noBlueprint }
        let item = storage[index]
        guard blueprint.stillNeeds(item) > 0 else { return .notNeeded(item) }
        storage.remove(at: index)
        town.buildings[i].parts.append(item)
        guard town.buildings[i].hasAllParts else { return .added(item) }
        return .allPartsIn(id: blueprint.id, news: catchUp(now: now))
    }

    /// The part the open blueprint needs next (spec 2B section 4.6). Nil with no blueprint. Storage is not counted.
    public var nextNeededPart: Item? {
        town.blueprint?.nextMissingPart
    }

    /// Adds what every finished building earned up to `now`, under the roads it had until now. Every action that
    /// changes roads or buildings calls this first, so a change never pays for the time before it. Actions call
    /// `catchUp(now:)` before this, so a build that ended is finished and earning first.
    public mutating func settleTown(now: Date) {
        for i in town.buildings.indices {
            let onRoad = town.touchesRoad(town.buildings[i])
            town.buildings[i].settle(now: now, onRoad: onRoad)
        }
    }

    /// The coins or baskets building `id` would hand over at `now`, 0 for a blueprint or an unknown id.
    public func amountWaiting(in id: Int, now: Date) -> Int {
        guard let b = town.building(id: id) else { return 0 }
        return b.amountWaiting(at: now, onRoad: town.touchesRoad(b))
    }

    /// Moves building `id` so its top left corner sits on `origin`. It keeps its bubble.
    public mutating func moveBuilding(_ id: Int, to origin: Coord, now: Date) -> TownMoveResult {
        catchUp(now: now)
        guard let i = town.index(of: id) else { return .noSuchBuilding }
        guard town.fits(town.buildings[i].kind, at: origin, ignoring: id) else { return .doesNotFit }
        settleTown(now: now)
        town.buildings[i].origin = origin
        return .moved
    }

    /// Removes blueprint `id` while it holds no parts. A building with every part in cannot be removed.
    public mutating func removeBlueprint(_ id: Int) -> RemoveResult {
        guard let i = town.index(of: id), town.buildings[i].buildState == .blueprint else { return .noSuchBlueprint }
        guard town.buildings[i].parts.isEmpty else { return .hasParts }
        town.buildings.remove(at: i)
        return .removed
    }

    /// Lays one road tile from the stock on the empty tile `c`.
    public mutating func layRoad(at c: Coord, now: Date) -> RoadResult {
        catchUp(now: now)
        guard Town.contains(c) else { return .offGrid }
        guard !town.roads.contains(c), town.building(at: c) == nil else { return .occupied }
        guard town.roadStock > 0 else { return .noStock }
        settleTown(now: now)
        town.roads.insert(c)
        town.roadStock -= 1
        return .laid
    }

    /// Lifts the road on `c` back into the stock.
    public mutating func liftRoad(at c: Coord, now: Date) -> RoadResult {
        catchUp(now: now)
        guard town.roads.contains(c) else { return .notARoad }
        settleTown(now: now)
        town.roads.remove(c)
        town.roadStock += 1
        return .lifted
    }

    /// Buys one road tile for `Economy.roadPrice` coins.
    public mutating func buyRoad() -> BuyResult {
        guard coins >= Economy.roadPrice else { return .notEnoughCoins }
        coins -= Economy.roadPrice
        town.roadStock += 1
        return .bought
    }

    /// Hands over what finished building `id` holds: coins go to the total; bread baskets go to the board, one per
    /// empty cell nearest the middle, and any that find no cell stay in the oven.
    public mutating func collect(from id: Int, now: Date) -> CollectResult {
        catchUp(now: now)
        guard let i = town.index(of: id), town.buildings[i].isFinished else { return .noSuchBuilding }
        settleTown(now: now)
        let amount = town.buildings[i].bubble
        guard amount > 0 else { return .nothingToCollect }
        switch town.buildings[i].spec.output {
        case .coins:
            coins += amount
            town.buildings[i].bubble = 0
            return .collected(amount)
        case .breadBaskets:
            var placed: [Coord] = []
            while placed.count < amount, let spot = board.nearestEmpty(to: Economy.boardMiddle) {
                board[spot] = .basket(Basket())
                placed.append(spot)
            }
            guard !placed.isEmpty else { return .boardFull }
            town.buildings[i].bubble = amount - placed.count
            return .baskets(placed: placed, left: amount - placed.count)
        case .nothing:
            return .nothingToCollect
        }
    }
}
