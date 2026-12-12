import MergevaleCore
import SwiftUI

/// The parts waiting in storage, in arrival order, in 6 slots. Tap a part to pick it, or drag it onto the blueprint.
struct StorageRow: View {
    let model: GameModel
    /// A part let go at a point in the "town" space after a drag.
    let onDrop: (Int, CGPoint) -> Void
    @GestureState private var drag: (index: Int, offset: CGSize)? = nil
    private let slot: CGFloat = 44

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Storage \(model.state.storage.count) of \(Economy.storageSize)")
                .font(Typeface.scaled(Typeface.bold, size: 13, relativeTo: .caption))
                .foregroundStyle(Palette.ink)
            HStack(spacing: 6) {
                ForEach(0..<Economy.storageSize, id: \.self) { i in
                    slotView(i)
                }
            }
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { FrostedPanel(cornerRadius: 16, shadowRadius: 6, shadowY: 3) }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    @ViewBuilder private func slotView(_ i: Int) -> some View {
        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
        if model.state.storage.indices.contains(i) {
            let item = model.state.storage[i]
            let picked = model.townMode == .part(index: i)
            Image(decorative: ArtNames.item(item))
                .resizable()
                .scaledToFit()
                .frame(width: slot - 4, height: slot - 4)
                .frame(width: slot, height: slot)
                .background(shape.fill(Palette.cellFill(reduceTransparency: true)))
                .overlay(shape.strokeBorder(picked ? Palette.selection : .clear, lineWidth: 3))
                .offset(drag?.index == i ? (drag?.offset ?? .zero) : .zero)
                .zIndex(drag?.index == i ? 1 : 0)
                .onTapGesture { model.tapStorage(i) }
                .gesture(
                    DragGesture(minimumDistance: 8, coordinateSpace: .named("town"))
                        .updating($drag) { value, state, _ in state = (i, value.translation) }
                        .onEnded { value in onDrop(i, value.location) }
                )
                .accessibilityElement()
                .accessibilityLabel("\(item.name), in storage")
                .accessibilityAddTraits(picked ? [.isButton, .isSelected] : .isButton)
                .accessibilityAction { model.tapStorage(i) }
        } else {
            shape.fill(Palette.cellFill(reduceTransparency: true).opacity(0.5))
                .frame(width: slot, height: slot)
                .accessibilityHidden(true)
        }
    }
}
