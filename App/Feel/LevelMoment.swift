/// The New town level card (phase 5 spec section 4.1, decision D4). It is stored state, not a feel event, so it survives
/// the launch catch-up (which runs before any view exists) and can wait behind a sheet. While it shows it covers the
/// screen, so the "Town level N!" banner waits until it closes (phase 5 spec section 5.2: the level moment first, then the
/// banners).
struct LevelMoment: Equatable, Identifiable, Sendable {
    /// Counts up for each card, so a card that follows another right away still changes the id the views watch.
    let id: Int
    /// The town level reached; the highest one when one catch-up crossed two.
    let level: Int
    /// What the level brought, one sentence each (unlocks, arrivals, "Energy refilled."), without "Town level N!".
    let lines: [String]
    /// True when the level filled energy that was already on, so the energy count pulses when the card closes (decision
    /// D5).
    let energyRefilled: Bool
}
