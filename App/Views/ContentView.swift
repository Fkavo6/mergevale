import SwiftUI

struct ContentView: View {
    let model: GameModel
    /// The button and sheet sounds (phase 5 spec section 4.3).
    let sounds: ViewSounds
    /// True while the Settings sheet is open (phase 5 spec section 4.4).
    @State private var showingSettings = false
    /// True while the whole poster is open (phase 5 spec section 5.1).
    @State private var showingPoster = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // The title and the counts stop growing at the largest standard text size and the Settings gear never
            // grows, so the header never takes the board's room at the accessibility sizes. The card row below stops one
            // size earlier (see OrderRow).
            // Only the title gives way: the energy count and the coins keep their full width, so they always show whole,
            // and the title shrinks to half size when the row is tight. The gear took New game's 44 point slot, so the
            // row is as wide as before (contract D7); Start over is in the Settings sheet now.
            HStack(spacing: 8) {
                Text(TownName.current)
                    .font(Typeface.scaled(Typeface.extraBold, size: 31, relativeTo: .title))
                    .foregroundStyle(Palette.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                Spacer(minLength: 0)
                EnergyCount(model: model)
                    .fixedSize(horizontal: true, vertical: false)
                // On this screen coins come in only from orders, so a rise waits for the piece and the coins to fly.
                CoinCount(coins: model.state.coins, rollDelay: DeliveryMotion.pieceSeconds + CoinFlight.seconds)
                    .fixedSize(horizontal: true, vertical: false)
                    .spot(.coins)
                Button {
                    showingSettings = true
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(Palette.newGame)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressFeel())
                .accessibilityLabel(SettingsSheet.title)
                .accessibilityHint("Sound, haptics, notes and Start over")
                // The icon does not grow with the text size, so a long press shows its name large.
                .accessibilityShowsLargeContentViewer {
                    Label(SettingsSheet.title, systemImage: "gearshape.fill")
                }
            }
            OrderRow(model: model) { showingPoster = true }
                .spot(.orderRow)
            BoardView(model: model)
        }
        .padding()
        // A handed over piece flies from its cell to the order's card, and the coins from there to the count. Tansy's hand
        // points over the same places while the tutorial runs.
        .overlayPreferenceValue(SpotKey.self) { anchors in
            GeometryReader { geo in
                let frames = anchors.mapValues { geo[$0] }
                DeliveryFlights(model: model, frames: frames)
                BoardTutorialHand(model: model, frames: frames)
            }
        }
        .background { SceneBackground(scene: model.scene) }
        .sheet(isPresented: $showingSettings) {
            SettingsSheet(model: model, sounds: sounds)
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $showingPoster) {
            PosterSheet(state: model.state)
                .presentationDetents([.large])
        }
        .onChange(of: showingPoster) { _, open in
            model.setCovered(open)
            sounds.playCover(open: open, closeWasLoud: model.closeWasLoud)
        }
        // Catch-up news that comes while Settings is open waits for it to close. Opening and closing each play their
        // sound; the gear itself plays none, so one tap is one sound (contract D12).
        .onChange(of: showingSettings) { _, open in
            model.setCovered(open)
            sounds.playCover(open: open, closeWasLoud: model.closeWasLoud)
        }
    }
}
