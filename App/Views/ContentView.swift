import SwiftUI

struct ContentView: View {
    let model: GameModel
    @State private var confirmingNewGame = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // The title and the counts stop growing at the largest standard text size and the New game icon never
            // grows, so the header never takes the board's room at the accessibility sizes. The hint below grows one
            // size further (see BoardHintPanel).
            // Only the title gives way: the energy count and the coins keep their full width, so they always show whole,
            // and the title shrinks to half size when the row is tight. New game is an icon to leave the room.
            HStack(spacing: 8) {
                Text("Mergevale")
                    .font(Typeface.scaled(Typeface.extraBold, size: 31, relativeTo: .title))
                    .foregroundStyle(Palette.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                Spacer(minLength: 0)
                EnergyCount(model: model)
                    .fixedSize(horizontal: true, vertical: false)
                CoinCount(coins: model.state.coins)
                    .fixedSize(horizontal: true, vertical: false)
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
            }
            BoardHintPanel(model: model)
            BoardView(model: model)
        }
        .padding()
        .background { SceneBackground(scene: model.scene) }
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
    }
}
