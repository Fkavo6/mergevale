### Task 16: Settings sheet, press feel and sounds on buttons

**Files:**
- Create: `App/Feel/ViewSounds.swift`, `App/Feel/PressFeel.swift`, `App/Views/SettingsSheet.swift`
- Modify (line numbers are from today's files; Tasks 2 to 15 move some of them, so match the quoted text):
  - `App/Model/Notifications.swift`: 12-13 and 19-21 (the `NoteCenter` protocol), 62-70 (the end of `SystemNoteCenter`)
  - `App/Model/GameModel.swift`: insert before 604 (the doc comment of `plannedNotes()`)
  - `App/Views/ContentView.swift`: 3-5, 9-13, 26-41, 48-57
  - `App/Views/RootView.swift`: 12, 14, 23, 37-38, 49-54, 68 (Tasks 9, 13 and 14 edit this file before Task 16)
  - `App/Views/TownView.swift`: 6-8, 23, 32, 35-36, 58-61 (Task 12 edits this file before Task 16)
  - `App/Views/ShopSheet.swift`: 6-7, 136-145, 155-157
  - `App/Views/TownToolRow.swift`: 6-8, 34-35, 134-135
  - `App/Views/NotesAskCard.swift`: 6-7, 50-51, 63-66, 73-76
  - `App/Views/BoardHintPanel.swift`: 54-55
  - `App/Views/LevelUpCard.swift`: the Continue button's `.buttonStyle(.plain)` (Task 13's file)
  - `App/Views/Palette.swift`: 12
- Test:
  - Create `AppTests/ViewSoundsTests.swift`
  - Modify `AppTests/GameModelNotesTests.swift`: 1-3, 23-25, insert before 257
  - Modify `AppTests/ViewTextTests.swift`: insert before 184 (`// MARK: Drop point`)

Order: Steps 1 to 6 add `ViewSounds` and `PressFeel`; Steps 7 to 12 the notes status; Steps 13 to 17 the sheet; Steps 18 to 29 wire everything in one commit, so every commit compiles.

- [ ] **Step 1: Write the failing test for `ViewSounds` and `PressFeel`.** Create `AppTests/ViewSoundsTests.swift`:

```swift
import XCTest
@testable import Mergevale

/// The sounds the views play themselves and the press feel of the game's own buttons (phase 5 spec section 4.3): button
/// and sheet sounds play only while Sound effects is on, the music follows its switch and the app being in front, and a
/// pressed button shrinks a little unless Reduce Motion is on.
@MainActor
final class ViewSoundsTests: XCTestCase {
    /// Records what the views asked the player to do.
    private final class FakeSoundPlayer: SoundPlayer {
        var played: [SoundName] = []
        var music: [Bool] = []
        var hasMusic = false
        func play(_ sound: SoundName) { played.append(sound) }
        func setMusic(playing: Bool) { music.append(playing) }
    }

    private let player = FakeSoundPlayer()
    private let settings = FeelSettings(store: MemoryStore())

    private var sounds: ViewSounds { ViewSounds(player: player, settings: settings) }

    func testButtonAndSheetSoundsPlayWhileSoundEffectsIsOn() {
        sounds.play(.button)
        sounds.play(.sheetOpen)
        sounds.play(.sheetClose)
        XCTAssertEqual(player.played, [.button, .sheetOpen, .sheetClose])
    }

    func testNothingPlaysWhileSoundEffectsIsOff() {
        settings.soundEffects = false
        sounds.play(.button)
        XCTAssertEqual(player.played, [])
    }

    func testWithNoMusicLoopTheMusicIsNeverStartedOrStopped() {
        sounds.updateMusic(inFront: true)
        sounds.updateMusic(inFront: false)
        XCTAssertEqual(player.music, [])
    }

    func testTheMusicPlaysInFrontWithItsSwitchOnAndStopsOtherwise() {
        player.hasMusic = true
        sounds.updateMusic(inFront: true)
        sounds.updateMusic(inFront: false)
        settings.music = false
        sounds.updateMusic(inFront: true)
        XCTAssertEqual(player.music, [true, false, false])
    }

    func testTheMusicDoesNotFollowTheSoundEffectsSwitch() {
        player.hasMusic = true
        settings.soundEffects = false
        sounds.updateMusic(inFront: true)
        XCTAssertEqual(player.music, [true])
    }

    func testAPressedButtonShrinksTo96PercentUnlessReduceMotionIsOn() {
        XCTAssertEqual(PressFeel.scale(pressed: true, reduceMotion: false), 0.96)
        XCTAssertEqual(PressFeel.scale(pressed: true, reduceMotion: true), 1)
        XCTAssertEqual(PressFeel.scale(pressed: false, reduceMotion: false), 1)
        XCTAssertEqual(PressFeel.scale(pressed: false, reduceMotion: true), 1)
    }
}
```

- [ ] **Step 2: Run it and see it fail.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/ViewSoundsTests 2>&1 | tail -30
```

Expected: the test build fails with `ViewSoundsTests.swift:21:25: error: cannot find type 'ViewSounds' in scope` (and the same for `PressFeel`), ending in `** TEST FAILED **`.

- [ ] **Step 3: Create `App/Feel/ViewSounds.swift`.**

```swift
import Foundation

/// The sounds the views play themselves (phase 5 spec section 4.3): button taps, and sheets and menus opening and
/// closing. The game's moments (a merge, coins, a finished building) play from `RootView` through `FeelDirector`
/// instead. Both use the app's one player, and both stay quiet while the Sound effects switch is off. It also starts and
/// stops the music loop, which has its own switch.
@MainActor
struct ViewSounds {
    /// The app's one player, shared with `FeelDirector`.
    let player: SoundPlayer
    /// The Settings switches.
    let settings: FeelSettings

    /// Plays `name` while the Sound effects switch is on; does nothing while it is off.
    func play(_ name: SoundName) {
        guard settings.soundEffects else { return }
        player.play(name)
    }

    /// Plays the music loop while the app is in front (`inFront`) and the Music switch is on, and stops it otherwise
    /// (phase 5 spec section 4.3). With no loop in the app (5A, contract D10) it does nothing at all, so the audio
    /// session is never set up for music that does not exist.
    func updateMusic(inFront: Bool) {
        guard player.hasMusic else { return }
        player.setMusic(playing: inFront && settings.music)
    }
}
```

- [ ] **Step 4: Create `App/Feel/PressFeel.swift`.**

```swift
import SwiftUI

/// The press feel of the game's own buttons (phase 5 spec section 4.3, contract D12): the button shrinks to 96 percent
/// while a finger is on it and springs back when it lifts. With Reduce Motion it stays still. The label is otherwise
/// drawn as it is, like the plain style. No sound plays here: a press dragged off the button and let go does not tap
/// it, so each action plays its own sound.
struct PressFeel: ButtonStyle {
    /// How far a pressed button shrinks.
    static let pressedScale: CGFloat = 0.96

    /// The button's scale: `pressedScale` while pressed, full size otherwise and always with Reduce Motion.
    static func scale(pressed: Bool, reduceMotion: Bool) -> CGFloat {
        pressed && !reduceMotion ? pressedScale : 1
    }

    func makeBody(configuration: Configuration) -> some View {
        PressFeelLabel(configuration: configuration)
    }
}

/// The pressed button's label, a view of its own so it can read Reduce Motion from the environment.
private struct PressFeelLabel: View {
    let configuration: ButtonStyleConfiguration
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        configuration.label
            .scaleEffect(PressFeel.scale(pressed: configuration.isPressed, reduceMotion: reduceMotion))
            .animation(reduceMotion ? nil : .spring(duration: 0.2, bounce: 0.4), value: configuration.isPressed)
    }
}
```

- [ ] **Step 5: Run it and see it pass.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/ViewSoundsTests 2>&1 | tail -30
```

Expected: `Executed 6 tests, with 0 failures` and `** TEST SUCCEEDED **`.

- [ ] **Step 6: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Feel/ViewSounds.swift App/Feel/PressFeel.swift AppTests/ViewSoundsTests.swift
git commit -m "App: button and sheet sounds behind the Sound effects switch, and the press feel" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

- [ ] **Step 7: Write the failing tests for the notes row.** In `AppTests/GameModelNotesTests.swift`, three edits.

Imports (lines 1-3), before:

```swift
import MergevaleCore
import XCTest
@testable import Mergevale
```

after:

```swift
import MergevaleCore
import UserNotifications
import XCTest
@testable import Mergevale
```

The end of `FakeNotes` (lines 23-25), before:

```swift
        func scheduleIfAllowed(_ notes: [PlannedNote]) { scheduled.append(notes) }
        func removeAll() { removals += 1 }
    }
```

after:

```swift
        func scheduleIfAllowed(_ notes: [PlannedNote]) { scheduled.append(notes) }
        func removeAll() { removals += 1 }
        /// What `readStatus` answers, a moment later on the main actor as the system does.
        var status: NotesStatus = .asked
        func readStatus(then: @escaping @MainActor @Sendable (NotesStatus) -> Void) {
            let status = self.status
            Task { @MainActor in then(status) }
        }
    }
    /// Set by a callback the model calls on the main actor.
    @MainActor private final class Flag {
        var isSet = false
    }
```

Before `    func testTheCardAsksInTheSpecsWords() {` (line 257), insert:

```swift
    // MARK: The Settings row (phase 5 spec section 4.4, contract D19)

    func testTheSettingsRowReadsWhetherTheSystemWasEverAsked() async throws {
        let model = try makeModel(gameWithFirstCottage())
        notes.status = .neverAsked
        let before = await model.notesStatus()
        XCTAssertEqual(before, .neverAsked)
        notes.status = .asked
        let after = await model.notesStatus()
        XCTAssertEqual(after, .asked)
    }

    func testWithoutANoteCenterTheSettingsRowOnlyOpensTheSettingsApp() async throws {
        try JSONEncoder().encode(gameWithFirstCottage()).write(to: saveURL)
        let clock = self.clock
        let model = GameModel(saveURL: saveURL, clock: { clock.now })
        let status = await model.notesStatus()
        XCTAssertEqual(status, .asked)
        model.turnOnNotes {}
        XCTAssertNil(askedFlag, "nothing is asked and nothing is kept")
    }

    func testOnlyANotDeterminedAnswerCountsAsNeverAsked() {
        XCTAssertEqual(SystemNoteCenter.status(for: .notDetermined), .neverAsked)
        XCTAssertEqual(SystemNoteCenter.status(for: .denied), .asked)
        XCTAssertEqual(SystemNoteCenter.status(for: .authorized), .asked)
        XCTAssertEqual(SystemNoteCenter.status(for: .provisional), .asked)
    }

    func testTurnOnNotesShowsTheSystemPromptAndTheCardNeverAsksAfter() throws {
        let model = try makeModel(game(energy: 0, countedSecondsAgo: 28))
        model.turnOnNotes {}
        XCTAssertEqual(notes.systemAsks, 1)
        XCTAssertEqual(askedFlag, true)
        notes.answerSystem?()
        model.tapCell(GameState.toolShedStart)
        XCTAssertEqual(model.notice?.text, "Out of energy. 1 more in 1 min 32 s.")
        XCTAssertFalse(model.isAskingAboutNotes, "the card does not ask after the system has")
    }

    func testNewsWaitsForTheSystemPromptFromSettingsAndThenForTheSheet() throws {
        var g = game(energy: 50)
        let id = addBlueprint(.cottage, at: Coord(4, 6), partsIn: 4, to: &g)
        if let i = g.town.buildings.firstIndex(where: { $0.id == id }) {
            g.town.buildings[i].buildEndsAt = clock.now.addingTimeInterval(30)
        }
        let model = try makeModel(g)
        let answered = Flag()
        model.setCovered(true)
        model.turnOnNotes { answered.isSet = true }
        clock.now = clock.now.addingTimeInterval(31)
        model.catchUp()
        XCTAssertNotEqual(model.notice?.text, "Cottage finished!", "the system prompt covers the screen")
        notes.answerSystem?()
        XCTAssertTrue(answered.isSet, "the row hears when the prompt is answered")
        XCTAssertNotEqual(model.notice?.text, "Cottage finished!", "the Settings sheet still covers the screen")
        model.setCovered(false)
        XCTAssertEqual(model.notice?.text, "Cottage finished!")
    }

```

- [ ] **Step 8: Run them and see them fail.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/GameModelNotesTests 2>&1 | tail -30
```

Expected: the test build fails with `GameModelNotesTests.swift:27:21: error: cannot find type 'NotesStatus' in scope`, ending in `** TEST FAILED **`.

- [ ] **Step 9: Add the status read to `App/Model/Notifications.swift`.** Three edits.

Before (lines 12-13):

```swift
/// Local notes (phase 4 spec section 5.2) behind a protocol, so tests use a fake.
protocol NoteCenter: AnyObject {
```

after:

```swift
/// Whether the system has shown its own prompt about notes yet, for the Settings sheet's notes row (phase 5 spec section
/// 4.4, contract D19).
enum NotesStatus: Equatable, Sendable {
    /// Never asked: the row says "Turn on notes" and shows the system's prompt.
    case neverAsked
    /// Asked before, whatever the answer: the row opens Mergevale's page in the Settings app, where the answer can change.
    case asked
}

/// Local notes (phase 4 spec section 5.2) behind a protocol, so tests use a fake.
protocol NoteCenter: AnyObject {
```

In the same protocol (lines 19-21), before:

```swift
    /// Removes every scheduled note and every note already shown.
    func removeAll()
}
```

after:

```swift
    /// Removes every scheduled note and every note already shown.
    func removeAll()
    /// Reads whether the system has asked about notes yet, then calls `then` on the main actor with the answer.
    func readStatus(then: @escaping @MainActor @Sendable (NotesStatus) -> Void)
}
```

The end of `SystemNoteCenter` (lines 62-70), before:

```swift
    func removeAll() {
        let center = self.center
        round.withLock { count in
            count += 1
            center.removeAllPendingNotificationRequests()
            center.removeAllDeliveredNotifications()
        }
    }
}
```

after:

```swift
    func removeAll() {
        let center = self.center
        round.withLock { count in
            count += 1
            center.removeAllPendingNotificationRequests()
            center.removeAllDeliveredNotifications()
        }
    }

    func readStatus(then: @escaping @MainActor @Sendable (NotesStatus) -> Void) {
        center.getNotificationSettings { settings in
            let status = Self.status(for: settings.authorizationStatus)
            Task { @MainActor in then(status) }
        }
    }

    /// The row's status for the system's answer: never asked only while it is not determined.
    static func status(for authorization: UNAuthorizationStatus) -> NotesStatus {
        authorization == .notDetermined ? .neverAsked : .asked
    }
}
```

- [ ] **Step 10: Add the two model methods to `App/Model/GameModel.swift`.** Before the line `    /// The notes to schedule when the app goes to the background (spec section 5.2): "Energy is full." when energy is on` (about line 781 once Tasks 2 to 15 are in, right after `answerNotesAsk(yes:)`), insert:

```swift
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

```

- [ ] **Step 11: Run them and see them pass.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/GameModelNotesTests 2>&1 | tail -30
```

Expected: `with 0 failures` and `** TEST SUCCEEDED **` (20 tests: 14 before, 1 from Task 4, plus these 5).

- [ ] **Step 12: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Model/Notifications.swift App/Model/GameModel.swift AppTests/GameModelNotesTests.swift
git commit -m "App: the notes status read and Turn on notes for the Settings sheet" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

- [ ] **Step 13: Write the failing tests for the sheet's words.** In `AppTests/ViewTextTests.swift`, before `    // MARK: Drop point` (line 184), insert:

```swift
    // MARK: Settings

    func testTheSettingsSheetUsesTheseWords() {
        XCTAssertEqual(SettingsSheet.title, "Settings")
        XCTAssertEqual(SettingsSheet.soundEffects, "Sound effects")
        XCTAssertEqual(SettingsSheet.music, "Music")
        XCTAssertEqual(SettingsSheet.haptics, "Haptics")
        XCTAssertEqual(SettingsSheet.close, "Close")
    }

    func testStartOverInSettingsAsksTheSameQuestionAsTheOldNewGameButton() {
        XCTAssertEqual(SettingsSheet.startOver, "Start over")
        XCTAssertEqual(SettingsSheet.startOverQuestion, "Start over?")
        XCTAssertEqual(SettingsSheet.startOverMessage, "This clears the board, the town, storage and coins.")
        XCTAssertEqual(SettingsSheet.cancel, "Cancel")
    }

    func testTheNotesRowTurnsNotesOnUntilTheSystemHasAskedThenOpensTheSettingsApp() {
        XCTAssertEqual(SettingsSheet.notesRowTitle(.neverAsked), "Turn on notes")
        XCTAssertEqual(SettingsSheet.notesRowHint(.neverAsked), "Asks whether Mergevale may send notes")
        XCTAssertEqual(SettingsSheet.notesRowTitle(.asked), "Notification settings")
        XCTAssertEqual(SettingsSheet.notesRowHint(.asked), "Opens Mergevale in the Settings app")
    }

```

- [ ] **Step 14: Run them and see them fail.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/ViewTextTests 2>&1 | tail -30
```

Expected: the test build fails with `error: cannot find 'SettingsSheet' in scope`, ending in `** TEST FAILED **`.

- [ ] **Step 15: Create `App/Views/SettingsSheet.swift`.**

```swift
import SwiftUI

/// The Settings sheet (phase 5 spec section 4.4), opened by the gear in the board header: switches for Sound effects,
/// Music and Haptics, a row for notes, and Start over, which moved here from the header so the gear could take its
/// place (contract D7). The switches are kept in the phone's settings through `FeelSettings`, not in the save, so Start
/// over keeps them. The Music switch shows only once a music loop is in the app (contract D10). Like the Shop, the
/// title and Close stay put while the rows scroll.
struct SettingsSheet: View {
    let model: GameModel
    /// The player and the switches. The rows play the button sound through it.
    let sounds: ViewSounds
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    /// What the notes row offers, read from the system each time the sheet opens. Until the answer comes the row opens
    /// the Settings app.
    @State private var notesStatus: NotesStatus = .asked
    /// True while the Start over question is open. It does not call `setCovered`: the sheet already covers the screen,
    /// and that is one switch, so the question closing would uncover the open sheet (contract D17).
    @State private var confirmingStartOver = false

    static let title = "Settings"
    static let soundEffects = "Sound effects"
    static let music = "Music"
    static let haptics = "Haptics"
    static let close = "Close"
    static let startOver = "Start over"
    static let startOverQuestion = "Start over?"
    static let startOverMessage = "This clears the board, the town, storage and coins."
    static let cancel = "Cancel"

    /// The notes row's words: "Turn on notes" while the system has never asked, "Notification settings" after.
    static func notesRowTitle(_ status: NotesStatus) -> String {
        switch status {
        case .neverAsked: return "Turn on notes"
        case .asked: return "Notification settings"
        }
    }

    /// What VoiceOver adds after the notes row's words: what a tap on it does.
    static func notesRowHint(_ status: NotesStatus) -> String {
        switch status {
        case .neverAsked: return "Asks whether Mergevale may send notes"
        case .asked: return "Opens Mergevale in the Settings app"
        }
    }

    var body: some View {
        @Bindable var settings = sounds.settings
        VStack(alignment: .leading, spacing: 0) {
            header
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 8)
            ScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    switchRow(Self.soundEffects, isOn: $settings.soundEffects)
                    if sounds.player.hasMusic {
                        switchRow(Self.music, isOn: $settings.music)
                    }
                    switchRow(Self.haptics, isOn: $settings.haptics)
                    Divider()
                        .padding(.vertical, 8)
                    notesRow
                    startOverRow
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
        }
        .background(Palette.paper)
        .tint(Palette.newGame)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        // On the sheet's own view: a question on the board's view would not show over the sheet.
        .confirmationDialog(Self.startOverQuestion, isPresented: $confirmingStartOver, titleVisibility: .visible) {
            Button(Self.startOver, role: .destructive) {
                model.newGame()
                dismiss()
            }
            Button(Self.cancel, role: .cancel) {}
        } message: {
            Text(Self.startOverMessage)
        }
        .task {
            notesStatus = await model.notesStatus()
        }
    }

    private var header: some View {
        HStack {
            Text(Self.title)
                .font(Typeface.scaled(Typeface.extraBold, size: 28, relativeTo: .title))
                .foregroundStyle(Palette.ink)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Button(Self.close) { dismiss() }
                .font(Typeface.scaled(Typeface.bold, size: 16, relativeTo: .callout))
                .foregroundStyle(Palette.newGame)
                .frame(minWidth: 44, minHeight: 44)
        }
    }

    /// One switch with its name. The whole row is at least 44 points tall.
    private func switchRow(_ title: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            Text(title)
                .font(Typeface.scaled(Typeface.bold, size: 17, relativeTo: .headline))
                .foregroundStyle(Palette.ink)
        }
        .frame(minHeight: 44)
    }

    /// "Turn on notes" shows the system's prompt and reads the status again once it is answered; "Notification
    /// settings" opens Mergevale's page in the Settings app.
    private var notesRow: some View {
        Button {
            sounds.play(.button)
            switch notesStatus {
            case .neverAsked:
                Task {
                    await withCheckedContinuation { continuation in
                        model.turnOnNotes { continuation.resume() }
                    }
                    notesStatus = await model.notesStatus()
                }
            case .asked:
                if let url = URL(string: UIApplication.openNotificationSettingsURLString) {
                    openURL(url)
                }
            }
        } label: {
            rowLabel(Self.notesRowTitle(notesStatus), systemImage: notesStatus == .neverAsked ? "bell.fill" : "arrow.up.forward.app")
        }
        .buttonStyle(PressFeel())
        .accessibilityHint(Self.notesRowHint(notesStatus))
    }

    /// Start over asks first, with the same question the board header asked before 5A.
    private var startOverRow: some View {
        Button(role: .destructive) {
            sounds.play(.button)
            confirmingStartOver = true
        } label: {
            rowLabel(Self.startOver, systemImage: "arrow.counterclockwise")
        }
        .buttonStyle(PressFeel())
        .accessibilityHint("Asks before starting over")
    }

    /// A tappable row: its words and an icon at the end, at least 44 points tall, tappable across its whole width.
    private func rowLabel(_ title: String, systemImage: String) -> some View {
        HStack {
            Text(title)
                .font(Typeface.scaled(Typeface.bold, size: 17, relativeTo: .headline))
                .foregroundStyle(Palette.newGame)
            Spacer(minLength: 8)
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(Palette.newGame)
                .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity, minHeight: 44)
        .contentShape(Rectangle())
    }
}
```

The rows' text uses `Palette.newGame` on `Palette.paper`, the pair the Shop's Close button already uses (about 7.3 to 1), so no new color and no new contrast test.

- [ ] **Step 16: Run them and see them pass.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodegen generate
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/ViewTextTests 2>&1 | tail -30
```

Expected: `with 0 failures` and `** TEST SUCCEEDED **` (30 tests: 20 before 5A, 4 from Task 12, 2 from Task 13, 1 from Task 14, plus these 3).

- [ ] **Step 17: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Views/SettingsSheet.swift AppTests/ViewTextTests.swift
git commit -m "App: the Settings sheet with the feel switches, the notes row and Start over" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

- [ ] **Step 18: Check the names Task 9 gave `RootView`.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && grep -nE "let (settings: FeelSettings|sound: SoundPlayer)" App/Views/RootView.swift
```

Expected: two lines, one for each property. If Task 9 used other names, use them in the `sounds` property of Step 20 and nowhere else.

- [ ] **Step 19: The gear and the Settings sheet in `App/Views/ContentView.swift`.** Four edits.

Before (lines 3-5):

```swift
struct ContentView: View {
    let model: GameModel
    @State private var confirmingNewGame = false
```

after:

```swift
struct ContentView: View {
    let model: GameModel
    /// The button and sheet sounds (phase 5 spec section 4.3).
    let sounds: ViewSounds
    /// True while the Settings sheet is open (phase 5 spec section 4.4).
    @State private var showingSettings = false
```

Before (lines 9-13):

```swift
            // The title and the counts stop growing at the largest standard text size and the New game icon never
            // grows, so the header never takes the board's room at the accessibility sizes. The hint below grows one
            // size further (see BoardHintPanel).
            // Only the title gives way: the energy count and the coins keep their full width, so they always show whole,
            // and the title shrinks to half size when the row is tight. New game is an icon to leave the room.
```

after:

```swift
            // The title and the counts stop growing at the largest standard text size and the Settings gear never
            // grows, so the header never takes the board's room at the accessibility sizes. The hint below grows one
            // size further (see BoardHintPanel).
            // Only the title gives way: the energy count and the coins keep their full width, so they always show whole,
            // and the title shrinks to half size when the row is tight. The gear took New game's 44 point slot, so the
            // row is as wide as before (contract D7); Start over is in the Settings sheet now.
```

Before (lines 26-41):

```swift
                Button {
                    confirmingNewGame = true
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(Palette.newGame)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("New game")
                .accessibilityHint("Asks before starting over")
                // The icon does not grow with the text size, so a long press shows its name large.
                .accessibilityShowsLargeContentViewer {
                    Label("New game", systemImage: "arrow.counterclockwise")
                }
```

after:

```swift
                Button {
                    showingSettings = true
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(Palette.newGame)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressFeel())
                .accessibilityLabel(SettingsSheet.title)
                .accessibilityHint("Sound, haptics, notes and Start over")
                // The icon does not grow with the text size, so a long press shows its name large.
                .accessibilityShowsLargeContentViewer {
                    Label(SettingsSheet.title, systemImage: "gearshape.fill")
                }
```

Before (lines 48-57):

```swift
        .confirmationDialog("Start over?", isPresented: $confirmingNewGame, titleVisibility: .visible) {
            Button("Start over", role: .destructive) {
                model.newGame()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This clears the board, the town, storage and coins.")
        }
        // Catch-up news that comes while the question is open waits for it to close.
        .onChange(of: confirmingNewGame) { _, open in model.setCovered(open) }
```

after:

```swift
        .sheet(isPresented: $showingSettings) {
            SettingsSheet(model: model, sounds: sounds)
                .presentationDetents([.medium, .large])
        }
        // Catch-up news that comes while Settings is open waits for it to close. Opening and closing each play their
        // sound; the gear itself plays none, so one tap is one sound (contract D12).
        .onChange(of: showingSettings) { _, open in
            model.setCovered(open)
            sounds.play(open ? .sheetOpen : .sheetClose)
        }
```

- [ ] **Step 20: Sounds and music in `App/Views/RootView.swift`.** Six edits; match the quoted text (Tasks 9, 13 and 14 added lines around it, such as `.tag` and `.badge` after the two screens; leave those as they are).

1. `            ContentView(model: model)` becomes `            ContentView(model: model, sounds: sounds)`.
2. `            TownView(model: model)` becomes `            TownView(model: model, sounds: sounds)`.
3. `                NotesAskCard(model: model)` becomes `                NotesAskCard(model: model, sounds: sounds)`.
4. Before:

```swift
        .onChange(of: scenePhase) { _, phase in
            switch phase {
```

after:

```swift
        .onChange(of: scenePhase) { _, phase in
            sounds.updateMusic(inFront: phase != .background)
            switch phase {
```

5. Before:

```swift
        // The first open does the same as coming back. Catching up twice finds nothing the second time, and the once a
        // minute limit stops a second web read when the scene also turns active.
        .task {
            model.appBecameActive()
```

after:

```swift
        // The Music switch starts or stops the loop at once (phase 5 spec section 4.4).
        .onChange(of: settings.music) {
            sounds.updateMusic(inFront: scenePhase != .background)
        }
        // Continue on the level card, a tap on it or the escape gesture closes it: one button sound (contract D12). A card
        // that gives way straight to the next one plays the level sound instead, from `FeelDirector`.
        .onChange(of: model.levelMoment?.id) { old, new in
            if old != nil, new == nil {
                sounds.play(.button)
            }
        }
        // The first open does the same as coming back. Catching up twice finds nothing the second time, and the once a
        // minute limit stops a second web read when the scene also turns active.
        .task {
            sounds.updateMusic(inFront: scenePhase != .background)
            model.appBecameActive()
```

6. Before:

```swift
    /// Reads the time from the web (at most once a minute, silent on failure). When a reading came in, the town catches up
```

after:

```swift
    /// The button and sheet sounds for the screens and cards: the app's one player with the Settings switches.
    private var sounds: ViewSounds {
        ViewSounds(player: sound, settings: settings)
    }

    /// Reads the time from the web (at most once a minute, silent on failure). When a reading came in, the town catches up
```

Music plays in the foreground and through `.inactive` (Control Center, an alert) and stops in the background. With no loop bundled (D10), `updateMusic` returns at once, so nothing touches the audio session (D15).

- [ ] **Step 21: Shop sounds in `App/Views/TownView.swift`.** Five edits.

Before (lines 6-8):

```swift
struct TownView: View {
    let model: GameModel
    @State private var showingShop = false
```

after:

```swift
struct TownView: View {
    let model: GameModel
    /// The button and sheet sounds (phase 5 spec section 4.3).
    let sounds: ViewSounds
    @State private var showingShop = false
```

`            TownToolRow(model: model)` becomes `            TownToolRow(model: model, sounds: sounds)`.

`            ShopSheet(model: model)` becomes `            ShopSheet(model: model, sounds: sounds)`.

Before (lines 35-36):

```swift
        // Catch-up news that comes while the Shop covers the town waits for it to close.
        .onChange(of: showingShop) { _, open in model.setCovered(open) }
```

after:

```swift
        // Catch-up news that comes while the Shop covers the town waits for it to close. Opening and closing each play
        // their sound; the Shop button itself plays none, so one tap is one sound (contract D12).
        .onChange(of: showingShop) { _, open in
            model.setCovered(open)
            sounds.play(open ? .sheetOpen : .sheetClose)
        }
```

Before (lines 58-61, the Shop button):

```swift
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
```

after:

```swift
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressFeel())
```

- [ ] **Step 22: The buy sound in `App/Views/ShopSheet.swift`.** Three edits.

Before (lines 6-7):

```swift
struct ShopSheet: View {
    let model: GameModel
```

after:

```swift
struct ShopSheet: View {
    let model: GameModel
    /// The button sound for every buy (phase 5 spec section 4.3).
    let sounds: ViewSounds
```

Before (lines 136-145):

```swift
    /// The gold button. Off and dimmed when `enabled` is false. `label` is what VoiceOver reads when the words on the
    /// button alone do not say what it buys.
    private func buyButton(
        _ title: String,
        enabled: Bool,
        label: String? = nil,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
```

after:

```swift
    /// The gold button. Off and dimmed when `enabled` is false. `label` is what VoiceOver reads when the words on the
    /// button alone do not say what it buys. Every buy plays the button sound and nothing else (contract D12); an off
    /// button cannot be tapped, so it stays silent.
    private func buyButton(
        _ title: String,
        enabled: Bool,
        label: String? = nil,
        action: @escaping () -> Void
    ) -> some View {
        Button {
            sounds.play(.button)
            action()
        } label: {
            Text(title)
```

Before (lines 155-157):

```swift
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.5)
```

after:

```swift
        .buttonStyle(PressFeel())
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.5)
```

- [ ] **Step 23: Build menu sounds in `App/Views/TownToolRow.swift`.** Three edits.

Before (lines 6-8):

```swift
struct TownToolRow: View {
    let model: GameModel
    @State private var choosingBuilding = false
```

after:

```swift
struct TownToolRow: View {
    let model: GameModel
    /// The menu sounds (phase 5 spec section 4.3).
    let sounds: ViewSounds
    @State private var choosingBuilding = false
```

Before (lines 34-35):

```swift
        // Catch-up news that comes while the Build menu is open waits for it to close.
        .onChange(of: choosingBuilding) { _, open in model.setCovered(open) }
```

after:

```swift
        // Catch-up news that comes while the Build menu is open waits for it to close. Opening and closing each play their
        // sound; Build and the menu's buttons play none of their own, so one tap is one sound (contract D12).
        .onChange(of: choosingBuilding) { _, open in
            model.setCovered(open)
            sounds.play(open ? .sheetOpen : .sheetClose)
        }
```

Before (lines 134-135, in `toolButton`):

```swift
        .buttonStyle(.plain)
        .disabled(!enabled)
```

after:

```swift
        .buttonStyle(PressFeel())
        .disabled(!enabled)
```

- [ ] **Step 24: Yes and Not now in `App/Views/NotesAskCard.swift`.** Four edits.

Before (lines 6-7):

```swift
struct NotesAskCard: View {
    let model: GameModel
```

after:

```swift
struct NotesAskCard: View {
    let model: GameModel
    /// The button sound for Yes and Not now (phase 5 spec section 4.3).
    let sounds: ViewSounds
```

Before (lines 50-51):

```swift
            Button {
                model.answerNotesAsk(yes: true)
```

after:

```swift
            Button {
                sounds.play(.button)
                model.answerNotesAsk(yes: true)
```

Before (lines 63-66):

```swift
            }
            .buttonStyle(.plain)
            Button {
                model.answerNotesAsk(yes: false)
```

after:

```swift
            }
            .buttonStyle(PressFeel())
            Button {
                sounds.play(.button)
                model.answerNotesAsk(yes: false)
```

Before (lines 73-76):

```swift
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
```

after:

```swift
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressFeel())
        }
```

- [ ] **Step 25: The press feel on Send to town and Continue, and the Palette comment.**

`App/Views/BoardHintPanel.swift`, before (lines 54-55):

```swift
            .buttonStyle(.plain)
            .layoutPriority(1)
```

after:

```swift
            // Its sound is the send to town sound from the feel log (Task 7), so the button plays none (contract D12).
            .buttonStyle(PressFeel())
            .layoutPriority(1)
```

`App/Views/LevelUpCard.swift` (Task 13): check, then swap the Continue button's style.

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && grep -c "buttonStyle(.plain)" App/Views/LevelUpCard.swift
```

Expected: `1`. Then:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && sed -i '' 's/\.buttonStyle(\.plain)/.buttonStyle(PressFeel())/' App/Views/LevelUpCard.swift && grep -n "buttonStyle" App/Views/LevelUpCard.swift
```

Expected: one line, `.buttonStyle(PressFeel())`.

`App/Views/Palette.swift`, line 12, `    /// The "New game" button icon.` becomes `    /// The Settings gear, the text buttons (Shop, Close, the Settings rows) and the tab bar's tint.`

- [ ] **Step 26: Build and run the whole app suite.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test 2>&1 | tail -30
```

Expected: `** TEST SUCCEEDED **` and `with 0 failures`. `BoardHintPanelTests` still builds `BoardHintPanel(model:)` unchanged, since the panel takes no sounds.

- [ ] **Step 27: Check nothing of the old New game button is left and each cover sounds.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && grep -rn "confirmingNewGame\|\"New game\"" App/ ; grep -rn "setCovered(open)" App/Views/ ; grep -rn "sheetOpen" App/Views/
```

Expected: no line for the first grep; three `setCovered(open)` lines (ContentView, TownView, TownToolRow), each next to a `sounds.play(open ? .sheetOpen : .sheetClose)` line in the third grep. SettingsSheet has no `setCovered` (D17).

- [ ] **Step 28: Manual check on the spare simulator.** While this plan was written, `simctl launch` on E4EC7AA6 (with the Simulator app closed) logged "Scene client is invalid" and the app quit within seconds; an unmodified 4B build did the same, so it is not this task's code, but the cause was not found. Opening the Simulator app first (below) is a guess at the fix. If a launch still quits within seconds, drive these checks with a throwaway UI test under `xcodebuild` as in 4A and 4B (never committed), which ran normally that day. The sheet was typechecked and unit tested but never seen on screen.

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' -derivedDataPath build/dd-5a build 2>&1 | tail -3
open -a Simulator --args -CurrentDeviceUDID E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED
xcrun simctl uninstall E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale
xcrun simctl install E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/dd-5a/Build/Products/Debug-iphonesimulator/Mergevale.app
xcrun simctl launch E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale
```

Expected: `** BUILD SUCCEEDED **`, then a process id from the launch. Look at, by hand or with a throwaway UI test as in 4A and 4B (never committed), saving screenshots with `xcrun simctl io E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED screenshot /Users/flynnkavanaugh/Documents/GitHub/mergevale/build/5a-shots/task16-<n>.png` (make the folder first with `mkdir -p`):
  - The board header: title, coins and the gear where the round arrow was, at the same 44 points, so the row looks as before apart from the icon. The gear shrinks a little while pressed.
  - Tap the gear: a half height sheet with "Settings" and Close, the Sound effects and Haptics switches (no Music switch), a line, "Turn on notes" with a bell (a fresh install has never been asked), and "Start over". Drag it up: it goes to full height.
  - "Turn on notes": the system's notes prompt shows over the sheet. Answer Don't Allow: the row now reads "Notification settings". Tap it: the Settings app opens on Mergevale's page. Record whether that page shows a Notifications row (the code map's open question).
  - Back in the game, "Start over": the question "Start over?" with "This clears the board, the town, storage and coins." over the sheet. Cancel: the question goes and the sheet stays. Start over again, then confirm: the sheet closes and the board is a new game.
  - Close and a swipe down both close the sheet.
  - Turn Sound effects off, then `xcrun simctl terminate E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED com.dunewaterstudio.mergevale` and launch again: the switch is still off. Turn it back on.
  - Town tab: the Shop opens and closes; a buy button and the Shop button shrink while pressed; Build opens the menu, Cancel closes it.
  - `xcrun simctl ui E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED content_size extra-extra-extra-large`: the sheet's rows show whole, at least 44 points tall, and scroll at half height. Then `content_size large` again.
  - Sounds and haptics cannot be judged here (no ear, no Taptic Engine); they are on the Task 17 not verified list.

- [ ] **Step 29: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add App/Views/ContentView.swift App/Views/RootView.swift App/Views/TownView.swift App/Views/ShopSheet.swift App/Views/TownToolRow.swift App/Views/NotesAskCard.swift App/Views/BoardHintPanel.swift App/Views/LevelUpCard.swift App/Views/Palette.swift
git commit -m "App: the gear opens Settings, Start over moves there, and buttons and sheets get their sounds and press feel" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

