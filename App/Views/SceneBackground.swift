import SwiftUI

/// The scene picture behind a whole screen, the lumberyard, the quarry or the meadow. It sits in the background, so its
/// size never changes the layout, and the paper color shows if the picture is missing. The lumberyard always stays
/// underneath at full opacity and only the quarry or the meadow fades in over it, so the screen never dips halfway through
/// the change. Under Reduce Motion they come and go at once.
struct SceneBackground: View {
    let scene: SceneKind
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Palette.paper
            .overlay {
                ZStack {
                    picture(.lumberyard)
                    picture(.quarry)
                        .opacity(scene == .quarry ? 1 : 0)
                    picture(.meadow)
                        .opacity(scene == .meadow ? 1 : 0)
                }
            }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.4), value: scene)
            .clipped()
            .ignoresSafeArea()
    }

    private func picture(_ kind: SceneKind) -> some View {
        Image(decorative: ArtNames.scene(kind))
            .resizable()
            .scaledToFill()
    }
}
