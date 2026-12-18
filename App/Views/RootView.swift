import SwiftUI

/// The two screens, switched by the bar at the bottom (spec section 6).
struct RootView: View {
    let model: GameModel
    /// The game clock, read from the web when the app opens and when it comes back to the front (phase 4 spec section 3).
    let gameClock: GameClock
    /// The Sound effects, Music and Haptics switches (phase 5 spec section 4.4).
    let settings: FeelSettings
    /// The app's one sound player (phase 5 spec section 4.3).
    let sound: SoundPlayer
    /// Plays each new moment's sound and returns its haptic, once (phase 5 decision D2).
    let director: FeelDirector
    @Environment(\.scenePhase) private var scenePhase
    /// The tab on screen. The app always opens on the Board.
    @State private var tab: RootTab = .board
    /// The haptic to play next. Each one gets a new number, so the same haptic twice in a row still plays.
    @State private var haptic: HapticBeat?

    var body: some View {
        TabView(selection: $tab) {
            ContentView(model: model, sounds: sounds)
                .tabItem { Label(RootTab.board.title, systemImage: RootTab.board.systemImage) }
                .tag(RootTab.board)
            TownView(model: model, sounds: sounds)
                .tabItem { Label(RootTab.town.title, systemImage: RootTab.town.systemImage) }
                .tag(RootTab.town)
                // The pieces sent from the board since the town was last open (phase 5 decision D8). SwiftUI shows no
                // badge for 0.
                .badge(model.unseenSentCount)
        }
        // Opening the Town tab clears its badge.
        .onChange(of: tab) { _, shown in
            if shown == .town {
                model.townSeen()
            }
        }
        // While the notes card asks, the level card shows or a scene plays, VoiceOver cannot reach the screens or the tab bar
        // behind it.
        .accessibilityHidden(model.isAskingAboutNotes || model.levelMoment != nil || model.playingScene != nil)
        .tint(Palette.newGame)
        // The notes card covers both screens and the tab bar while it asks (phase 4 spec section 5.2).
        .overlay {
            if model.isAskingAboutNotes {
                NotesAskCard(model: model, sounds: sounds)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.2), value: model.isAskingAboutNotes)
        // The new town level card covers both screens and the tab bar until it is closed (phase 5 spec section 4.1). The
        // model never shows it and the notes card at the same time: each one counts as a cover for the other.
        .overlay { LevelMomentLayer(model: model) }
        // A story scene covers both screens and the tab bar (phase 5 spec section 5.2). The model shows one cover at a time.
        .overlay { SceneLayer(model: model, sounds: sounds) }
        // One announcement per notice, whichever screen is showing it. `initial` also reads out a banner set while the model
        // was made, before any view existed (builds that ended while the app was closed).
        .onChange(of: model.notice?.id, initial: true) {
            if let notice = model.notice {
                AccessibilityNotification.Announcement(notice.spokenText).post()
            }
        }
        // Tansy's tutorial line, read out when it changes and nothing covers the screen. Low priority: it waits for a notice
        // that is being read.
        .onChange(of: tutorialLine, initial: true) { _, line in
            guard let line else { return }
            var said = AttributedString(TutorialSlot.spoken(line))
            said.accessibilitySpeechAnnouncementPriority = .low
            AccessibilityNotification.Announcement(said).post()
        }
        // Sounds and haptics for new moments come from here only (phase 5 decision D2): both tabs stay alive, so a tab
        // would play them twice. `initial` also plays, once, what the model logged before any view existed (builds that
        // ended while the app was closed).
        .onChange(of: model.feels.last?.id, initial: true) {
            playHaptic(director.handle(model.feels))
        }
        // The new town level card's jingle and success haptic (phase 5 spec sections 4.2 and 4.3). `initial` covers a
        // card the launch catch-up already put up; a card held under a sheet sets no id until it shows.
        .onChange(of: model.levelMoment?.id, initial: true) { _, id in
            if id != nil {
                playHaptic(director.levelMomentShown())
            }
        }
        .sensoryFeedback(trigger: haptic) { _, beat in beat?.feedback }
        // Coming back to the front removes the notes, reports builds that ended meanwhile and reads the time from the web
        // again. Going to the background schedules the notes.
        .onChange(of: scenePhase) { _, phase in
            sounds.updateMusic(inFront: phase != .background)
            switch phase {
            case .active:
                model.appBecameActive()
                Task { await readWebTime() }
            case .background:
                gameClock.appWentToBackground()
                model.appWentToBackground()
            default:
                break
            }
        }
        // The Music switch starts or stops the loop at once (phase 5 spec section 4.4).
        .onChange(of: settings.music) {
            sounds.updateMusic(inFront: scenePhase != .background)
        }
        // Continue on the level card, a tap on it or the escape gesture closes it: one button sound (contract D12). A card
        // that gives way straight to the next one plays the level sound instead, from `FeelDirector`, and so does a moment
        // that waited behind it.
        .onChange(of: model.levelMoment?.id) { old, new in
            if old != nil, new == nil, !model.closeWasLoud {
                sounds.play(.button)
            }
        }
        // The first open does the same as coming back. Catching up twice finds nothing the second time, and the once a
        // minute limit stops a second web read when the scene also turns active.
        .task {
            sounds.updateMusic(inFront: scenePhase != .background)
            model.appBecameActive()
            // The screens are up, so the orders, the scenes and the tutorial may start (phase 5 spec section 5).
            model.beginStory()
            await readWebTime()
        }
        // The next order slides in one second after a delivery; another delivery meanwhile starts the second again.
        .task(id: model.deliveryCount) {
            guard model.ordersWait else { return }
            try? await Task.sleep(for: .seconds(GameModel.nextOrderSeconds))
            guard !Task.isCancelled else { return }
            model.nextOrder()
        }
        // Wakes at the next build end, counted in game time. A new end restarts the task. The loop covers a wake before the
        // end (game time stood still): it waits again. The wait is capped at a minute, because a web reading can move game
        // time forward without changing the end, and the build should not finish late on screen.
        .task(id: model.nextBuildEnd) {
            while let left = model.secondsToNextBuildEnd, !Task.isCancelled {
                let wait = min(max(0, left), 60) + 0.5
                try? await Task.sleep(for: .seconds(wait))
                guard !Task.isCancelled else { return }
                model.catchUp()
            }
        }
    }

    /// What Tansy says on the tab that shows, nil while something covers it.
    private var tutorialLine: String? {
        model.isScreenCovered ? nil : model.tutorialLine(onTownTab: tab == .town)
    }

    /// Plays `feedback` through the `sensoryFeedback` modifier, nil plays nothing (phase 5 spec section 4.2).
    private func playHaptic(_ feedback: SensoryFeedback?) {
        guard let feedback else { return }
        haptic = HapticBeat(number: (haptic?.number ?? 0) + 1, feedback: feedback)
    }

    /// The button and sheet sounds for the screens and cards: the app's one player with the Settings switches.
    private var sounds: ViewSounds {
        ViewSounds(player: sound, settings: settings)
    }

    /// Reads the time from the web (at most once a minute, silent on failure). When a reading came in, the town catches up
    /// to it, since game time may have moved.
    private func readWebTime() async {
        if await gameClock.checkWebTime() {
            model.catchUp()
        }
    }
}

/// One haptic for `sensoryFeedback` to play. The number counts up, so two equal haptics in a row are still two changes.
private struct HapticBeat: Equatable {
    /// Counts up with each haptic asked for.
    let number: Int
    /// The haptic to play.
    let feedback: SensoryFeedback
}

/// The two tabs of the bar at the bottom (spec section 6), so RootView knows which one is on screen: opening the Town
/// tab clears its badge (phase 5 decision D8).
enum RootTab: Hashable, CaseIterable {
    case board
    case town

    /// The tab's name under its icon.
    var title: String {
        switch self {
        case .board: "Board"
        case .town: "Town"
        }
    }

    /// The tab's SF Symbol.
    var systemImage: String {
        switch self {
        case .board: "square.grid.3x3.fill"
        case .town: "house.fill"
        }
    }
}
