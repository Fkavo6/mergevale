import Foundation
import UserNotifications

/// One note to schedule: its id, what it says and how many seconds from now it shows.
struct PlannedNote: Equatable, Sendable {
    let id: String
    let text: String
    let after: TimeInterval
}

/// Local notes (phase 4 spec section 5.2) behind a protocol, so tests use a fake.
protocol NoteCenter: AnyObject {
    /// Shows the system's own prompt. Called only after a yes on the game's card.
    func askSystem()
    /// Replaces every scheduled note with `notes` when the system allows notes; does nothing when it does not.
    func scheduleIfAllowed(_ notes: [PlannedNote])
    /// Removes every scheduled note and every note already shown.
    func removeAll()
}

/// The system's notification center. Notes have text and the default sound, and no badge.
final class SystemNoteCenter: NoteCenter {
    private let center = UNUserNotificationCenter.current()

    func askSystem() {
        center.requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    func scheduleIfAllowed(_ notes: [PlannedNote]) {
        let center = self.center
        center.getNotificationSettings { settings in
            guard settings.authorizationStatus == .authorized else { return }
            center.removeAllPendingNotificationRequests()
            for note in notes {
                let content = UNMutableNotificationContent()
                content.body = note.text
                content.sound = .default
                // The system refuses a gap of 0 or less, so a note that is due shows after 1 second.
                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, note.after), repeats: false)
                center.add(UNNotificationRequest(identifier: note.id, content: content, trigger: trigger))
            }
        }
    }

    func removeAll() {
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
    }
}
