import Foundation
import MergevaleCore
import Observation

/// The app's one game: the core `GameState`, the cell picked by a first tap, and the notice above the board.
/// Every change is saved to a JSON file at once.
@MainActor
@Observable
final class GameModel {
    private(set) var state: GameState
    /// The cell picked by a first tap. The next tap on another cell moves, merges or swaps into it.
    private(set) var selected: Coord? = nil
    /// The note above the board after something happened (a top tier piece, a new piece, a full board).
    private(set) var notice: Notice? = nil
    /// How long a notice stays before the board view clears it.
    static let noticeSeconds: Double = 3

    @ObservationIgnored private var noticeCount = 0

    @ObservationIgnored private var rng: SeededRNG
    private let saveURL: URL

    init(saveURL: URL = GameModel.defaultSaveURL()) {
        self.saveURL = saveURL
        rng = SeededRNG(seed: UInt64.random(in: 0...UInt64.max))
        state = GameModel.loadOrStartNew(from: saveURL)
    }

    /// The saved game, or a new one. A file that exists but cannot be read is kept beside it as `.corrupt`
    /// instead of being overwritten by the first save.
    nonisolated private static func loadOrStartNew(from url: URL) -> GameState {
        guard let data = try? Data(contentsOf: url) else {
            return GameState.newGame()
        }
        if let saved = try? JSONDecoder().decode(GameState.self, from: data) {
            return saved
        }
        let corrupt = url.appendingPathExtension("corrupt")
        try? FileManager.default.removeItem(at: corrupt)
        try? FileManager.default.moveItem(at: url, to: corrupt)
        return GameState.newGame()
    }

    nonisolated static func defaultSaveURL() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("mergevale-save.json")
    }

    /// A tap: with a cell already picked, moves the picked piece here. Otherwise a generator spawns and an item is picked.
    func tapCell(_ c: Coord) {
        if let from = selected {
            selected = nil
            if from != c {
                report(state.move(from: from, to: c))
            }
            return
        }
        switch state.board[c] {
        case .some(.generator):
            var generatorRNG = rng
            let result = state.tap(c, rng: &generatorRNG)
            rng = generatorRNG
            if result == .boardFull {
                show(.boardFull, "The board is full. Merge or move pieces to make room.")
            } else {
                save()
            }
        case .some(.item):
            selected = c
        case .none:
            break
        }
    }

    /// Picks up any piece, generators included, so the next tap moves it. Used by long press and VoiceOver.
    func pick(_ c: Coord) {
        guard state.board[c] != nil else { return }
        selected = c
    }

    /// The end of a drag from `a` to `b`.
    func drop(from a: Coord, to b: Coord) {
        selected = nil
        report(state.move(from: a, to: b))
    }

    func newGame() {
        state = GameState.newGame()
        selected = nil
        notice = nil
        save()
    }

    /// Clears the notice `id` when it is still the one shown. A newer notice is left alone.
    func dismissNotice(id: Int) {
        if notice?.id == id {
            notice = nil
        }
    }

    private func show(_ kind: Notice.Kind, _ text: String) {
        noticeCount += 1
        notice = Notice(id: noticeCount, kind: kind, text: text)
    }

    private func report(_ result: MoveResult) {
        switch result {
        case .merged(_, let item, let isNew):
            if item.isTopTier {
                show(.readyForTown, "\(item.name) is ready for the town.")
            } else if isNew {
                show(.newPiece, "New piece: \(item.name)!")
            }
        case .nothing, .moved, .swapped:
            break
        }
        if result != .nothing {
            save()
        }
    }

    private func save() {
        do {
            try FileManager.default.createDirectory(
                at: saveURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            let data = try JSONEncoder().encode(state)
            try data.write(to: saveURL, options: .atomic)
        } catch {
            show(.saveFailed, "Could not save the game.")
        }
    }
}
