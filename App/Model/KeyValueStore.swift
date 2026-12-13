import Foundation

/// Where the game clock and the notes card keep small values between launches (phase 4 spec section 5.1): the phone's
/// settings in the app, memory in tests. They live outside the game save, so Start over keeps them.
protocol KeyValueStore: AnyObject {
    func object(forKey defaultName: String) -> Any?
    func set(_ value: Any?, forKey defaultName: String)
}

extension UserDefaults: KeyValueStore {}

/// A store in memory: the model's default, so tests never touch the phone's settings.
final class MemoryStore: KeyValueStore {
    private var values: [String: Any] = [:]

    func object(forKey defaultName: String) -> Any? {
        values[defaultName]
    }

    func set(_ value: Any?, forKey defaultName: String) {
        values[defaultName] = value
    }
}
