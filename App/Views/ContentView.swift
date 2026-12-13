import SwiftUI

struct ContentView: View {
    let model: GameModel
    @State private var confirmingNewGame = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // The title and the button stop growing at the largest standard text size, so the header never takes
            // the board's room at the accessibility sizes. The hint below grows one size further (see BoardHintPanel).
            HStack(spacing: 12) {
                Text("Mergevale")
                    .font(Typeface.scaled(Typeface.extraBold, size: 31, relativeTo: .title))
                    .foregroundStyle(Palette.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                Spacer(minLength: 0)
                EnergyCount(model: model)
                    .layoutPriority(-1)
                CoinCount(coins: model.state.coins)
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
