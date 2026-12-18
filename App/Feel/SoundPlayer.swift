import AVFoundation

/// Plays the game's sound effects and its music loop (phase 5 spec section 4.3). The app uses `SystemSoundPlayer`; tests
/// use a fake that records calls. It does not read the Settings switches: callers check `FeelSettings.soundEffects`
/// before `play` and `FeelSettings.music` before `setMusic(playing: true)`.
@MainActor
protocol SoundPlayer: AnyObject {
    /// Plays one sound effect from its start. The same sound asked for again while it plays overlaps instead of cutting
    /// off (decision D14).
    func play(_ sound: SoundName)
    /// Starts or pauses the music loop. Starting does nothing when no loop is bundled or the player's own music plays.
    func setMusic(playing: Bool)
    /// True when a music loop is bundled, so the Settings sheet shows its Music switch (decision D10).
    var hasMusic: Bool { get }
}

/// The app's sound player: `AVAudioPlayer`s on an ambient audio session, so the silent switch mutes the game and the
/// player's own music keeps playing (phase 5 spec section 4.3). Making one touches no audio, because the hosted tests run
/// `MergevaleApp.init`: the session is set and every sound is loaded on the first `play` or `setMusic(playing: true)`
/// (decision D15). Each sound has a pool of `poolSize` players used in turn, so fast taps overlap (decision D14).
@MainActor
final class SystemSoundPlayer: SoundPlayer {
    /// How many players each sound has: a fourth quick repeat restarts the oldest one.
    static let poolSize = 3
    /// The music loop's file name in the bundle. Phase 5A bundles none (decision D10).
    static let musicName = "music-loop"
    /// The music loop's file type: AAC, to keep the app small.
    static let musicExtension = "m4a"
    /// How loud the loop plays, against 1 for the sound effects.
    static let musicVolume: Float = 0.35

    /// Where the sounds are looked up: the app, or in tests a bundle with no sounds.
    private let bundle: Bundle
    /// Each sound's players, filled by `prepare`.
    private var pools: [SoundName: [AVAudioPlayer]] = [:]
    /// The pool index each sound uses next.
    private var nextIndex: [SoundName: Int] = [:]
    /// The music loop's player, made the first time the loop starts.
    private var musicPlayer: AVAudioPlayer?
    /// True once the audio session is ambient and the sounds are loaded.
    private(set) var isPrepared = false
    /// True once any player set the shared audio session to ambient, so a second player (in tests) does not set it again
    /// while it is on.
    private static var sessionIsAmbient = false

    /// A player that looks its sounds up in `bundle`. It touches no audio until the first sound or music start.
    init(bundle: Bundle = .main) {
        self.bundle = bundle
    }

    /// True when `music-loop.m4a` is in the bundle.
    var hasMusic: Bool {
        bundle.url(forResource: Self.musicName, withExtension: Self.musicExtension) != nil
    }

    /// Plays `sound` from its start on the next player in its pool. A sound that is not bundled stays silent.
    func play(_ sound: SoundName) {
        guard let player = nextPlayer(for: sound) else { return }
        player.currentTime = 0
        player.play()
    }

    /// Starts the loop (forever, quietly) or pauses it. With no loop bundled, starting touches no audio at all. While
    /// the player's own music plays (`secondaryAudioShouldBeSilencedHint`), starting pauses the loop instead, so the two
    /// do not play together; the next start, such as the app coming back to the front, checks again.
    func setMusic(playing: Bool) {
        guard playing else {
            musicPlayer?.pause()
            return
        }
        guard let url = bundle.url(forResource: Self.musicName, withExtension: Self.musicExtension) else { return }
        prepare()
        guard !AVAudioSession.sharedInstance().secondaryAudioShouldBeSilencedHint else {
            musicPlayer?.pause()
            return
        }
        if musicPlayer == nil {
            let loop = try? AVAudioPlayer(contentsOf: url)
            loop?.numberOfLoops = -1
            loop?.volume = Self.musicVolume
            musicPlayer = loop
        }
        if let musicPlayer, !musicPlayer.isPlaying {
            musicPlayer.play()
        }
    }

    /// Sets the ambient session (once for the whole app) and loads every sound's pool (once for this player). A sound
    /// that is missing or cannot be read gets no players and stays silent. The players are not prepared one by one:
    /// on the spare simulator, making all 42 took about 30 ms but preparing them took about 0.35 s on the main thread,
    /// so each player prepares itself the first time it plays, and playback turns the session on by itself.
    func prepare() {
        guard !isPrepared else { return }
        isPrepared = true
        if !Self.sessionIsAmbient {
            Self.sessionIsAmbient = true
            try? AVAudioSession.sharedInstance().setCategory(.ambient)
        }
        for sound in SoundName.allCases {
            guard let url = bundle.url(forResource: sound.rawValue, withExtension: SoundName.fileExtension) else {
                continue
            }
            pools[sound] = (0..<Self.poolSize).compactMap { _ in try? AVAudioPlayer(contentsOf: url) }
        }
    }

    /// The player `sound` uses now, after `prepare`. The next call for the same sound gets the next player in its pool,
    /// round robin, and each sound keeps its own turn. Nil when the sound is not bundled.
    func nextPlayer(for sound: SoundName) -> AVAudioPlayer? {
        prepare()
        guard let pool = pools[sound], !pool.isEmpty else { return nil }
        let index = nextIndex[sound, default: 0] % pool.count
        nextIndex[sound] = (index + 1) % pool.count
        return pool[index]
    }
}
