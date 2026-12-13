import Foundation
import os
@preconcurrency import UserNotifications

/// One note to schedule: its id, what it says and how many seconds from now it shows.
struct PlannedNote: Equatable, Sendable {
    let id: String
    let text: String
    let after: TimeInterval
}

/// Local notes (phase 4 spec section 5.2) behind a protocol, so tests use a fake.
protocol NoteCenter: AnyObject {
    /// Shows the system's own prompt, then calls `answered` on the main actor once it is answered (or was answered before).
    /// Called only after a yes on the game's card.
    func askSystem(then answered: @escaping @MainActor @Sendable () -> Void)
    /// Replaces every scheduled note with `notes` when the system allows notes; does nothing when it does not.
    func scheduleIfAllowed(_ notes: [PlannedNote])
    /// Removes every scheduled note and every note already shown.
    func removeAll()
}

/// The system's notification center. Notes have text and the default sound, and no badge.
final class SystemNoteCenter: NoteCenter {
    private let center = UNUserNotificationCenter.current()
    /// Counts schedules and removals. The permission check answers later, off the main thread, so a schedule whose answer
    /// comes after a newer removal (the app came straight back) adds nothing.
    private let round = OSAllocatedUnfairLock(initialState: 0)

    func askSystem(then answered: @escaping @MainActor @Sendable () -> Void) {
        center.requestAuthorization(options: [.alert, .sound]) { _, _ in
            Task { @MainActor in answered() }
        }
    }

    func scheduleIfAllowed(_ notes: [PlannedNote]) {
        let center = self.center
        let round = self.round
        let mine = round.withLock { count in
            count += 1
            return count
        }
        center.getNotificationSettings { settings in
            guard settings.authorizationStatus == .authorized, round.withLock({ $0 }) == mine else { return }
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
        round.withLock { $0 += 1 }
        center.removeAllPendingNotificationRequests()
        center.removeAllDeliveredNotifications()
    }
}
