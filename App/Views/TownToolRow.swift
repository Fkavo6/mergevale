import MergevaleCore
import SwiftUI

/// Under the grid: what the next tap does, and the buttons for the mode (Build and Road when idle; Cancel, Remove or
/// Done otherwise).
struct TownToolRow: View {
    let model: GameModel
    @State private var choosingBuilding = false

    var body: some View {
        HStack(spacing: 10) {
            Text(instruction)
                .font(Typeface.scaled(Typeface.text, size: 14, relativeTo: .footnote))
                .foregroundStyle(Palette.hint)
                .lineLimit(3)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, alignment: .leading)
            buttons
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 52)
        .background { FrostedPanel(cornerRadius: 14, shadowRadius: 6, shadowY: 3) }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .confirmationDialog("Build", isPresented: $choosingBuilding, titleVisibility: .visible) {
            ForEach(Catalog.blueprintKinds, id: \.self) { kind in
                // A blueprint already in the town gives no entry.
                switch model.state.blueprintStatus(kind) {
                case .ready:
                    Button(Catalog.building(kind).offerTitle) { model.startPlacing(kind) }
                case .toGet(let price, _, _):
                    Button(Catalog.building(kind).buyTitle(price: price)) { model.buyBlueprint(kind) }
                case .alreadyInTown, .notABlueprint:
                    EmptyView()
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(menuMessage)
        }
    }

    /// The menu's message: what each blueprint ready to place needs, and how to get each one that is not owned yet.
    private var menuMessage: String {
        Catalog.blueprintKinds.compactMap { kind in
            let spec = Catalog.building(kind)
            switch model.state.blueprintStatus(kind) {
            case .ready:
                return spec.offerText
            case .toGet(let price, let cottagesNeeded, let cottagesFinished):
                return spec.unlockText(price: price, cottagesNeeded: cottagesNeeded, cottagesFinished: cottagesFinished)
            case .alreadyInTown, .notABlueprint:
                return nil
            }
        }.joined(separator: "\n")
    }

    private var instruction: String {
        Self.instruction(for: model.townMode, in: model.state)
    }

    /// What the next tap does, for the line beside the buttons.
    static func instruction(for mode: TownMode, in state: GameState) -> String {
        switch mode {
        case .idle:
            return state.town.blueprint == nil
                ? "Build a cottage, then fill it with parts from storage."
                : "One blueprint at a time. Tap a part in storage, then the blueprint."
        case .placing(let kind):
            return "Tap where the \(Catalog.building(kind).nameInSentence) goes."
        case .part(let index):
            let name = state.storage.indices.contains(index) ? state.storage[index].name : "part"
            return "Tap the blueprint to put the \(name) in."
        case .producer(let index):
            let kind = state.storage.indices.contains(index)
                ? Catalog.producerBuilding(for: state.storage[index]) : nil
            return "Tap where the \(kind.map { Catalog.building($0).name } ?? "piece") goes."
        case .building:
            return "Tap where it should go."
        case .road:
            return "Tap grass to lay road, a road to lift it. Road left: \(state.town.roadStock)."
        }
    }

    @ViewBuilder private var buttons: some View {
        switch model.townMode {
        case .idle:
            toolButton("Build", enabled: model.state.town.blueprint == nil) { choosingBuilding = true }
            toolButton("Road \(model.state.town.roadStock)") { model.toggleRoadMode() }
        case .road:
            toolButton("Done") { model.toggleRoadMode() }
        case .building(let id):
            if let b = model.state.town.building(id: id), b.buildState == .blueprint, b.parts.isEmpty {
                toolButton("Remove") { model.removePickedBlueprint() }
            }
            toolButton("Cancel") { model.cancelTownMode() }
        case .placing, .part, .producer:
            toolButton("Cancel") { model.cancelTownMode() }
        }
    }

    private func toolButton(_ title: String, enabled: Bool = true, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(Typeface.scaled(Typeface.bold, size: 15, relativeTo: .subheadline))
                .foregroundStyle(enabled ? Palette.newGame : Palette.hint.opacity(0.5))
                .lineLimit(1)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }
}
