import SwiftUI

struct ContentView: View {
    let model: GameModel
    @State private var confirmingNewGame = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Mergevale")
                    .font(.title2.weight(.bold))
                Spacer()
                Button("New game") {
                    confirmingNewGame = true
                }
            }
            Text(model.message ?? hint)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .topLeading)
            BoardView(model: model)
        }
        .padding()
        .background(Palette.paper.ignoresSafeArea())
        .confirmationDialog("Start a new game?", isPresented: $confirmingNewGame, titleVisibility: .visible) {
            Button("New game", role: .destructive) {
                model.newGame()
            }
        } message: {
            Text("This clears your board.")
        }
    }

    private var hint: String {
        if model.selected != nil {
            return "Tap another cell to move, merge or swap."
        }
        return "Tap the Tool shed or Quarry cart for pieces. Drag two matching pieces together to merge them."
    }
}
