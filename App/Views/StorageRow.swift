import MergevaleCore
import SwiftUI

/// The pieces waiting in storage, one slot for each kind in the order each kind first arrived, with a count badge from
/// 2 up, padded with empty slots to 6. Tap a slot to pick its oldest piece, or drag it onto the town.
struct StorageRow: View {
    let model: GameModel
    /// A piece let go at a point in the "town" space after a drag. The index is the piece's place in storage.
    let onDrop: (Int, CGPoint) -> Void
    /// The slot being dragged, by the storage index of its oldest piece. Storage does not change while a drag is in
    /// flight, so that index stays right.
    @GestureState private var drag: (index: Int, offset: CGSize)? = nil
    private let slot: CGFloat = 44

    var body: some View {
        let groups = StorageGroups.make(model.state.storage)
        VStack(alignment: .leading, spacing: 4) {
            Text(Self.header(count: model.state.storage.count, capacity: model.state.storageCapacity))
                .font(Typeface.scaled(Typeface.bold, size: 13, relativeTo: .caption))
                .foregroundStyle(Palette.ink)
            HStack(spacing: 6) {
                ForEach(0..<max(Economy.storageSize, groups.count), id: \.self) { i in
                    if groups.indices.contains(i) {
                        slotView(groups[i])
                    } else {
                        emptySlot
                    }
                }
            }
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { FrostedPanel(cornerRadius: 16, shadowRadius: 6, shadowY: 3) }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        // No story scene starts in the middle of a drag (phase 5 spec section 5.2).
        .onChange(of: drag != nil) { _, dragging in
            model.setDragging(dragging)
        }
    }

    /// The line above the slots, for example "Storage 9 of 16".
    static func header(count: Int, capacity: Int) -> String {
        "Storage \(count) of \(capacity)"
    }

    /// What VoiceOver reads for a slot, for example "Timber wall, 3 in storage".
    static func slotLabel(_ group: StorageGroup) -> String {
        "\(group.item.name), \(group.count) in storage"
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: 10, style: .continuous)
    }

    /// The kind of the piece the town mode has picked, if any.
    private var pickedItem: Item? {
        let index: Int
        switch model.townMode {
        case .part(let i), .producer(let i): index = i
        default: return nil
        }
        return model.state.storage.indices.contains(index) ? model.state.storage[index] : nil
    }

    private func slotView(_ group: StorageGroup) -> some View {
        let index = group.firstIndex
        let picked = pickedItem == group.item
        return Image(decorative: ArtNames.item(group.item))
            .resizable()
            .scaledToFit()
            .frame(width: slot - 4, height: slot - 4)
            .frame(width: slot, height: slot)
            .background(shape.fill(Palette.cellFill(reduceTransparency: true)))
            .overlay(shape.strokeBorder(picked ? Palette.selection : .clear, lineWidth: 3))
            .overlay(alignment: .bottomTrailing) {
                if group.count >= 2 { countBadge(group.count) }
            }
            .spot(.storage(group.item))
            .offset(drag?.index == index ? (drag?.offset ?? .zero) : .zero)
            .zIndex(drag?.index == index ? 1 : 0)
            .onTapGesture { model.tapStorage(index) }
            .gesture(
                DragGesture(minimumDistance: 8, coordinateSpace: .named("town"))
                    .updating($drag) { value, state, _ in state = (index, value.translation) }
                    .onEnded { value in onDrop(index, value.location) }
            )
            .accessibilityElement()
            .accessibilityLabel(Self.slotLabel(group))
            .accessibilityAddTraits(picked ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction { model.tapStorage(index) }
    }

    private var emptySlot: some View {
        shape.fill(Palette.cellFill(reduceTransparency: true).opacity(0.5))
            .frame(width: slot, height: slot)
            .accessibilityHidden(true)
    }

    /// The same white circle as the board's number badge, on the slot's bottom right corner.
    private func countBadge(_ count: Int) -> some View {
        let diameter = slot * CellView.badgeShare
        return Text("\(count)")
            .font(Typeface.fixed(Typeface.bold, size: diameter * 0.66))
            .foregroundStyle(Palette.ink)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .frame(width: diameter, height: diameter)
            .background(Circle().fill(.white).shadow(color: .black.opacity(0.25), radius: 1.5, y: 1))
            .offset(x: CellView.badgeOverhang, y: CellView.badgeOverhang)
            .accessibilityHidden(true)
            .allowsHitTesting(false)
    }
}
