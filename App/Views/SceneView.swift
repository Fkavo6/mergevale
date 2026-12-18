import MergevaleCore
import SwiftUI

/// One story scene (phase 5 spec section 5.2): the place, one or two villagers from the waist up, and the line box with the
/// speaker's head and name. A tap anywhere goes on; Skip ends the scene. The picture moves slightly: the background pans,
/// the villagers breathe, the speaker comes forward and the other dims. With Reduce Motion all of it holds still and the
/// lines crossfade. The same view carries on when the next scene follows at once, so the board never flashes between them.
struct SceneView: View {
    let play: ScenePlay
    /// The circled line of the second poster, shown on the prop.
    let secondPosterLine: String
    /// Called for a tap on the scene: the next line, or the end.
    let onAdvance: () -> Void
    let onSkip: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// When the scene came up, for the pan and the breathing.
    @State private var began = Date()
    /// False for a moment after each line appears, so a tap on its way to the board, or a quick second tap, does not skip
    /// a line unread.
    @State private var acceptsTaps = false
    @AccessibilityFocusState private var lineFocused: Bool

    static let skipLabel = "Skip"
    /// How long a new line ignores taps, in seconds.
    static let lineDelay: Double = 0.25
    /// How long the first line ignores them: the scene is still fading in.
    static let firstLineDelay: Double = 0.8
    /// How long the bell's caption ignores them, so its first ring is heard.
    static let bellDelay: Double = 1.5
    /// When VoiceOver moves to a new line. A move set at once is often lost.
    static let focusDelay: Double = 0.4

    /// How long taps wait at line `index`, which may be the bell's.
    static func tapDelay(index: Int, bell: Bool) -> Double {
        if bell { return bellDelay }
        return index == 0 ? firstLineDelay : lineDelay
    }

    /// The scene and its line, so every new line starts its waits again.
    private struct LineKey: Hashable {
        let scene: StoryScene
        let index: Int
    }

    private var lineKey: LineKey { LineKey(scene: play.scene, index: play.index) }

    var body: some View {
        ZStack {
            // The place fills the whole screen, under the status bar and the home indicator; the rest stays inside.
            GeometryReader { geo in
                moving { seconds in place(size: geo.size, seconds: seconds) }
            }
            .ignoresSafeArea()
            VStack(spacing: 0) {
                skipButton
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.horizontal, 16)
                if play.beat.prop == .secondPoster {
                    secondPoster
                        .padding(.top, 20)
                        .transition(.opacity)
                }
                Spacer(minLength: 12)
                // The villagers stand on the line box, so a long line or large text never hides a face.
                moving { seconds in figures(seconds: seconds) }
                    .frame(minHeight: 90, maxHeight: 260)
                    .padding(.bottom, -figureOverlap)
                lineBox
                    .padding(.horizontal, 16)
            }
            .padding(.top, 8)
            .padding(.bottom, 20)
            .animation(.easeOut(duration: SceneMotion.lineFadeSeconds), value: play.beat.prop)
        }
        .background { Palette.paper.ignoresSafeArea() }
        .contentShape(Rectangle())
        .onTapGesture { advance() }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { onSkip() }
        .task(id: lineKey) {
            acceptsTaps = false
            try? await Task.sleep(for: .seconds(Self.tapDelay(index: play.index, bell: play.beat.bell == true)))
            guard !Task.isCancelled else { return }
            acceptsTaps = true
        }
        .task(id: lineKey) {
            lineFocused = false
            try? await Task.sleep(for: .seconds(Self.focusDelay))
            guard !Task.isCancelled else { return }
            lineFocused = true
        }
    }

    private func advance() {
        guard acceptsTaps else { return }
        onAdvance()
    }

    // MARK: The picture

    /// How far the line box reaches up over the villagers' cut edge, in points.
    private let figureOverlap: CGFloat = 30

    /// Which of the villagers on stage speaks, counted from the left, nil for a caption.
    private var speaker: Int? { play.beat.who.flatMap { play.onStage.firstIndex(of: $0) } }

    /// -1 while the villager on the left speaks, 1 for the right, 0 for one alone, a caption and Reduce Motion.
    private var side: CGFloat {
        reduceMotion ? 0 : SceneMotion.side(ofSpeaker: speaker, of: play.onStage.count)
    }

    /// Draws `content` again about 30 times a second with the seconds since the scene came up; once, at 0, with Reduce
    /// Motion.
    private func moving(@ViewBuilder _ content: @escaping (Double) -> some View) -> some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { context in
            content(reduceMotion ? 0 : context.date.timeIntervalSince(began))
        }
        .animation(
            .easeInOut(duration: reduceMotion ? SceneMotion.lineFadeSeconds : SceneMotion.turnSeconds), value: lineKey
        )
        .accessibilityHidden(true)
    }

    /// The place's picture, or the game's own meadow in a build without the story art. A little larger than the screen, it
    /// pans slowly and moves away from the speaker's side.
    private func place(size: CGSize, seconds: Double) -> some View {
        let name = ArtNames.storyPlace(play.place)
        return Image(decorative: StoryArt.has(name) ? name : ArtNames.scene(.meadow))
            .resizable()
            .scaledToFill()
            .frame(width: size.width, height: size.height)
            .scaleEffect(SceneMotion.backgroundScale)
            .offset(x: SceneMotion.pan(at: seconds) - side * SceneMotion.backgroundShift)
            .clipped()
    }

    /// The one or two villagers on stage.
    private func figures(seconds: Double) -> some View {
        HStack(alignment: .bottom, spacing: -14) {
            ForEach(Array(play.onStage.enumerated()), id: \.element) { index, villager in
                figure(villager, index: index, seconds: seconds)
                    .transition(.opacity)
            }
        }
        .offset(x: side * SceneMotion.figureShift)
        // Nobody speaks over the bell: the villagers step back for its caption.
        .opacity(play.beat.who == nil ? 0.35 : 1)
    }

    private func figure(_ villager: Villager, index: Int, seconds: Double) -> some View {
        let speaks = speaker == index
        let listens = speaker != nil && !speaks
        let size = speaks && !reduceMotion ? SceneMotion.speakerScale : 1
        return VillagerFigure(villager: villager)
            .brightness(listens ? -SceneMotion.listenerDim : 0)
            .scaleEffect(
                x: size,
                y: size * (reduceMotion ? 1 : SceneMotion.breath(at: seconds, index: index)),
                anchor: .bottom
            )
            .zIndex(speaks ? 1 : 0)
    }

    // MARK: The words

    /// The speaker's head and name with their line, or the caption alone. One VoiceOver element that goes on when activated.
    private var lineBox: some View {
        HStack(alignment: .top, spacing: 12) {
            if let who = play.beat.who {
                VillagerHead(villager: who, face: play.beat.face ?? .calm, side: 58)
            }
            VStack(alignment: play.beat.who == nil ? .center : .leading, spacing: 4) {
                if let who = play.beat.who {
                    Text(who.name)
                        .font(Typeface.scaled(Typeface.bold, size: 15, relativeTo: .subheadline))
                        .foregroundStyle(Palette.newGame)
                }
                Text(play.beat.text)
                    .font(Typeface.scaled(Typeface.text, size: 18, relativeTo: .body))
                    .foregroundStyle(Palette.ink)
                    .multilineTextAlignment(play.beat.who == nil ? .center : .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, minHeight: 58, alignment: play.beat.who == nil ? .center : .topLeading)
        }
        .id(lineKey)
        .transition(.opacity)
        .animation(.easeOut(duration: SceneMotion.lineFadeSeconds), value: lineKey)
        .padding(16)
        // Room for the arrow under the last line.
        .padding(.bottom, 16)
        .overlay(alignment: .bottomTrailing) {
            Image(systemName: "chevron.right.circle.fill")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(Palette.newGame.opacity(acceptsTaps ? 0.9 : 0.25))
                .padding(10)
                .accessibilityHidden(true)
        }
        .background { FrostedPanel(cornerRadius: 20) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(play.spokenText + (play.beat.prop == .secondPoster ? " The circled line reads: \(secondPosterLine)." : ""))
        .accessibilityHint(play.isAtLastBeat ? "Ends the scene" : "Next line")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { advance() }
        .accessibilityFocused($lineFocused)
    }

    private var skipButton: some View {
        Button(Self.skipLabel) { onSkip() }
            .font(Typeface.scaled(Typeface.bold, size: 16, relativeTo: .callout))
            .foregroundStyle(Palette.newGame)
            .padding(.horizontal, 16)
            .frame(minHeight: 44)
            .background { FrostedPanel(cornerRadius: 22, shadowRadius: 5, shadowY: 2) }
            .buttonStyle(PressFeel())
            .accessibilityHint("Ends the scene")
    }

    /// Tansy's other poster with one line in a pencil ring. Only that line shows: it is the hook for chapter 2. The words are
    /// live text over the paper. VoiceOver reads them with the spoken line.
    private var secondPoster: some View {
        let hasArt = StoryArt.has(ArtNames.foldedPoster)
        return Color.clear
            .aspectRatio(1432 / 869, contentMode: .fit)
            .overlay {
                if hasArt {
                    Image(decorative: ArtNames.foldedPoster)
                        .resizable()
                        .scaledToFit()
                } else {
                    RoundedRectangle(cornerRadius: 6).fill(Palette.topFillTop)
                    Ellipse().stroke(Palette.hint, lineWidth: 2).padding(.horizontal, 14).padding(.vertical, 66)
                }
            }
            .overlay {
                // The ring's middle is a touch below the paper's.
                Text(secondPosterLine)
                    .font(Typeface.scaled(Typeface.bold, size: 19, relativeTo: .body))
                    .foregroundStyle(Palette.ink)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 44)
                    .offset(y: 4)
            }
            .frame(maxWidth: 330)
            .shadow(color: .black.opacity(0.25), radius: 8, y: 5)
            .accessibilityHidden(true)
            .allowsHitTesting(false)
    }
}

/// Shows `GameModel.playingScene` over both screens and the tab bar, and rings the bell where the text says so. A view of its
/// own, like `LevelMomentLayer`, so its fade never animates the board. The first scene fades in a moment late, so the merge or
/// the finished building that brought it is seen first.
struct SceneLayer: View {
    let model: GameModel
    let sounds: ViewSounds

    var body: some View {
        ZStack {
            if let play = model.playingScene {
                SceneView(play: play, secondPosterLine: StoryText.chapter1.secondPosterLine) {
                    model.advanceScene()
                } onSkip: {
                    model.skipScene()
                    // One tap, one sound: a moment that waited behind the scene may have played its own.
                    if !model.closeWasLoud {
                        sounds.play(.button)
                    }
                }
                .transition(.asymmetric(
                    insertion: .opacity.animation(.easeOut(duration: 0.35).delay(0.45)),
                    removal: .opacity.animation(.easeOut(duration: 0.25))
                ))
            }
        }
        .animation(.easeOut(duration: 0.3), value: model.playingScene == nil)
        .onChange(of: model.playingScene) { _, play in
            if play?.beat.bell == true {
                sounds.play(.bell)
            }
        }
    }
}
