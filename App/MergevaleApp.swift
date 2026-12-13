import SwiftUI

@main
struct MergevaleApp: App {
    @State private var model = GameModel()

    var body: some Scene {
        WindowGroup {
            RootView(model: model)
        }
    }
}
