import MergevaleCore
import SwiftUI
import UIKit

/// Which story pictures are in this build. The art is drafts until Flynn approves it, and drafts are never committed
/// (`tools/art/draft_catalog.py`), so every view that shows one draws a simple stand-in when it is missing.
@MainActor
enum StoryArt {
    /// What was looked up before, so a view redrawn every frame does not search the bundle again.
    private static var known: [String: Bool] = [:]

    /// True when the picture `name` is in the app.
    static func has(_ name: String) -> Bool {
        if let answer = known[name] { return answer }
        let answer = UIImage(named: name) != nil
        known[name] = answer
        return answer
    }
}

/// A villager's head in a round frame, for the order cards, the banner, the poster and the line box of a scene (phase 5
/// spec sections 5.1 and 5.2). Without its picture it shows the first letter of their name. Decorative: the view around it
/// says who it is.
struct VillagerHead: View {
    let villager: Villager
    var face: StoryText.Face = .calm
    /// The frame's width and height, in points.
    let side: CGFloat

    var body: some View {
        let name = ArtNames.head(villager, face)
        Circle()
            .fill(Palette.villagerTint(villager))
            .overlay {
                if StoryArt.has(name) {
                    Image(decorative: name)
                        .resizable()
                        .scaledToFit()
                        .padding(side * 0.04)
                } else {
                    Text(villager.firstName.prefix(1))
                        .font(Typeface.fixed(Typeface.bold, size: side * 0.5))
                        .foregroundStyle(Palette.ink)
                }
            }
            .clipShape(Circle())
            .overlay(Circle().strokeBorder(.white.opacity(0.9), lineWidth: max(1.5, side * 0.04)))
            .frame(width: side, height: side)
            .accessibilityHidden(true)
            .allowsHitTesting(false)
    }
}

/// A villager from the waist up, standing in a scene (phase 5 spec section 5.2). It is as large as the room it gets allows,
/// and stands on the bottom of it, since the picture is cut at the waist. Without its picture a round frame with the first
/// letter stands in. Decorative.
struct VillagerFigure: View {
    let villager: Villager
    /// The stand-in frame's size, in points.
    private let standInSide: CGFloat = 130

    var body: some View {
        let name = ArtNames.portrait(villager)
        Group {
            if StoryArt.has(name) {
                Image(decorative: name)
                    .resizable()
                    .scaledToFit()
            } else {
                VillagerHead(villager: villager, side: standInSide)
                    .padding(.bottom, 34)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}
