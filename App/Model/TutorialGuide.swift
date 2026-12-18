import MergevaleCore

/// What Tansy's tutorial shows (phase 5 spec section 5.4): her line on each tab, and the place her hand points at. Pure, read
/// from the game each time, so a step ends the moment the player does the thing and one already done is passed over. It never
/// locks anything.
enum TutorialGuide {
    /// A place the hand points at.
    enum Target: Hashable {
        /// A cell of the board.
        case cell(Coord)
        /// Two pieces to drag together: the hand moves from the first to the second.
        case pair(Coord, Coord)
        /// The card in this place, counted from the left, with its Hand over button.
        case order(slot: Int)
        /// The Send to town button on the Goal card.
        case sendToTown
        /// The Build button on the Town tab.
        case build
        /// This piece's slot in the town's storage.
        case storage(Item)
        /// The building with this id on the town grid.
        case building(Int)
    }

    private static let plank = Item(chain: .lumber, tier: 2)

    /// The step Tansy talks about now, nil once the tutorial is over. It is the game's own step, except that a piece the
    /// cottage needs and that still sits on the board has to be sent to the town first.
    static func step(in state: GameState) -> TutorialStep? {
        guard let step = state.tutorialStep else { return nil }
        if step == .fillBlueprint, storedPart(in: state) == nil, partOnBoard(in: state) != nil { return .sendToTown }
        return step
    }

    /// Tansy's line on the board screen or the Town tab. Nil when the tutorial is over, and on the Town tab also while the
    /// step is done on the board.
    static func line(in state: GameState, onTownTab: Bool) -> String? {
        guard let step = step(in: state) else { return nil }
        let missing = pieceIsMissing(for: step, in: state)
        let text = StoryText.chapter1
        return onTownTab ? text.lineInTown(for: step, pieceMissing: missing) : text.line(for: step, pieceMissing: missing)
    }

    /// Where the hand points on the board screen. `picked` is the cell the player has picked. Nil where there is nothing to
    /// point at: any way of making a town piece is right, and the tab bar has no place to measure.
    static func boardTarget(in state: GameState, picked: Coord?) -> Target? {
        switch step(in: state) {
        case .tapToolShed:
            return toolShed(in: state)
        case .mergeTwigs:
            guard let pair = state.board.firstMergeablePair() else { return toolShed(in: state) }
            return .pair(pair.first, pair.second)
        case .handOverPlank:
            guard state.board.firstCell(of: plank) != nil else { return toolShed(in: state) }
            return state.orders.open.firstIndex { $0.villager == .mavis }.map { .order(slot: $0) }
        case .sendToTown:
            if let picked, case .item(let item)? = state.board[picked], item.isTopTier { return .sendToTown }
            return (partOnBoard(in: state) ?? anyTopPiece(in: state)).map { .cell($0) }
        case .makeTownPiece, .placeBlueprint, .fillBlueprint, nil:
            return nil
        }
    }

    /// Where the hand points on the Town tab.
    static func townTarget(in state: GameState, mode: TownMode) -> Target? {
        switch (step(in: state), mode) {
        case (.placeBlueprint, .idle):
            return .build
        case (.fillBlueprint, .idle):
            return storedPart(in: state).map { .storage($0) }
        case (.fillBlueprint, .part(let index)):
            guard let cottage = state.town.blueprint, state.storage.indices.contains(index),
                  cottage.stillNeeds(state.storage[index]) > 0 else { return nil }
            return .building(cottage.id)
        default:
            return nil
        }
    }

    /// True while the piece the step needs is not there yet.
    private static func pieceIsMissing(for step: TutorialStep, in state: GameState) -> Bool {
        switch step {
        case .handOverPlank: return state.board.firstCell(of: plank) == nil
        case .fillBlueprint: return storedPart(in: state) == nil
        default: return false
        }
    }

    private static func toolShed(in state: GameState) -> Target? {
        Board.allCoords.first {
            guard case .generator(let generator)? = state.board[$0] else { return false }
            return generator.chain == .lumber
        }.map { .cell($0) }
    }

    /// The first stored piece the open blueprint still needs.
    private static func storedPart(in state: GameState) -> Item? {
        guard let blueprint = state.town.blueprint else { return nil }
        return state.storage.first { blueprint.stillNeeds($0) > 0 }
    }

    /// The cell of the first piece on the board that the open blueprint still needs.
    private static func partOnBoard(in state: GameState) -> Coord? {
        guard let blueprint = state.town.blueprint else { return nil }
        return Board.allCoords.first {
            guard case .item(let item)? = state.board[$0] else { return false }
            return blueprint.stillNeeds(item) > 0
        }
    }

    private static func anyTopPiece(in state: GameState) -> Coord? {
        Board.allCoords.first {
            guard case .item(let item)? = state.board[$0] else { return false }
            return item.isTopTier
        }
    }
}
