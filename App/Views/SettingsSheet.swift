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
    static let startOverMessage = "This clears the board, the town, storage and coins, and the story starts again."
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
