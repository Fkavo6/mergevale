import Foundation
import MergevaleCore
import Observation

/// The app's one game: the core `GameState`, the cell picked by a first tap, and the notice above the board.
/// Every change is saved to a JSON file at once.
@MainActor
@Observable
final class GameModel {
    private(set) var state: GameState
    /// The cell picked by a first tap. The next tap on another cell moves, merges or swaps into it.
    private(set) var selected: Coord? = nil
    /// The note above the board after something happened (a top tier piece, a new piece, a full board).
    private(set) var notice: Notice? = nil
    /// How long a short notice stays before the banner clears it.
    static let noticeSeconds: Double = 3
    /// The longest a notice stays, however long its text.
    static let longestNoticeSeconds: Double = 8

    /// How long a notice with `text` stays: 3 seconds, and 1 more for every full 40 characters past the first 40, at most
    /// 8, so a long joined banner (a finish, a level and an arrival) can be read before it goes.
    static func noticeSeconds(for text: String) -> Double {
        let extra = Double(max(0, text.count - 40) / 40)
        return min(noticeSeconds + extra, longestNoticeSeconds)
    }
    /// How much longer a villager's line stays: it is read, not glanced at.
    static let lineExtraSeconds: Double = 2

    /// How long `notice` stays: by its text, and `lineExtraSeconds` more for a villager's line.
    static func noticeSeconds(for notice: Notice) -> Double {
        let seconds = noticeSeconds(for: notice.text)
        if case .villager = notice.kind { return seconds + lineExtraSeconds }
        return seconds
    }
    /// What the next tap on the town grid does.
    private(set) var townMode: TownMode = .idle
    /// True while the game's own card asks whether to send notes (phase 4 spec section 5.2).
    private(set) var isAskingAboutNotes = false
    /// Touches on the board screen so far, for the idle nudge (phase 5 spec section 3, phase 5A plan D11). Every board
    /// action counts one, and so does a board touch that reaches no action; the board waits 10 seconds after the latest
    /// before two pieces that can merge wiggle. Not saved.
    private(set) var touchCount = 0
    /// The New town level card while it shows, nil otherwise (phase 5 spec section 4.1, decision D4). It covers the screen
    /// like a sheet: news found meanwhile waits until `closeLevelMoment()`.
    private(set) var levelMoment: LevelMoment?
    /// A level reached while something else covered the screen, shown as the card when that cover closes.
    @ObservationIgnored private var heldLevel: LevelMoment?
    /// The id of the newest level card.
    @ObservationIgnored private var levelCount = 0
    /// Counts up each time a level card that refilled energy closes, so the energy count pulses then (decision D5). Never
    /// reset, not even by a new game, so a view keyed on it never pulses for nothing.
    private(set) var energyPulse = 0
    /// The picture behind both screens: it follows the part the blueprint needs next (spec 2B section 4.6).
    var scene: SceneKind { SceneKind(nextPart: state.nextNeededPart) }
    /// The coins just collected, for the rising number over the cottage, or over the Town Hall for its daily gift.
    private(set) var collectFlash: CollectFlash? = nil
    @ObservationIgnored private var flashCount = 0
    /// The feel log (phase 5 spec section 4): the moments just played on the board and in the town, newest last, for the
    /// motion, sounds and haptics. One action can add several. Only the last `feelLogSize` are kept. Ids count up and are
    /// never reused, so each reader keeps the last id it handled and acts only on newer ones.
    private(set) var feels: [Feel] = []
    /// How many feels the log keeps. A reader that falls further behind only misses motion; the game state is the truth.
    static let feelLogSize = 32
    /// The id of the newest feel ever added. Start over does not reset it, so ids are never reused.
    @ObservationIgnored private var feelCount = 0
    /// Top tier pieces sent to the town since the Town tab was last on screen, for the number on the tab (phase 5 spec
    /// section 4.1).
    private(set) var unseenSentCount = 0
    /// Where "now" comes from: the game clock in the app (`GameClock`, phase 4 spec section 5.1), a fixed clock in tests.
    @ObservationIgnored private let clock: () -> Date
    /// Where a day starts, for the shop's daily prices. The phone's calendar in the app, so a time zone change while the
    /// app runs is followed; a fixed one in tests.
    @ObservationIgnored private let calendar: Calendar
    /// Schedules and removes local notes; nil in tests that do not look at notes, so nothing asks or schedules there.
    @ObservationIgnored private let notes: NoteCenter?
    /// Where "the notes card has asked" is kept: the phone's settings in the app, memory in tests. Outside the game save,
    /// so Start over does not ask again.
    @ObservationIgnored private let settings: KeyValueStore
    /// The settings key for "the notes card has asked".
    static let notesAskedKey = "notes.asked"
    /// True from a yes on the notes card until the system's own prompt is answered: that prompt covers the screen too.
    @ObservationIgnored private var awaitingSystemAnswer = false

    @ObservationIgnored private var noticeCount = 0
    /// What the catch-up at the start of the action now running showed, nil when it found nothing. Any banner the action
    /// then shows follows this text (see `show`), so news that is told only once is never replaced. It is set by
    /// `caughtUpNow()` and cleared when the action ends (`endAction()`), so it never reaches a later, unrelated banner.
    @ObservationIgnored private var catchUpText: String?
    /// True while something covers the screen: the Shop sheet, the Build menu or the Start over question (the views say so
    /// through `setCovered`), the notes card, the system's prompt after it, the level card (phase 5 decision D4) or a story
    /// scene. Every
    /// catch-up then (one with no tap, like a build ending, and the one before an action) keeps its news in `heldNews`
    /// instead of showing it under the cover, where it would time out unseen. Worked out in `updateCover`.
    @ObservationIgnored private var isCovered = false
    /// What the views last said through `setCovered`, kept apart from the card and the system prompt so neither closing
    /// uncovers a sheet that is still open.
    @ObservationIgnored private var viewCovered = false
    /// Catch-up news found while the screen was covered, told when the cover closes.
    @ObservationIgnored private var heldNews: String?
    /// The notice showing when the cover opened, so closing can tell a banner an action showed under the cover from an
    /// older one.
    @ObservationIgnored private var noticeIDAtCover: Int?
    /// Feel events that town news brought while the screen was covered, logged when the cover closes together with
    /// `heldNews` (phase 5 decision D3), so a finish never plays its sound and haptic unseen under a sheet.
    @ObservationIgnored private var heldFeels: [FeelEvent] = []
    /// True while something covers the screen: an observed copy of `isCovered`, which the idle nudge reads (phase 5
    /// decision D11). Written only when it changes, so views are not woken for nothing.
    private(set) var isScreenCovered = false

    /// True once the screens are up (`beginStory()`). Orders and scenes start only then, so nothing plays while the model is
    /// being made, and a test that is not about them never meets one.
    private(set) var storyIsOn = false
    /// The places, counted from the left, whose order cards were just handed over. They stay empty until the next order comes
    /// a second later, so the card beside them does not slide under the flying piece.
    private var emptyPlaces: Set<Int> = []
    /// How many orders were handed over since launch. RootView waits one second after each change, then calls `nextOrder()`.
    private(set) var deliveryCount = 0
    /// How long the next order waits after a delivery, in seconds.
    static let nextOrderSeconds: Double = 1
    /// Story orders that just arrived and whose line has not been in the banner yet, oldest first. Each line waits until no
    /// other banner shows (phase 5 spec section 5.1).
    @ObservationIgnored private var waitingLines: [Order] = []
    /// The story scene on screen, nil when none plays (phase 5 spec section 5.2). It covers the screen like the level card.
    private(set) var playingScene: ScenePlay?
    /// True while a piece, a building or a stored piece is being dragged, so no scene starts in the middle of it.
    @ObservationIgnored private var isDragging = false
    /// True when the notes card is due but the level card or a scene comes first (phase 5 spec section 5.2).
    @ObservationIgnored private var notesAskWaits = false
    /// True when a level card that refilled energy closed but something still covers the energy count.
    @ObservationIgnored private var pulseWaits = false
    /// True when the cover that just closed let something with its own sound go: a held moment or a level card. The view
    /// that closed it then plays no closing sound, so one tap still makes one sound.
    @ObservationIgnored private(set) var closeWasLoud = false

    @ObservationIgnored private var rng: SeededRNG
    private let saveURL: URL

    /// True while the game clock holds after a restart (phase 4 spec section 5.1). Game time is then the held time, so an
    /// action that starts a timer, spends energy or depends on the day would gain the hold's gap when it ends: it waits.
    @ObservationIgnored private let clockHolds: () -> Bool
    /// The banner for an action that waits for the clock.
    static let clockHoldsText = "Checking the time. Try again in a moment."

    init(
        saveURL: URL = GameModel.defaultSaveURL(),
        clock: @escaping () -> Date = { Date() },
        calendar: Calendar = .autoupdatingCurrent,
        notes: NoteCenter? = nil,
        settings: KeyValueStore = MemoryStore(),
        clockHolds: @escaping () -> Bool = { false }
    ) {
        self.saveURL = saveURL
        self.clock = clock
        self.clockHolds = clockHolds
        self.calendar = calendar
        self.notes = notes
        self.settings = settings
        rng = SeededRNG(seed: UInt64.random(in: 0...UInt64.max))
        state = GameModel.loadOrStartNew(from: saveURL)
        // Builds that ended while the app was closed finish now, and milestones that reading a save no longer hands out
        // are handed out (phase 3 spec section 4.3). The banner is the first thing the player sees.
        catchUp()
    }

    /// The saved game, or a new one. A file that exists but cannot be read is kept beside it as `.corrupt`
    /// instead of being overwritten by the first save.
    nonisolated private static func loadOrStartNew(from url: URL) -> GameState {
        guard let data = try? Data(contentsOf: url) else {
            return GameState.newGame()
        }
        if let saved = try? JSONDecoder().decode(GameState.self, from: data) {
            return saved
        }
        let corrupt = url.appendingPathExtension("corrupt")
        try? FileManager.default.removeItem(at: corrupt)
        try? FileManager.default.moveItem(at: url, to: corrupt)
        return GameState.newGame()
    }

    nonisolated static func defaultSaveURL() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("mergevale-save.json")
    }

    /// A tap: with a cell already picked, moves the picked piece here. Otherwise a generator or a bread basket drops a
    /// piece and an item is picked.
    func tapCell(_ c: Coord) {
        noteTouch()
        defer { endAction() }
        if let from = selected {
            selected = nil
            if from != c {
                report(state.move(from: from, to: c), from: from, byDrag: false)
            }
            return
        }
        switch state.board[c] {
        case .some(.generator), .some(.basket):
            if refusedWhileClockHolds() {
                // A refused tap shakes, the clock hold included. Emitted here and not in `refusedWhileClockHolds`, which
                // the town actions share.
                emit([.refused(at: c, reason: .clockHolds)])
                return
            }
            var generatorRNG = rng
            let result = state.tap(c, now: clock(), rng: &generatorRNG)
            rng = generatorRNG
            switch result {
            case .boardFull:
                emit([.refused(at: c, reason: .boardFull)])
                show(.boardFull, "The board is full. Merge or move pieces to make room.")
            case .outOfEnergy(let nextIn):
                emit([.refused(at: c, reason: .outOfEnergy)])
                show(.notAllowed, EnergyText.outOfEnergy(nextIn: nextIn))
                askAboutNotesIfDue()
            case .spawned(let at, let item):
                emit([.spawned(from: c, to: at, item: item)])
                save()
            case .notAGenerator:
                save()
            }
        case .some(.item):
            selected = c
        case .none:
            break
        }
    }

    /// Picks up any piece, generators included, so the next tap moves it. Used by long press and VoiceOver.
    func pick(_ c: Coord) {
        noteTouch()
        guard state.board[c] != nil else { return }
        selected = c
    }

    /// The end of a drag from `a` to `b`.
    func drop(from a: Coord, to b: Coord) {
        noteTouch()
        defer { endAction() }
        selected = nil
        report(state.move(from: a, to: b), from: a, byDrag: true)
    }

    func newGame() {
        noteTouch()
        state = GameState.newGame()
        selected = nil
        notice = nil
        heldNews = nil
        townMode = .idle
        collectFlash = nil
        // The old game's moments must not play on the new board. `feelCount` keeps counting, so no id comes back.
        feels = []
        heldFeels = []
        levelMoment = nil
        heldLevel = nil
        unseenSentCount = 0
        emptyPlaces = []
        waitingLines = []
        playingScene = nil
        notesAskWaits = false
        pulseWaits = false
        // Neither the level card nor a scene covers the screen any more.
        updateCover()
        save()
        endAction()
    }

    /// Counts a touch on the board screen, so the idle nudge waits 10 seconds again (phase 5 spec section 3, phase 5A plan
    /// D11). The board actions call it themselves; the board view calls it for a touch that reaches no action, like a drag
    /// that ends in a gap.
    func noteTouch() {
        touchCount += 1
    }

    /// Called by the views when a sheet or dialog opens over the screen (`true`) and when it closes (`false`). Closing tells
    /// the catch-up news that waited meanwhile, so a finish or a level is never told only under a cover: in front of a
    /// banner an action showed under the cover (as it would have read with no cover), or alone.
    func setCovered(_ covered: Bool) {
        viewCovered = covered
        updateCover()
    }

    /// The level card closed: its Continue button, a tap or the escape gesture (phase 5 spec section 4.1). What waited behind
    /// the card follows (`updateCover`). A refill pulses the energy count once it can be seen (decision D5).
    func closeLevelMoment() {
        guard let moment = levelMoment else { return }
        levelMoment = nil
        pulseWaits = pulseWaits || moment.energyRefilled
        updateCover()
    }

    /// Works out `isCovered` (and its observed copy `isScreenCovered`) from the views, the notes card, the system prompt,
    /// the level card and the story scene. When the screen is free, the next thing that waited takes it, in the order of
    /// phase 5 spec section 5.2: a level card, then the scenes that are due, then the notes card. When nothing covers the
    /// screen any more, the feel events that waited are logged and the news that waited is told, so the sound, the haptic
    /// and the banner come together (phase 5 decision D3).
    private func updateCover() {
        closeWasLoud = false
        if !viewCovered, !isAskingAboutNotes, !awaitingSystemAnswer, levelMoment == nil, playingScene == nil {
            if let waiting = heldLevel {
                heldLevel = nil
                levelMoment = waiting
                closeWasLoud = true
            } else if storyIsOn, let due = state.dueScene {
                // A drag holds it back: `setDragging(false)` looks again.
                if !isDragging { play(due) }
            } else if notesAskWaits {
                notesAskWaits = false
                isAskingAboutNotes = true
            }
        }
        let covered = viewCovered || isAskingAboutNotes || awaitingSystemAnswer || levelMoment != nil || playingScene != nil
        if covered, !isCovered {
            noticeIDAtCover = notice?.id
        }
        isCovered = covered
        if isScreenCovered != covered {
            isScreenCovered = covered
        }
        guard !covered else { return }
        if pulseWaits {
            pulseWaits = false
            energyPulse += 1
        }
        let feelsThatWaited = heldFeels
        heldFeels = []
        closeWasLoud = !FeelSound.cues(for: feelsThatWaited).isEmpty
        emit(feelsThatWaited)
        if let text = heldNews {
            heldNews = nil
            if let shown = notice, shown.id != noticeIDAtCover {
                show(shown.kind, "\(text) \(shown.text)")
            } else {
                show(.townNews, text)
            }
        }
        showWaitingLine()
    }

    /// Clears the notice `id` when it is still the one shown. A newer notice is left alone. A villager's line that waited for
    /// the banner comes next.
    func dismissNotice(id: Int) {
        if notice?.id == id {
            notice = nil
            showWaitingLine()
        }
    }

    // MARK: Story scenes

    /// Puts `scene` on screen. Good news in the banner would time out unseen behind it, so it waits with the other held news,
    /// and a villager's line goes back to the front of its queue.
    private func play(_ scene: StoryScene) {
        guard let play = ScenePlay(scene, in: state) else {
            // No lines for it: it counts as seen, so the scenes after it still play.
            state.markSeen(scene)
            return
        }
        playingScene = play
        guard let shown = notice, shown.kind.isGoodNews else { return }
        notice = nil
        if case .villager(let villager) = shown.kind {
            waitingLines = state.orders.open.filter { $0.villager == villager } + waitingLines
        } else {
            heldNews = joinedOptional(heldNews, shown.text)
        }
    }

    /// A tap on the scene: the next line, or the end of the scene after its last one.
    func advanceScene() {
        guard var play = playingScene else { return }
        if play.advance() {
            playingScene = play
        } else {
            endScene()
        }
    }

    /// Skip, or the escape gesture: the scene ends here and counts as seen.
    func skipScene() {
        endScene()
    }

    /// The scene is over: it is marked as seen and saved, so it never plays again, and what waited behind it follows.
    private func endScene() {
        guard let play = playingScene else { return }
        playingScene = nil
        state.markSeen(play.scene)
        save()
        updateCover()
    }

    /// Called by the board, the town grid and the storage row when a drag starts (`true`) and ends or is cancelled (`false`).
    func setDragging(_ dragging: Bool) {
        guard dragging != isDragging else { return }
        isDragging = dragging
        if !dragging {
            updateCover()
        }
    }

    // MARK: Orders

    /// Turns the story on: the orders, the scenes and the tutorial (phase 5 spec sections 5.1 to 5.4). RootView calls it once
    /// the screens are up.
    func beginStory() {
        guard !storyIsOn else { return }
        storyIsOn = true
        endAction()
    }

    /// Runs at the end of every action and catch-up. The text that a later banner of the same action would have followed is
    /// used up, and once the story is on, the orders are brought up to date with what the action changed and a scene that is
    /// due now starts.
    private func endAction() {
        catchUpText = nil
        guard storyIsOn else { return }
        if !ordersWait {
            refreshOrders()
        }
        updateCover()
    }

    /// Makes the orders that are due (`GameState.refreshOrders`) and saves them. A story order that just opened puts its
    /// villager's line in the queue for the banner; a filler order's line shows only when its card is tapped.
    private func refreshOrders() {
        var next = state
        var orderRNG = rng
        next.refreshOrders(rng: &orderRNG)
        guard next != state else { return }
        let before = state.orders.open
        rng = orderRNG
        state = next
        waitingLines += next.orders.open.filter { $0.kind == .story && !before.contains($0) }
        save()
    }

    /// Hands the first piece on the board that order `id` wants to its villager (phase 5 spec section 5.1): the coins go into
    /// the total and the next order comes after a second. It works while the game clock holds too, since nothing in it
    /// depends on the time. Nothing happens when the piece is not on the board.
    func handOver(_ id: Int) {
        noteTouch()
        defer { endAction() }
        guard let slot = orderPlaces.firstIndex(where: { $0?.id == id }),
              case .delivered(let order, let from) = state.deliver(id) else { return }
        selected = nil
        // The villager has what the line asked for, so the line goes too.
        waitingLines.removeAll { $0.id == id }
        if notice?.kind == .villager(order.villager) {
            notice = nil
        }
        // The piece frees a cell, so a waiting generator may land.
        let landed = landWaitingGenerators()
        emit([.orderDelivered(from: from, item: order.item, slot: slot, coins: order.coins)]
            + Self.landedFeels(landed.landings))
        if let text = landed.text {
            show(.townNews, text)
        }
        emptyPlaces.insert(slot)
        deliveryCount += 1
        save()
    }

    /// True for the second after a delivery, while the next order waits.
    var ordersWait: Bool { !emptyPlaces.isEmpty }

    /// The places of the order cards from left to right: an open order each, or nil for one that was just handed over.
    var orderPlaces: [Order?] {
        var places: [Order?] = state.orders.open
        for place in emptyPlaces.sorted() { places.insert(nil, at: min(place, places.count)) }
        return places
    }

    /// The second after a delivery is over: the next order slides in.
    func nextOrder() {
        guard ordersWait else { return }
        emptyPlaces = []
        endAction()
    }

    /// A tap on an order's card: its villager says their line in the banner.
    func tapOrder(_ id: Int) {
        noteTouch()
        guard let order = state.orders.open.first(where: { $0.id == id }) else { return }
        waitingLines.removeAll { $0.id == id }
        show(.villager(order.villager), StoryText.chapter1.line(for: order))
    }

    /// Who wants the piece in each cell that a Hand over would take: the first matching cell of every open order. The board
    /// gives those cells a soft glow.
    var wantedCells: [Coord: Villager] {
        var cells: [Coord: Villager] = [:]
        for order in state.orders.open {
            if let c = state.board.firstCell(of: order.item) { cells[c] = order.villager }
        }
        return cells
    }

    /// Seconds left on the building the Goal card waits for, nil when it waits for none or for a builder. Read from the clock
    /// without catching up, so drawing the card never changes the game.
    var goalTimeLeft: TimeInterval? {
        guard case .wait(_, let endsAt?) = state.goal.step else { return nil }
        return max(0, endsAt.timeIntervalSince(clock()))
    }

    /// Shows the oldest villager's line that waits, once no other banner shows and nothing covers the screen. A line whose
    /// order has gone meanwhile is dropped.
    private func showWaitingLine() {
        guard notice == nil, !isCovered else { return }
        waitingLines.removeAll { !state.orders.open.contains($0) }
        guard !waitingLines.isEmpty else { return }
        let order = waitingLines.removeFirst()
        show(.villager(order.villager), StoryText.chapter1.line(for: order))
    }

    // MARK: Tutorial (phase 5 spec section 5.4)

    /// What Tansy says now on the board screen or the Town tab, nil once the tutorial is over and before the story is on.
    func tutorialLine(onTownTab: Bool) -> String? {
        storyIsOn ? TutorialGuide.line(in: state, onTownTab: onTownTab) : nil
    }

    /// Where her hand points on the board screen.
    var tutorialBoardTarget: TutorialGuide.Target? {
        storyIsOn ? TutorialGuide.boardTarget(in: state, picked: selected) : nil
    }

    /// Where her hand points on the Town tab.
    var tutorialTownTarget: TutorialGuide.Target? {
        storyIsOn ? TutorialGuide.townTarget(in: state, mode: townMode) : nil
    }

    // MARK: Board to town

    /// The picked top tier item, which the Goal card offers to send to the town.
    var selectedTopTierItem: Item? {
        guard let c = selected, case .item(let item)? = state.board[c], item.isTopTier else { return nil }
        return item
    }

    /// The picked cell holds a top tier item, so the Goal card shows "Send to town".
    var canSendSelected: Bool {
        selectedTopTierItem != nil
    }

    /// Sends the picked top tier item into storage.
    func sendSelectedToTown() {
        noteTouch()
        guard let c = selected else { return }
        selected = nil
        // Storage room depends on a finished Warehouse, so a build that ended while the app was closed counts.
        defer { endAction() }
        caughtUpNow()
        switch state.sendToTown(from: c) {
        case .sent(let item):
            let landed = landWaitingGenerators()
            emit([.sentToTown(from: c, item: item)] + Self.landedFeels(landed.landings))
            unseenSentCount += 1
            show(.townNews, joined("\(item.name) went to the town.", landed.text))
            save()
        case .storageFull:
            show(.notAllowed, "Storage is full. Use a piece from storage first.")
        case .notTopTier:
            break
        }
    }

    /// Picks `c` and sends it, for the VoiceOver action on a top tier cell.
    func sendToTown(from c: Coord) {
        selected = c
        sendSelectedToTown()
    }

    /// The Town tab is on screen: the number on it goes away.
    func townSeen() {
        if unseenSentCount != 0 {
            unseenSentCount = 0
        }
    }

    /// Lands the generators that were waiting for a free cell. Returns where each landed, for the feel log, and what to
    /// tell the player, nil when none landed.
    private func landWaitingGenerators() -> (landings: [GeneratorLanding], text: String?) {
        let landings = state.landPendingGenerators()
        guard !landings.isEmpty else { return ([], nil) }
        return (landings, landings.map { "The \(Catalog.generator($0.chain).name) has arrived." }.joined(separator: " "))
    }

    /// The feel events for generators that just landed, in landing order.
    private static func landedFeels(_ landings: [GeneratorLanding]) -> [FeelEvent] {
        landings.map { .generatorLanded(chain: $0.chain, at: $0.at) }
    }

    /// What to tell the player about milestones just reached, nil when nothing happened (phase 3 spec section 5.3): each
    /// town level reached, then "Energy refilled." when energy was already on, then the blueprints that are free now, then
    /// the generators that arrived, then the sentence that energy is on when it just turned on, as in "Town level 2! Energy
    /// refilled. The Warehouse blueprint is free to build. The Flower basket has arrived." A generator that waits for a
    /// cell is announced when it lands.
    private func milestoneText(_ news: MilestoneNews) -> String? {
        let sentences = news.levels.map { "Town level \($0)!" } + milestoneLines(news)
        return sentences.isEmpty ? nil : sentences.joined(separator: " ")
    }

    /// The milestone sentences that follow the levels, in banner order: "Energy refilled.", the blueprints that are free
    /// now, the generators that arrived, then the sentence that energy is on. The level card shows them one per line
    /// (phase 5 decision D4).
    private func milestoneLines(_ news: MilestoneNews) -> [String] {
        let refilled = news.energyRefilled ? [EnergyText.refilled] : []
        let free = news.unlocked.map { "The \(Catalog.building($0).name) blueprint is free to build." }
        let arrived = news.landed.map { "The \(Catalog.generator($0.chain).name) has arrived." }
        let started = news.energyStarted ? [EnergyText.started] : []
        return refilled + free + arrived + started
    }

    /// What to tell the player about what a catch-up found (phase 3 spec section 4.3), nil when nothing happened. First the
    /// buildings that finished ("Cottage finished!", "Cottage and Warehouse finished!", "Warehouse and cottage finished!",
    /// "3 buildings finished!", with "Storage holds 16." when a Warehouse is among them and "You have a second builder."
    /// when a Town Hall is), then the milestone sentences.
    private func newsText(_ news: TownNews) -> String? {
        joinedOptional(finishedText(news.finished), milestoneText(news.milestones))
    }

    /// The feel events for what town news found (phase 5 spec section 4.1): each finished building in the order it
    /// finished, then the milestones' events.
    private func feelEvents(_ news: TownNews) -> [FeelEvent] {
        news.finished.map { FeelEvent.buildingFinished(id: $0) } + feelEvents(news.milestones)
    }

    /// The feel events for milestones just reached, in banner order: each new generator that found a cell, then energy
    /// turning on. A level is not a feel event (phase 5 decisions D4 and D5).
    private func feelEvents(_ news: MilestoneNews) -> [FeelEvent] {
        Self.landedFeels(news.landed)
            + (news.energyStarted ? [FeelEvent.energyStarted] : [])
    }

    /// Makes the New town level card for the levels in `news` (phase 5 decision D4): one card for the highest level, with
    /// every line. With nothing covering the screen it shows at once and becomes the cover, so the banner and the feel
    /// events found with it wait until it closes. Under another cover (a sheet, the notes card, a card already showing) it
    /// waits in `heldLevel`, and a second level found meanwhile joins it: one card for the highest level, every line once.
    /// Nothing happens when no level was reached. Every news path calls it before it logs or tells anything.
    private func recordLevels(_ news: MilestoneNews) {
        guard let reached = news.levels.max() else { return }
        levelCount += 1
        var level = reached
        var lines = milestoneLines(news)
        var refilled = news.energyRefilled
        if let waiting = heldLevel {
            level = max(waiting.level, level)
            lines = waiting.lines + lines.filter { !waiting.lines.contains($0) }
            refilled = refilled || waiting.energyRefilled
        }
        let moment = LevelMoment(id: levelCount, level: level, lines: lines, energyRefilled: refilled)
        if isCovered {
            heldLevel = moment
        } else {
            levelMoment = moment
            updateCover()
        }
    }

    private func finishedText(_ ids: [Int]) -> String? {
        let kinds = ids.compactMap { state.town.building(id: $0)?.kind }
        guard let first = kinds.first else { return nil }
        var text: String
        if kinds.count == 1 {
            text = "\(Catalog.building(first).name) finished!"
        } else if kinds.count == 2, kinds[0] != kinds[1] {
            text = "\(Catalog.building(kinds[0]).name) and \(Catalog.building(kinds[1]).nameInSentence) finished!"
        } else {
            text = "\(kinds.count) buildings finished!"
        }
        if kinds.contains(.warehouse) {
            text += " Storage holds \(state.storageCapacity)."
        }
        if kinds.contains(.townhall) {
            text += " You have a second builder."
        }
        return text
    }

    /// Two optional sentences in one notice; nil when both are nil.
    private func joinedOptional(_ first: String?, _ second: String?) -> String? {
        switch (first, second) {
        case (let a?, let b?): return "\(a) \(b)"
        case (let a?, nil): return a
        case (nil, let b?): return b
        case (nil, nil): return nil
        }
    }

    /// Two sentences in one notice.
    private func joined(_ first: String, _ second: String?) -> String {
        second.map { "\(first) \($0)" } ?? first
    }

    // MARK: Town

    /// Coins or baskets waiting in building `id` right now.
    func amountWaiting(in id: Int) -> Int {
        state.amountWaiting(in: id, now: clock())
    }

    /// True when building `id` makes something but touches no road, so the town shows a "No road" badge on it.
    /// A blueprint makes nothing yet and the Warehouse never does, so neither gets the badge.
    func needsRoad(_ id: Int) -> Bool {
        guard let b = state.town.building(id: id), b.isFinished, b.spec.makesSomething else { return false }
        return !state.town.touchesRoad(b)
    }

    /// Starts choosing a place for blueprint `kind`, if the Build menu would offer it: owned, and not in the town yet. The
    /// town catches up first, because what the menu offers depends on the milestones reached.
    func startPlacing(_ kind: BuildingKind) {
        defer { endAction() }
        caughtUpNow()
        beginPlacing(kind)
    }

    /// `startPlacing(_:)` for a town that was just brought up to now.
    private func beginPlacing(_ kind: BuildingKind) {
        guard state.town.blueprint == nil, state.blueprintStatus(kind) == .ready else { return }
        townMode = .placing(kind)
    }

    /// Buys blueprint `kind` and goes straight to choosing where it goes. With too few coins nothing is spent and the
    /// banner says the price. The town catches up first, so a blueprint a finished build just made free is not bought; it
    /// goes to placing all the same.
    func buyBlueprint(_ kind: BuildingKind) {
        // At the held time a build that ended since (and would make the blueprint free) is not counted yet.
        if refusedWhileClockHolds() { return }
        defer { endAction() }
        let ownedBefore = state.owns(kind)
        caughtUpNow()
        switch state.buyBlueprint(kind) {
        case .bought:
            save()
            beginPlacing(kind)
        case .notEnoughCoins(let price):
            show(.notAllowed, "The \(Catalog.building(kind).name) blueprint costs \(price) coins.")
        case .alreadyOwned:
            // The catch-up above just made it free: go on to placing it, as after a buy. A blueprint owned before
            // (which the menu never offers to buy) still does nothing.
            if !ownedBefore { beginPlacing(kind) }
        case .notYet:
            // Below the level it can be bought from, the menu offers no button, so the screen never asks for this.
            break
        }
    }

    func toggleRoadMode() {
        townMode = townMode == .road ? .idle : .road
    }

    func cancelTownMode() {
        townMode = .idle
    }

    /// Picks the stored piece at `index`, or drops the pick when it is already picked. The Bakery oven and the Park bed
    /// need no blueprint (a Park bed can still go into the Town Hall's blueprint; the tile tapped next decides); a building
    /// part does.
    func tapStorage(_ index: Int) {
        guard state.storage.indices.contains(index) else { return }
        if Catalog.producerBuilding(for: state.storage[index]) != nil {
            townMode = townMode == .producer(index: index) ? .idle : .producer(index: index)
            return
        }
        guard state.town.blueprint != nil else {
            if case .placing(let kind) = townMode {
                show(.notAllowed, "Tap where the \(Catalog.building(kind).nameInSentence) goes first.")
            } else {
                show(.notAllowed, "Place a blueprint first. Tap Build.")
            }
            return
        }
        townMode = townMode == .part(index: index) ? .idle : .part(index: index)
    }

    /// A tap on town tile `c`, read according to the mode. The town is brought up to now first, once, so a finish that is due
    /// is reported and the tap works on the town as it is.
    func tapTownTile(_ c: Coord) {
        if refusedWhileClockHolds() { return }
        defer { endAction() }
        let now = caughtUpNow()
        switch townMode {
        case .road:
            if state.town.roads.contains(c) {
                if state.liftRoad(at: c, now: now) == .lifted { save() }
            } else {
                switch state.layRoad(at: c, now: now) {
                case .laid: save()
                case .noStock: show(.notAllowed, "No road left. Buy more in the Shop.")
                case .lifted, .offGrid, .occupied, .notARoad: break
                }
            }
        case .placing(let kind):
            switch state.placeBlueprint(kind, at: c) {
            case .placed:
                townMode = .idle
                save()
            case .doesNotFit:
                show(.notAllowed, "The \(Catalog.building(kind).nameInSentence) does not fit there.")
            case .blueprintExists:
                townMode = .idle
            case .notOwned, .alreadyInTown:
                townMode = .idle
            }
        case .part(let index):
            townMode = .idle
            guard let target = state.town.building(at: c), target.buildState == .blueprint else {
                show(.notAllowed, "Tap the blueprint to put the part in.")
                return
            }
            putPart(index, now: now)
        case .producer(let index):
            // A tile that does not fit keeps the pick, so the next tap can try another tile.
            if putPiece(index, at: c, now: now) {
                townMode = .idle
            }
        case .building(let id):
            townMode = .idle
            guard state.town.building(at: c)?.id != id else { return }
            moveBuilding(id, to: c, now: now)
        case .idle:
            guard let b = state.town.building(at: c) else { return }
            if b.isFinished, collect(b.id, now: now) { return }
            if b.kind == .townhall, b.isFinished, collectGift(now: now) { return }
            townMode = .building(id: b.id)
        }
    }

    /// Long press or VoiceOver: picks building `id` for moving, even when it has coins waiting.
    func pickBuilding(_ id: Int) {
        guard state.town.building(id: id) != nil else { return }
        townMode = .building(id: id)
    }

    /// The end of a drag of building `id` to a new top left tile.
    func dragBuilding(_ id: Int, to origin: Coord) {
        if refusedWhileClockHolds() { return }
        defer { endAction() }
        townMode = .idle
        moveBuilding(id, to: origin, now: caughtUpNow())
    }

    /// The end of a drag of the stored piece at `index` onto tile `c`.
    func dropPart(_ index: Int, on c: Coord) {
        if refusedWhileClockHolds() { return }
        defer { endAction() }
        townMode = .idle
        let now = caughtUpNow()
        if state.storage.indices.contains(index), Catalog.producerBuilding(for: state.storage[index]) != nil {
            putPiece(index, at: c, now: now)
            return
        }
        guard state.town.blueprint != nil else {
            show(.notAllowed, "Place a blueprint first. Tap Build.")
            return
        }
        guard let target = state.town.building(at: c), target.buildState == .blueprint else {
            show(.notAllowed, "Tap the blueprint to put the part in.")
            return
        }
        putPart(index, now: now)
    }

    func removePickedBlueprint() {
        guard case .building(let id) = townMode else { return }
        townMode = .idle
        switch state.removeBlueprint(id) {
        case .removed: save()
        case .hasParts: show(.notAllowed, "A blueprint with parts in it can move but not go away.")
        case .noSuchBlueprint: break
        }
    }

    // MARK: Builders

    /// Brings the town up to now (phase 3 spec section 4.3): builds that ended are finished, waiting ones start, and
    /// milestones are handed out. What happened becomes one banner; the game is saved when anything changed. While a
    /// sheet, a dialog or the level card covers the screen the banner waits until it closes (see `setCovered`).
    func catchUp() {
        defer { endAction() }
        guard let text = catchUp(at: clock()) else { return }
        if isCovered {
            heldNews = joinedOptional(heldNews, text)
        } else {
            show(.townNews, text)
        }
    }

    /// Brings the town up to `now` and saves when anything changed. What it found goes into the feel log, or waits while
    /// the screen is covered (`emit(caughtUp:)`). Returns what to tell the player, nil when nothing happened; the caller
    /// shows it or holds it.
    private func catchUp(at now: Date) -> String? {
        let before = state
        let news = state.catchUp(now: now)
        if state != before {
            save()
        }
        recordLevels(news.milestones)
        emit(caughtUp: feelEvents(news))
        return newsText(news)
    }

    /// True, with a banner, while the game clock holds after a restart: the action waits (see `clockHolds`). Merges, picks,
    /// sending pieces to storage and the town's modes do not gain from the held time and are not refused.
    private func refusedWhileClockHolds() -> Bool {
        guard clockHolds() else { return false }
        show(.notAllowed, Self.clockHoldsText)
        return true
    }

    /// Brings the town up to now before an action and hands back that same moment, so the action works on the town as it
    /// is. What the catch-up found is shown at once and kept in `catchUpText` for the action's own banner to follow; under
    /// a cover it is held instead, and the action's banner stands alone until the cover closes. Drawing never calls this.
    @discardableResult
    private func caughtUpNow() -> Date {
        let now = clock()
        let text = catchUp(at: now)
        if isCovered {
            heldNews = joinedOptional(heldNews, text)
            catchUpText = nil
        } else {
            if let text {
                show(.townNews, text)
            }
            catchUpText = text
        }
        return now
    }

    /// The earliest moment a build under way finishes, nil when none is. The app wakes then to catch up.
    var nextBuildEnd: Date? { state.nextBuildEnd }

    /// Game seconds until the next build end, nil when no build is under way. The app sleeps that long and catches up; if
    /// game time stood still meanwhile (it got ahead of real time), the build is not due yet and the app waits again.
    var secondsToNextBuildEnd: TimeInterval? {
        nextBuildEnd.map { $0.timeIntervalSince(clock()) }
    }

    /// The time left on building `id` while a builder is on it, nil for a blueprint, a waiting building and a finished
    /// one. It is read from the clock and never catches up, so drawing the town never changes the game.
    func timeLeft(on id: Int) -> TimeInterval? {
        guard case .beingBuilt(let endsAt)? = state.town.building(id: id)?.buildState else { return nil }
        return max(0, endsAt.timeIntervalSince(clock()))
    }

    /// Energy as it stands now, nil before energy is on (phase 4 spec section 4.2). It is read from the clock and never
    /// catches up, so drawing the header never changes the game.
    func energyNow() -> EnergyReading? {
        guard let energy = state.energy else { return nil }
        let now = clock()
        return EnergyReading(
            points: energy.settled(at: now).points,
            nextIn: energy.secondsToNext(at: now),
            fullIn: energy.secondsToFull(at: now)
        )
    }

    /// A tap on the energy count: says how long until energy is full.
    func tapEnergy() {
        noteTouch()
        guard let reading = energyNow() else { return }
        show(.energy, EnergyText.banner(reading))
    }

    // MARK: Notes

    /// Opens the notes card the first time energy runs out or a timed build starts (phase 4 spec section 3). It asks once
    /// ever: the answer is kept in the settings store. Behind the level card or a story scene it waits its turn (phase 5 spec
    /// section 5.2). With no note center, or while a sheet is open, it does not ask; it asks the next time one of the two
    /// happens.
    private func askAboutNotesIfDue() {
        guard notes != nil, !isAskingAboutNotes, !viewCovered, !awaitingSystemAnswer,
              settings.object(forKey: Self.notesAskedKey) as? Bool != true else { return }
        if levelMoment != nil || playingScene != nil || (storyIsOn && state.dueScene != nil) {
            notesAskWaits = true
            return
        }
        isAskingAboutNotes = true
        updateCover()
    }

    /// The answer on the notes card: Yes shows the system's prompt, Not now shows nothing more (spec section 5.2). Either
    /// way the card does not come back. News that waited under the card is told when the screen is uncovered: at once after
    /// Not now, and after the system's prompt is answered after Yes. The banner that opened the card is not shown again,
    /// since the card may have been up long enough for it to be wrong (a countdown, a build since finished).
    func answerNotesAsk(yes: Bool) {
        guard isAskingAboutNotes else { return }
        isAskingAboutNotes = false
        settings.set(true, forKey: Self.notesAskedKey)
        guard yes, let notes else {
            updateCover()
            return
        }
        awaitingSystemAnswer = true
        notes.askSystem { [weak self] in
            guard let self else { return }
            self.awaitingSystemAnswer = false
            self.updateCover()
        }
    }

    /// Whether the system has asked about notes yet, for the Settings sheet's notes row (phase 5 spec section 4.4, contract
    /// D19). With no note center there is nothing to ask, so the row only opens the Settings app.
    func notesStatus() async -> NotesStatus {
        guard let notes else { return .asked }
        return await withCheckedContinuation { continuation in
            notes.readStatus { continuation.resume(returning: $0) }
        }
    }

    /// "Turn on notes" in the Settings sheet (contract D19): shows the system's prompt, as a yes on the notes card does,
    /// and keeps the card from asking later. The prompt covers the screen, so news that comes meanwhile waits for it (and
    /// for the sheet under it). `answered` runs once the prompt is answered, so the row can read the status again. With no
    /// note center it does nothing.
    func turnOnNotes(then answered: @escaping @MainActor @Sendable () -> Void) {
        guard let notes else { return }
        settings.set(true, forKey: Self.notesAskedKey)
        awaitingSystemAnswer = true
        updateCover()
        notes.askSystem { [weak self] in
            guard let self else { return }
            self.awaitingSystemAnswer = false
            self.updateCover()
            answered()
        }
    }

    /// The notes to schedule when the app goes to the background (spec section 5.2): "Energy is full." when energy is on
    /// and below 100, at the game time it fills, then "<Building> is finished." for every build under way or waiting, at
    /// the moment it would finish, found by catching up a copy of the game one build end at a time. Each fires after its
    /// game-time gap from now. Read without changing the game.
    func plannedNotes() -> [PlannedNote] {
        let now = clock()
        var planned: [PlannedNote] = []
        if let full = state.energy?.secondsToFull(at: now) {
            planned.append(PlannedNote(id: "energy", text: "Energy is full.", after: full))
        }
        var copy = state
        copy.catchUp(now: now)
        // Each step finishes at least one build, so the loop always ends. The town has room for fewer than 20 buildings that
        // are not finished, so the cap only guards the loop and never drops a note.
        var steps = 0
        while let end = copy.nextBuildEnd, steps < 20 {
            steps += 1
            for id in copy.catchUp(now: end).finished {
                guard let kind = copy.town.building(id: id)?.kind else { continue }
                planned.append(PlannedNote(
                    id: "build-\(id)",
                    text: "\(Catalog.building(kind).name) is finished.",
                    after: end.timeIntervalSince(now)
                ))
            }
        }
        return planned
    }

    /// The app went to the background: the notes are scheduled, if the system allows them.
    func appWentToBackground() {
        notes?.scheduleIfAllowed(plannedNotes())
    }

    /// The app opened or came back to the front: notes left from the last time are removed, and the town catches up.
    func appBecameActive() {
        notes?.removeAll()
        catchUp()
    }

    // MARK: Shop

    /// Today's price of shop piece `item`, nil for a piece the shop does not sell.
    func price(of item: Item) -> Int? {
        state.price(of: item, now: clock(), calendar: calendar)
    }

    /// Buys shop piece `item` at today's price. It lands on the board in the empty cell nearest the middle.
    func buyPiece(_ item: Item) {
        if refusedWhileClockHolds() { return }
        defer { endAction() }
        let now = caughtUpNow()
        switch state.buyPiece(item, now: now, calendar: calendar) {
        case .bought:
            show(.townNews, "\(item.name) went to the board.")
            save()
        case .notEnoughCoins(let price):
            show(.notAllowed, "\(item.name) costs \(price) coins.")
        case .boardFull:
            show(.boardFull, "The board is full. Make room first.")
        case .notSold:
            break
        }
    }

    func buyRoad() {
        switch state.buyRoad() {
        case .bought: save()
        case .notEnoughCoins: show(.notAllowed, "A road tile costs \(Economy.roadPrice) coins.")
        }
    }

    /// Collects building `id`: coins into the total, bread baskets onto the board. False when nothing was waiting;
    /// true whenever the tap was used, so `tapTownTile` does not pick the building for moving.
    @discardableResult
    func collect(_ id: Int) -> Bool {
        // A full bubble starts earning again from the moment it is emptied: emptied at the held time, it would fill again
        // at once when the hold ends. The tap still counts as used.
        if refusedWhileClockHolds() { return true }
        defer { endAction() }
        return collect(id, now: caughtUpNow())
    }

    /// `collect(_:)` at a moment the town was already brought up to.
    private func collect(_ id: Int, now: Date) -> Bool {
        switch state.collect(from: id, now: now) {
        case .collected(let amount):
            flashCount += 1
            collectFlash = CollectFlash(id: flashCount, buildingID: id, amount: amount)
            emit([.coinsCollected(amount: amount, source: .building(id: id))])
            save()
            return true
        case .baskets(let placed, let left):
            let sent = placed.count == 1 ? "Bread basket went to the board." : "\(placed.count) bread baskets went to the board."
            show(.townNews, left > 0 ? "\(sent) The board is full." : sent)
            save()
            return true
        case .boardFull:
            show(.boardFull, "The board is full. Make room for the bread basket.")
            return true
        case .nothingToCollect, .noSuchBuilding:
            return false
        }
    }

    /// Puts the stored oven or Park bed at `index` on tile `c` (phase 3 spec section 5.2). A Park bed tapped onto a
    /// blueprint goes in as a part when that blueprint takes one, and is refused by one that does not ("The cottage does
    /// not use Park beds."); anywhere else it is placed as decor. The oven is always a building. False when the tile did
    /// not fit, so a tap keeps the pick for another try.
    @discardableResult
    private func putPiece(_ index: Int, at c: Coord, now: Date) -> Bool {
        if state.storage.indices.contains(index), Catalog.chain(state.storage[index].chain).townPieceKind == .decor,
           let target = state.town.building(at: c), target.buildState == .blueprint {
            let item = state.storage[index]
            if target.spec.needed(item) == 0 {
                show(.notAllowed, "The \(target.spec.nameInSentence) does not use \(item.name)s.")
            } else {
                putPart(index, now: now)
            }
            return true
        }
        return putProducer(index, at: c, now: now) != .doesNotFit
    }

    /// Puts the stored oven or Park bed at `index` on tile `c` as a building, saving when it goes. A Park bed's Charm can
    /// reach a town level; that news is the banner (a Park bed that reaches none shows no banner). A tile that does not
    /// fit shows the banner and changes nothing.
    @discardableResult
    private func putProducer(_ index: Int, at c: Coord, now: Date) -> PlaceProducerResult {
        let kind = state.storage.indices.contains(index) ? Catalog.producerBuilding(for: state.storage[index]) : nil
        let result = state.placeProducer(fromStorage: index, at: c, now: now)
        switch result {
        case .placed:
            save()
        case .decorPlaced(_, let news):
            save()
            recordLevels(news)
            emit(caughtUp: feelEvents(news))
            if let text = milestoneText(news) { tell(.townNews, text) }
        case .doesNotFit:
            let name = kind.map { Catalog.building($0).name } ?? "piece"
            show(.notAllowed, "The \(name) does not fit there.")
        case .noSuchPiece, .notAProducer:
            break
        }
        return result
    }

    /// Puts the stored part at `index` into the blueprint at `now`, a moment the town was already brought up to. Its banner
    /// follows what that catch-up showed (see `show`). With no banner of its own (a part that is not the last) the
    /// catch-up banner stays.
    private func putPart(_ index: Int, now: Date) {
        switch state.addPart(fromStorage: index, now: now) {
        case .allPartsIn(let id, let found):
            if found.finished.contains(id) {
                // The town's first cottage takes no time, so it is finished already.
                recordLevels(found.milestones)
                emit(caughtUp: feelEvents(found))
                if let text = newsText(found) { tell(.townNews, text) }
            } else if let spec = state.town.building(id: id)?.spec,
                      case .beingBuilt(let endsAt)? = state.town.building(id: id)?.buildState {
                show(.townNews, "The \(spec.nameInSentence) is being built. Ready in \(BuildTime.short(endsAt.timeIntervalSince(now))).")
                askAboutNotesIfDue()
            } else {
                let name = state.town.building(id: id)?.spec.nameInSentence ?? "building"
                show(.townNews, "All parts are in. The \(name) waits for a builder.")
                // A building that waits means another one is being built, so a timed build is under way.
                askAboutNotesIfDue()
            }
            save()
        case .added:
            save()
        case .notNeeded(let item):
            let name = state.town.blueprint?.spec.nameInSentence ?? "blueprint"
            show(.notAllowed, "The \(name) has all its \(item.name)s.")
        case .noBlueprint:
            show(.notAllowed, "Place a blueprint first. Tap Build.")
        case .noSuchPart:
            break
        }
    }

    // MARK: Gift

    /// True when the finished Town Hall has today's gift (phase 3 spec section 5.5), so it shows the gift bubble. Read from
    /// the clock without catching up, so drawing the town never changes the game.
    var giftIsReady: Bool {
        state.giftIsReady(now: clock(), calendar: calendar)
    }

    /// Collects the Town Hall's gift: 25 coins, and a bread basket on the board nearest the middle.
    func collectGift() {
        if refusedWhileClockHolds() { return }
        defer { endAction() }
        collectGift(now: caughtUpNow())
    }

    /// `collectGift()` at a moment the town was already brought up to. False when no gift was ready, so a tap on the Town
    /// Hall picks it for moving instead.
    @discardableResult
    private func collectGift(now: Date) -> Bool {
        switch state.collectGift(now: now, calendar: calendar) {
        case .collected:
            // The gift's coins rise over the Town Hall and go into the log like a cottage's (phase 5 spec section 4.1). A
            // gift is ready only with a finished Town Hall, so the id is always found.
            let hallID = state.town.buildings.first { $0.kind == .townhall && $0.isFinished }?.id
            if let hallID {
                flashCount += 1
                collectFlash = CollectFlash(id: flashCount, buildingID: hallID, amount: Economy.giftCoins)
            }
            emit([.coinsCollected(amount: Economy.giftCoins, source: .gift(buildingID: hallID))])
            show(.townNews, "Gift: \(Economy.giftCoins) coins and a bread basket.")
            save()
            return true
        case .boardFull:
            show(.boardFull, "The board is full. Make room for the gift.")
            return true
        case .notReady:
            return false
        }
    }

    private func moveBuilding(_ id: Int, to origin: Coord, now: Date) {
        switch state.moveBuilding(id, to: origin, now: now) {
        case .moved: save()
        case .doesNotFit: show(.notAllowed, "It does not fit there.")
        case .noSuchBuilding: break
        }
    }

    /// Shows a banner. While an action runs, the text the action's catch-up showed comes first, joined with a space, and is
    /// then used up: a finish or a milestone is told once, so a later banner of the action must not drop it, and a second
    /// banner must not repeat it. The kind is the banner's own, so a refusal stays `.notAllowed`. Good news behind the level
    /// card or a scene would time out unseen, so it waits with the other held news.
    private func show(_ kind: Notice.Kind, _ text: String) {
        let full = catchUpText.map { "\($0) \(text)" } ?? text
        catchUpText = nil
        if kind.isGoodNews, levelMoment != nil || playingScene != nil {
            heldNews = joinedOptional(heldNews, full)
            return
        }
        noticeCount += 1
        notice = Notice(id: noticeCount, kind: kind, text: full)
    }

    /// Tells news that an action found itself (the first cottage's instant finish, a Park bed's Charm): a banner now, or,
    /// while something covers the screen (the level card included), held with the other news until `updateCover` tells
    /// it as town news (phase 5 decision D4). Like `show`, it puts the text the action's catch-up showed first and uses
    /// it up, so the banner after the card reads as it would have with no card.
    private func tell(_ kind: Notice.Kind, _ text: String) {
        guard isCovered else {
            show(kind, text)
            return
        }
        let full = catchUpText.map { "\($0) \(text)" } ?? text
        catchUpText = nil
        heldNews = joinedOptional(heldNews, full)
    }

    /// Adds `events` to the feel log at once, in order, each with the next id, and drops the oldest past `feelLogSize`.
    /// The log is written once per call, so one action makes one change for the views to see. An action's own results
    /// come here directly.
    private func emit(_ events: [FeelEvent]) {
        guard !events.isEmpty else { return }
        var log = feels
        for event in events {
            feelCount += 1
            log.append(Feel(id: feelCount, event: event))
        }
        feels = Array(log.suffix(Self.feelLogSize))
    }

    /// Logs the feel events that town news brought (a catch-up, the first cottage's instant finish, a Park bed's Charm):
    /// at once, or, while something covers the screen, held in `heldFeels` until `updateCover` logs them with the held
    /// banner (phase 5 decision D3). An action's own results (coins collected, a merge) go straight to `emit(_:)`.
    private func emit(caughtUp events: [FeelEvent]) {
        if isCovered {
            heldFeels += events
        } else {
            emit(events)
        }
    }

    /// Tells what a move did. A merge goes into the feel log with the cell the piece came from and whether a drag brought
    /// it (phase 5 spec section 4.1), followed by any generator it let land; a top tier piece or a first discovery also
    /// gets a banner. The game is saved when anything moved.
    private func report(_ result: MoveResult, from: Coord, byDrag: Bool) {
        switch result {
        case .merged(let into, let item, let isNew):
            // A merge frees a cell, so a waiting generator may land. One notice carries both texts.
            let landed = landWaitingGenerators()
            emit([.merged(from: from, into: into, item: item, isNewDiscovery: isNew, byDrag: byDrag)]
                + Self.landedFeels(landed.landings))
            if item.isTopTier {
                show(.readyForTown, joined("\(item.name) is ready for the town.", landed.text))
            } else if isNew {
                show(.newPiece, joined("New piece: \(item.name)!", landed.text))
            } else if let arrived = landed.text {
                show(.townNews, arrived)
            }
        case .nothing, .moved, .swapped:
            break
        }
        if result != .nothing {
            save()
        }
    }

    private func save() {
        do {
            try FileManager.default.createDirectory(
                at: saveURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            let data = try JSONEncoder().encode(state)
            try data.write(to: saveURL, options: .atomic)
        } catch {
            show(.saveFailed, "Could not save the game.")
        }
    }
}
