import MergevaleCore
import SwiftUI

/// Under the grid: what the next tap does, and the buttons for the mode (Build and Road when idle; Cancel, Remove or
/// Done otherwise). While the tutorial runs and nothing is picked, Tansy says what to do instead (phase 5 spec section 5.4).
struct TownToolRow: View {
    let model: GameModel
    /// The menu sounds (phase 5 spec section 4.3).
    let sounds: ViewSounds
    @State private var choosingBuilding = false

    var body: some View {
        HStack(spacing: 10) {
            if tutorialLine != nil {
                VillagerHead(villager: .tansy, face: .happy, side: 36)
                    .padding(.vertical, 6)
            }
            Text(tutorialLine ?? instruction)
                .font(Typeface.scaled(Typeface.text, size: 14, relativeTo: .footnote))
                .foregroundStyle(Palette.hint)
                .lineLimit(3)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityLabel(tutorialLine.map(TutorialSlot.spoken) ?? instruction)
            buttons
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 52)
        .background { FrostedPanel(cornerRadius: 14, shadowRadius: 6, shadowY: 3) }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .confirmationDialog("Build", isPresented: $choosingBuilding, titleVisibility: .visible) {
            ForEach(Self.menuButtons(in: model.state), id: \.kind) { button in
                Button(button.title) {
                    if button.buys { model.buyBlueprint(button.kind) } else { model.startPlacing(button.kind) }
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text(Self.menuMessage(in: model.state))
        }
        // Catch-up news that comes while the Build menu is open waits for it to close. Opening and closing each play their
        // sound; Build and the menu's buttons play none of their own, so one tap is one sound (contract D12).
        .onChange(of: choosingBuilding) { _, open in
            model.setCovered(open)
            sounds.playCover(open: open, closeWasLoud: model.closeWasLoud)
        }
    }

    /// One Build menu button: its title, the blueprint, and whether tapping it buys the blueprint first.
    struct MenuButton: Equatable {
        let title: String
        let kind: BuildingKind
        let buys: Bool
    }

    /// The Build menu's buttons in menu order (phase 3 spec section 5.4): each blueprint ready to place, and each one not
    /// owned yet that the town's level lets it buy. A blueprint already in the town gives none, and so does one below the
    /// level it can be bought from (the Town Hall at level 1); the message says when it can be.
    static func menuButtons(in state: GameState) -> [MenuButton] {
        Catalog.blueprintKinds.compactMap { kind in
            let spec = Catalog.building(kind)
            switch state.blueprintStatus(kind) {
            case .ready:
                return MenuButton(title: spec.offerTitle, kind: kind, buys: false)
            case .toGet(let price, _, let buyableFromLevel, let level):
                return level >= buyableFromLevel ? MenuButton(title: spec.buyTitle(price: price), kind: kind, buys: true) : nil
            case .alreadyInTown, .notABlueprint:
                return nil
            }
        }
    }

    /// The menu's message: what each blueprint ready to place needs, and how to get each one that is not owned yet.
    static func menuMessage(in state: GameState) -> String {
        Catalog.blueprintKinds.compactMap { kind in
            let spec = Catalog.building(kind)
            switch state.blueprintStatus(kind) {
            case .ready:
                return spec.offerText
            case .toGet(let price, let levelNeeded, let buyableFromLevel, let level):
                return spec.unlockText(price: price, levelNeeded: levelNeeded, buyableFromLevel: buyableFromLevel, level: level)
            case .alreadyInTown, .notABlueprint:
                return nil
            }
        }.joined(separator: "\n")
    }

    private var tutorialLine: String? {
        model.townMode == .idle ? model.tutorialLine(onTownTab: true) : nil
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
            let piece = state.storage.indices.contains(index) ? state.storage[index] : nil
            let kind = piece.flatMap(Catalog.producerBuilding(for:))
            // A Park bed can also go into a Town Hall blueprint that still wants one.
            if let piece, kind == .parkbed, (state.town.blueprint?.stillNeeds(piece) ?? 0) > 0 {
                return "Tap a grass tile for the Park bed, or the Town Hall blueprint to put it in."
            }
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
                .spot(.build)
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
        .buttonStyle(PressFeel())
        .disabled(!enabled)
    }
}
