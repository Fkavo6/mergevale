/// Every sound effect the game plays (phase 5 spec section 4.3). The raw value is the file name in
/// `App/Resources/Sounds`, bundled at the app's top level; `SOURCES.md` there says which Kenney file each one came from.
enum SoundName: String, CaseIterable, Sendable {
    /// A generator or basket hands out a piece.
    case generatorTap = "generator-tap"
    /// A merge into tier 2, the lowest pitch. Each higher tier is a few semitones higher (decision D14).
    case merge2 = "merge-2"
    /// A merge into tier 3, 2 semitones above merge-2.
    case merge3 = "merge-3"
    /// A merge into tier 4, 4 semitones above merge-2.
    case merge4 = "merge-4"
    /// A merge into tier 5, 5 semitones above merge-2.
    case merge5 = "merge-5"
    /// A merge into tier 6, 7 semitones above merge-2.
    case merge6 = "merge-6"
    /// A generator tap the game refused (board full, out of energy, or the clock is checking the time).
    case refused
    /// A top piece leaves the board for the town.
    case sendToTown = "send-to-town"
    /// Coins collected from a cottage or the Town Hall's gift.
    case coins
    /// A piece is handed to a villager for an order.
    case orderDelivered = "order-delivered"
    /// A building is finished.
    case buildingFinished = "building-finished"
    /// The new town level card opens.
    case newLevel = "new-level"
    /// A button press.
    case button
    /// A sheet opens.
    case sheetOpen = "sheet-open"
    /// A sheet closes.
    case sheetClose = "sheet-close"
    /// The Town Hall bell, in the scene where it first rings (phase 5 spec section 5.3).
    case bell

    /// The file type of every sound: Core Audio files (IMA4, mono, 44.1 kHz), which iOS plays without decoding Ogg.
    static let fileExtension = "caf"

    /// The merge sound for a new piece of `tier`, rising with the tier (phase 5 spec section 4.3). Tiers below 2 use
    /// merge-2 and tiers above 6 use merge-6, so a longer chain later still plays a sound.
    static func merge(tier: Int) -> SoundName {
        switch min(max(tier, 2), 6) {
        case 2: return .merge2
        case 3: return .merge3
        case 4: return .merge4
        case 5: return .merge5
        default: return .merge6
        }
    }
}
