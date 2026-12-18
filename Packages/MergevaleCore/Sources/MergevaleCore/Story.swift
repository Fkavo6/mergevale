/// The six villagers of chapter 1 (phase 5 spec section 5.3), in the order their story orders come. Saved by raw value, so
/// a name here never changes once a tester build has it.
public enum Villager: String, Codable, CaseIterable, Sendable {
    case mavis
    case tansy
    case otto
    case ada
    case len
    case bryn

    /// The villager's full name.
    public var name: String {
        switch self {
        case .mavis: return "Mavis Trot"
        case .tansy: return "Tansy Platen"
        case .otto: return "Otto Brindle"
        case .ada: return "Ada Kett"
        case .len: return "Len Vale"
        case .bryn: return "Bryn Marlow"
        }
    }

    /// The name on a scene's lines and in sentences: "Mavis".
    public var firstName: String {
        String(name.prefix { $0 != " " })
    }

    /// The one piece this villager's story order asks for (the table in spec section 5.3).
    public var storyItem: Item {
        switch self {
        case .mavis: return Item(chain: .lumber, tier: 2)
        case .tansy: return Item(chain: .lumber, tier: 1)
        case .otto: return Item(chain: .stone, tier: 1)
        case .ada: return Item(chain: .bakery, tier: 1)
        case .len: return Item(chain: .lumber, tier: 3)
        case .bryn: return Item(chain: .garden, tier: 1)
        }
    }

    /// The chains this villager's filler orders come from.
    public var orderChains: [ChainID] {
        switch self {
        case .mavis, .tansy: return [.lumber]
        case .otto: return [.stone, .roofing]
        case .ada: return [.bakery]
        case .len: return [.lumber, .roofing]
        case .bryn: return [.garden]
        }
    }
}

extension GameState {
    /// A top piece this game has made: the first one in chain order (Lumber, Stone, Roofing, then the others), nil when none
    /// was made yet. Otto arrives with it, and Tansy's line names it (phase 5 spec sections 5.2 and 5.3).
    public var firstTopPiece: Item? {
        ChainID.allCases
            .map { Item(chain: $0, tier: Catalog.chain($0).topTier) }
            .first { discovered.contains($0) }
    }

    /// True when `villager` is in town (phase 5 spec section 5.3). Worked out from the game each time, never saved.
    public func isInTown(_ villager: Villager) -> Bool {
        switch villager {
        case .mavis, .tansy: return true
        case .otto: return firstTopPiece != nil
        case .ada: return finishedCottages >= 1
        case .len: return finishedCottages >= 2
        case .bryn: return townLevel.level >= 2
        }
    }
}

/// The scenes of chapter 1, in playing order (the table in phase 5 spec section 5.3). Saved by raw value, so a name here
/// never changes once a tester build has it.
public enum StoryScene: String, Codable, CaseIterable, Sendable {
    case welcomeBack
    case arrival
    case firstTopPiece
    case bakerArrives
    case secondCottageStarted
    case shopkeeperArrives
    case firstLoaf
    case ovenPlaced
    case gardenerArrives
    case firstParkBed
    case warehouseStarted
    case townHallStarted
    case onlyTheBell
    case bell
    case posterTrue
}

/// The steps of Tansy's tutorial, in order (phase 5 spec section 5.4).
public enum TutorialStep: String, CaseIterable, Sendable {
    case tapToolShed
    case mergeTwigs
    case handOverPlank
    case makeTownPiece
    case sendToTown
    case placeBlueprint
    case fillBlueprint
}

/// What the save keeps of the story (phase 5 spec section 7): the scenes seen, and the two tutorial steps that cannot be
/// read from the board or the town afterwards. Every other step is worked out (`GameState.tutorialStep`).
public struct StoryState: Hashable, Codable, Sendable {
    /// Scenes that ended or were skipped.
    public var seen: Set<StoryScene>
    /// The Tool shed has given a piece.
    public var hasTappedToolShed: Bool
    /// Two pieces have merged.
    public var hasMerged: Bool

    /// A new game's story. The welcome back is only for saves from before phase 5, so it counts as seen.
    public init(seen: Set<StoryScene> = [.welcomeBack], hasTappedToolShed: Bool = false, hasMerged: Bool = false) {
        self.seen = seen
        self.hasTappedToolShed = hasTappedToolShed
        self.hasMerged = hasMerged
    }
}

extension GameState {
    /// The scene to play now: the first one in playing order that was not seen and whose condition holds (phase 5 spec
    /// section 5.2). It is read from the game, not from an event, so closing the app never loses a scene.
    public var dueScene: StoryScene? {
        StoryScene.allCases.first { !story.seen.contains($0) && conditionHolds(for: $0) }
    }

    /// The table's "Due when" column (phase 5 spec section 5.3), without whether the scene was seen.
    public func conditionHolds(for scene: StoryScene) -> Bool {
        switch scene {
        case .welcomeBack: return finishedCottages >= 1
        case .arrival: return true
        case .firstTopPiece: return firstTopPiece != nil
        case .bakerArrives: return finishedCottages >= 1
        case .secondCottageStarted: return finishedCottages == 1 && isUnderWay(.cottage)
        case .shopkeeperArrives: return finishedCottages >= 2
        case .firstLoaf: return discovered.contains(Item(chain: .bakery, tier: 4))
        case .ovenPlaced: return isTrue(.bread)
        case .gardenerArrives: return isTrue(.gardener)
        case .firstParkBed: return isTrue(.park)
        case .warehouseStarted: return isUnderWay(.warehouse)
        case .townHallStarted: return isUnderWay(.townhall)
        case .onlyTheBell:
            return isTopLevel && !isTrue(.townHall) && PosterLine.allCases.filter { $0.rawValue <= 6 }.allSatisfy(isTrue)
        case .bell: return isTrue(.bell)
        case .posterTrue: return isTopLevel && posterIsTrue
        }
    }

    /// The scene ended or was skipped; it never plays again.
    public mutating func markSeen(_ scene: StoryScene) {
        story.seen.insert(scene)
    }

    /// The tutorial's current step: the first one not done (phase 5 spec section 5.4). Nil once a cottage is finished, which
    /// ends the tutorial whatever was passed over.
    public var tutorialStep: TutorialStep? {
        finishedCottages >= 1 ? nil : TutorialStep.allCases.first { !isDone($0) }
    }

    private func isDone(_ step: TutorialStep) -> Bool {
        switch step {
        case .tapToolShed: return story.hasTappedToolShed
        case .mergeTwigs: return story.hasMerged
        case .handOverPlank: return orders.delivered.contains(.mavis)
        case .makeTownPiece: return firstTopPiece != nil
        case .sendToTown: return !storage.isEmpty || town.buildings.contains { !$0.parts.isEmpty }
        case .placeBlueprint: return town.buildings.contains { $0.kind == .cottage }
        // The finished cottage ends the tutorial itself.
        case .fillBlueprint: return false
        }
    }

    /// True when a building of `kind` has all its parts and is not finished.
    private func isUnderWay(_ kind: BuildingKind) -> Bool {
        town.buildings.contains { $0.kind == kind && !$0.isFinished && $0.hasAllParts }
    }

    private var isTopLevel: Bool { townLevel.level >= TownLevel.topLevel }

    /// Starts the story in a save from before version 7 (phase 5 spec section 7). With a finished cottage, the scenes whose
    /// condition already holds count as seen, except the welcome back and the ending, and the tutorial is over. Without
    /// one, the story starts from the beginning and passes over the two saved tutorial steps the board shows were done.
    mutating func moveStoryIn() {
        story = StoryState()
        // A new game has only a Twig. A second tier means a merge, or a lucky first drop, which teaches the same.
        story.hasMerged = discovered.contains { $0.tier >= 2 }
        let startingPieces: Set<Item> = [Item(chain: .lumber, tier: 1), Item(chain: .lumber, tier: 2)]
        story.hasTappedToolShed = !discovered.isSubset(of: startingPieces)
        guard finishedCottages >= 1 else { return }
        let keptForLater: Set<StoryScene> = [.welcomeBack, .posterTrue]
        story.seen = Set(StoryScene.allCases.filter { !keptForLater.contains($0) && conditionHolds(for: $0) })
    }
}
