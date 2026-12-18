import MergevaleCore

/// A story scene on screen and the line it is at (phase 5 spec section 5.2).
struct ScenePlay: Equatable, Identifiable {
    let scene: StoryScene
    let place: StoryText.Place
    /// The villagers on stage, in the order they stand.
    let cast: [Villager]
    /// The lines, with the piece they name filled in.
    let beats: [StoryText.Beat]
    /// The line showing now, from 0.
    private(set) var index = 0

    /// `scene` from its first line, or nil when the text file has no lines for it, so a scene can never get stuck.
    init?(_ scene: StoryScene, in state: GameState, text: StoryText = .chapter1) {
        let beats = text.beats(for: scene, in: state)
        guard let written = text.scenes[scene.rawValue], !beats.isEmpty else { return nil }
        self.scene = scene
        place = written.place
        cast = written.cast
        self.beats = beats
    }

    var id: StoryScene { scene }
    var beat: StoryText.Beat { beats[index] }
    var isAtLastBeat: Bool { index == beats.count - 1 }

    /// Goes on to the next line. False at the last one, where the scene ends instead.
    mutating func advance() -> Bool {
        guard !isAtLastBeat else { return false }
        index += 1
        return true
    }
}
