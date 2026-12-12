import SwiftUI

/// The lumberyard picture behind a whole screen. It sits in the background, so its size never changes the layout,
/// and the paper color shows if the picture is missing.
struct SceneBackground: View {
    var body: some View {
        Palette.paper
            .overlay {
                Image(decorative: ArtNames.scene)
                    .resizable()
                    .scaledToFill()
            }
            .clipped()
            .ignoresSafeArea()
    }
}
