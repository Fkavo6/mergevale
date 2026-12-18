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
