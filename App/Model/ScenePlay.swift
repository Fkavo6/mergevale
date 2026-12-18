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

    /// Who is on stage at this line, at most two at a time (phase 5 spec section 5.2), in the order they stand. With a
    /// bigger cast it is the last speaker and the one before, so the two who are talking face each other.
    var onStage: [Villager] {
        guard cast.count > 2 else { return cast }
        var two: [Villager] = []
        for beat in beats[...index].reversed() {
            guard let who = beat.who, !two.contains(who) else { continue }
            two.append(who)
            if two.count == 2 { break }
        }
        // At the first line nobody spoke before: the next speaker already stands there.
        for who in beats[index...].compactMap(\.who) + cast where two.count < 2 && !two.contains(who) {
            two.append(who)
        }
        return cast.filter(two.contains)
    }

    /// What VoiceOver reads for this line: the speaker's name first, or the caption alone.
    var spokenText: String {
        beat.who.map { "\($0.name) says: \(beat.text)" } ?? beat.text
    }

    /// Goes on to the next line. False at the last one, where the scene ends instead.
    mutating func advance() -> Bool {
        guard !isAtLastBeat else { return false }
        index += 1
        return true
    }
}
