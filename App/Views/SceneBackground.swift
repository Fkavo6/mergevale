import SwiftUI

/// The scene picture behind a whole screen, the lumberyard or the quarry. It sits in the background, so its size never
/// changes the layout, and the paper color shows if the picture is missing. A new scene fades in over the old one,
/// except under Reduce Motion, where it changes at once.
struct SceneBackground: View {
    let scene: SceneKind
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Palette.paper
            .overlay {
                Image(decorative: ArtNames.scene(scene))
                    .resizable()
                    .scaledToFill()
                    .id(scene)
                    .transition(.opacity)
            }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.4), value: scene)
            .clipped()
            .ignoresSafeArea()
    }
}
