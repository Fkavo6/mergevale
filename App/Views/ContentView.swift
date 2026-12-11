import SwiftUI

struct ContentView: View {
    let model: GameModel
    @State private var confirmingNewGame = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // The title and the button stop growing at the largest standard text size, so the header never takes
            // the board's room at the accessibility sizes. The hint is the one text that keeps growing, within 3 lines.
            HStack(spacing: 12) {
                Text("Mergevale")
                    .font(Typeface.scaled(Typeface.extraBold, size: 31, relativeTo: .title))
                    .foregroundStyle(Palette.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                Spacer(minLength: 0)
                Button {
                    confirmingNewGame = true
                } label: {
                    Text("New game")
                        .font(Typeface.scaled(Typeface.bold, size: 16, relativeTo: .callout))
                        .foregroundStyle(Palette.newGame)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            }
            // Both hints are laid out in the same spot and only one shows, so the panel always has the taller one's
            // height and the board does not move when a piece is picked.
            ZStack(alignment: .topLeading) {
                hintText(Self.restHint, showing: model.selected == nil)
                hintText(Self.pickedHint, showing: model.selected != nil)
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .topLeading)
            // A frosted panel behind the hint keeps it readable where it runs over the dark pines.
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background { FrostedPanel(cornerRadius: 14, shadowRadius: 6, shadowY: 3) }
            BoardView(model: model)
        }
        .padding()
        .background { scene }
        .confirmationDialog("Start a new game?", isPresented: $confirmingNewGame, titleVisibility: .visible) {
            Button("New game", role: .destructive) {
                model.newGame()
            }
        } message: {
            Text("This clears your board.")
        }
    }

    /// The lumberyard picture fills the whole screen. It sits in the background, so its size never changes the layout,
    /// and the paper color shows if the picture is missing.
    private var scene: some View {
        Palette.paper
            .overlay {
                Image(decorative: ArtNames.scene)
                    .resizable()
                    .scaledToFill()
            }
            .clipped()
            .ignoresSafeArea()
    }

    private static let restHint = "Tap the Tool shed or Quarry cart for pieces. Drag two matching pieces together to merge them."
    private static let pickedHint = "Tap another cell to move, merge or swap."

    /// At the accessibility sizes the text shrinks until it fits 3 lines, so there it can end up near the normal size.
    private func hintText(_ text: String, showing: Bool) -> some View {
        Text(text)
            .font(Typeface.scaled(Typeface.text, size: 15, relativeTo: .subheadline))
            .foregroundStyle(Palette.hint)
            .lineLimit(3)
            .minimumScaleFactor(0.3)
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .opacity(showing ? 1 : 0)
            .accessibilityHidden(!showing)
    }
}
