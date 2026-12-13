import SwiftUI

/// The two screens, switched by the bar at the bottom (spec section 6).
struct RootView: View {
    let model: GameModel

    var body: some View {
        TabView {
            ContentView(model: model)
                .tabItem { Label("Board", systemImage: "square.grid.3x3.fill") }
            TownView(model: model)
                .tabItem { Label("Town", systemImage: "house.fill") }
        }
        .tint(Palette.newGame)
        // One announcement per notice, whichever screen is showing it. `initial` also reads out a banner set while the model
        // was made, before any view existed (builds that ended while the app was closed).
        .onChange(of: model.notice?.id, initial: true) {
            if let notice = model.notice {
                AccessibilityNotification.Announcement(notice.text).post()
            }
        }
    }
}
