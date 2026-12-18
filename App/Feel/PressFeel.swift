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
