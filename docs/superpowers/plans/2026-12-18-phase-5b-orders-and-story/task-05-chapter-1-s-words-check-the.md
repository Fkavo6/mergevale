### Task 5: Chapter 1's words: check the new lines, then the text file and its loader

**Files:**
- Create: `App/Model/StoryText.swift`, `App/Resources/Story/chapter-1.json`, `docs/story/chapter-1-new-lines-check.md`
- Create (tests): `AppTests/StoryTextTests.swift`

Everything the villagers say, in one JSON file, and the type that reads it. Approved lines are word for word from `docs/story/chapter-1-cast-poster.md`. The rest is the "text still to write" of spec 5.3 (the closing scene, the welcome back, the tutorial, three filler lines for each villager). The spec asks for the same web and store check for these as for the approved lines, before they go in, so the check is Step 1 and the file is committed after it.

- [ ] **Step 1: Check the new lines on the web and in the stores.** Start two Haiku agents (`model: "haiku"`), one for lines 1 to 20 and one for lines 21 to 39 of this list, with this brief:

> Check lines written for a small iPhone game against what already exists. For each line: search the web for the exact line in quotes, and once for its most telling part with the words game, film or book. Skip the speakers' names; they were checked before. Use at most two searches a line, standard mode. Report only hits where the same sentence, or nearly the same one, is a known line from a game, film, book, song or ad, with the page's address and whether you opened the page or only saw the search snippet. Say how many lines you searched and which you skipped. An everyday phrase that many people say is not a hit. Never call a line original. Put nothing about the user, the project or the game's name in a search.

1. Tansy, welcomeBack: "There you are. The town kept your place."
2. Tansy, welcomeBack: "I put a poster up while you were out. Eight lines, and you've made some of them true already."
3. Tansy, welcomeBack: "Everyone has a copy now. They'll each want a word."
4. Caption, bell: "The bell rings."
5. Otto, posterTrue: "Then that's the last line. I've put my pencil away."
6. Tansy, posterTrue: "All eight. Nobody has ever read one back to me before."
7. Mavis, posterTrue: "One more reply. It came folded around another of yours."
8. Otto, posterTrue: "Someone has been at it with a pencil."
9. Tansy, posterTrue: "Ah. I may have printed a second valley."
10. Caption, the circled line on the second poster: "A footbridge at the crossing"
11. Mavis, order: "The inn down the road is one short."
12. Mavis, order: "I'll tie it on behind the mailbag."
13. Mavis, order: "Two replies asked after it."
14. Tansy, order: "The print cart squeaks on the left side."
15. Tansy, order: "I'm making a rack for the wet proofs."
16. Tansy, order: "I measured it twice this time."
17. Otto, order: "I've kept a line open for it."
18. Otto, order: "I'd like to check it against the last."
19. Otto, order: "No hurry. I've written down Tuesday."
20. Ada, order: "The next batch won't wait for me."
21. Ada, order: "Somebody finished the last one."
22. Ada, order: "I'll know by the smell if it's right."
23. Len, order: "A carter asked for it by name."
24. Len, order: "There's a gap on the second shelf."
25. Len, order: "I'll weigh it and pay you fair."
26. Bryn, order: "There's a bare patch by the path."
27. Bryn, order: "People slow down where something's growing."
28. Bryn, order: "The bees have been past twice."
29. Tansy, tutorial: "Tap the Tool shed. That's where our wood comes from."
30. Tansy, tutorial: "Drag a Twig onto its twin. Two alike make one better."
31. Tansy, tutorial: "Mavis is after a Plank. Hand it over and she'll pay you."
32. Tansy, tutorial: "Mavis is after a Plank. Tap the Tool shed and merge two Twigs."
33. Tansy, tutorial: "Keep putting twins together. The sixth size is a town piece."
34. Tansy, tutorial: "That one's for the town. Tap it, then Send to town."
35. Tansy, tutorial: "Open the Town tab and tap Build. The cottage goes first."
36. Tansy, tutorial: "Tap Build. The cottage goes first."
37. Tansy, tutorial: "That one goes in the cottage. Open the Town tab."
38. Tansy, tutorial: "Tap a piece below, then the cottage plan."
39. Tansy, tutorial: "A cottage takes four pieces. Make the next one."

Also run three store checks yourself or through one of the agents, for the lines a player could quote: "A footbridge at the crossing", "I may have printed a second valley" and "The town kept your place" in the App Store search API (`https://itunes.apple.com/search?entity=software&country=us&term=...`) and Steam's (`https://store.steampowered.com/api/storesearch/?term=...&cc=us&l=en`). Both answered on 2026-12-18.

Write the result to `docs/story/chapter-1-new-lines-check.md`: the date, what was searched and how, each hit, what was done about it, and the sentence "No match found means only that: in the places listed." Keep it under 40 lines.

If a line is a known line from somewhere else, replace it with a new one in the same voice, of the same length or shorter, search that one too, and change it in the JSON block of Step 4 before that step puts the file in. Lines named in a test: the tests quote only approved lines, "Tap Build. The cottage goes first.", and later (Task 14) "Drag a Twig onto its twin. Two alike make one better.", "Open the Town tab and tap Build. The cottage goes first." and "A cottage takes four pieces. Make the next one."; change those tests with the line. Task 14's tests are not in the repo yet: change the quote in that task's file, in the same folder as this one, and commit that file with this task.

- [ ] **Step 2: The tests first.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-05-chapter-1-s-words-check-the.md --tests`

**Create `AppTests/StoryTextTests.swift`:**

```swift
import MergevaleCore
import XCTest
@testable import Mergevale

/// Chapter 1's text file has every line the story asks for, within the spec's limits (phase 5 spec sections 5.1 to 5.4).
final class StoryTextTests: XCTestCase {
    private let text = StoryText.chapter1

    private var everyLine: [String] {
        text.scenes.values.flatMap { $0.beats.map(\.text) }
            + text.orders.values.flatMap { [$0.story] + $0.fillers }
            + text.tutorial.values.flatMap { [$0.goal, $0.line, $0.lineInTown, $0.lineWhileMissing].compactMap { $0 } }
            + [text.secondPosterLine]
    }

    func testEverySceneHasItsLines() throws {
        XCTAssertEqual(Set(text.scenes.keys), Set(StoryScene.allCases.map(\.rawValue)))
        for scene in StoryScene.allCases {
            let written = try XCTUnwrap(text.scenes[scene.rawValue])
            let spoken = written.beats.filter { $0.who != nil }
            XCTAssertTrue((1...(scene == .posterTrue ? 8 : 3)).contains(spoken.count), "\(scene) has \(spoken.count) lines")
            for beat in spoken {
                XCTAssertTrue(written.cast.contains(try XCTUnwrap(beat.who)), "\(scene): a speaker is not on stage")
                XCTAssertNotNil(beat.face, "\(scene): \(beat.text)")
            }
        }
    }

    func testOnlyTheBellSceneRings() {
        let ringing = text.scenes.filter { $0.value.beats.contains { $0.bell == true } }.keys
        XCTAssertEqual(Array(ringing), ["bell"])
        XCTAssertEqual(text.scenes["bell"]?.beats.first { $0.bell == true }?.text, "The bell rings.")
        XCTAssertNil(text.scenes["bell"]?.beats.first { $0.bell == true }?.who, "a caption, so it works with the sound off")
    }

    func testEveryVillagerHasAStoryLineAndThreeFillers() throws {
        XCTAssertEqual(Set(text.orders.keys), Set(Villager.allCases.map(\.rawValue)))
        for villager in Villager.allCases {
            let lines = try XCTUnwrap(text.orders[villager.rawValue])
            XCTAssertEqual(lines.fillers.count, 3)
            for line in [lines.story] + lines.fillers {
                XCTAssertTrue(line.hasPrefix("One {piece}, please. "), line)
            }
        }
    }

    func testEveryTutorialStepHasItsWords() {
        XCTAssertEqual(Set(text.tutorial.keys), Set(TutorialStep.allCases.map(\.rawValue)))
        XCTAssertEqual(text.goal(for: .handOverPlank), "Hand Mavis her Plank")
        XCTAssertNotEqual(
            text.line(for: .handOverPlank, pieceMissing: true), text.line(for: .handOverPlank, pieceMissing: false)
        )
        XCTAssertEqual(
            text.line(for: .mergeTwigs, pieceMissing: true), text.line(for: .mergeTwigs, pieceMissing: false)
        )
        XCTAssertNil(text.goal(for: .fillBlueprint), "the Goal card names the next part itself")
        XCTAssertNil(text.lineInTown(for: .mergeTwigs, pieceMissing: false), "done on the board")
        XCTAssertEqual(text.lineInTown(for: .placeBlueprint, pieceMissing: false), "Tap Build. The cottage goes first.")
        XCTAssertEqual(
            text.lineInTown(for: .fillBlueprint, pieceMissing: true), text.line(for: .fillBlueprint, pieceMissing: true)
        )
    }

    func testLinesNameThePiece() {
        var g = GameState.newGame()
        g.discovered.insert(Item(chain: .stone, tier: 6))
        XCTAssertEqual(
            text.beats(for: .firstTopPiece, in: g).first?.text, "That Stone foundation goes straight to the cottage plan."
        )
        let story = Order(id: 1, villager: .mavis, item: Item(chain: .lumber, tier: 2), coins: 2, kind: .story)
        XCTAssertEqual(text.line(for: story), "One Plank, please. The innkeeper's reply shelf has given way again.")
        let lines = (3...5).map { id in
            text.line(for: Order(id: id, villager: .ada, item: Item(chain: .bakery, tier: 3), coins: 4, kind: .filler))
        }
        XCTAssertEqual(Set(lines).count, 3, "filler lines take turns")
        XCTAssertTrue(lines.allSatisfy { $0.hasPrefix("One Dough, please. ") })
    }

    /// No placeholder is left over, no dash longer than a hyphen, and no line names the game (spec section 2.2, item 9).
    func testEveryLineIsClean() {
        for line in everyLine {
            let filled = line.replacingOccurrences(of: "{piece}", with: "")
            XCTAssertFalse(filled.contains("{") || filled.contains("}"), line)
            XCTAssertFalse(line.contains("\u{2013}") || line.contains("\u{2014}"), line)
            XCTAssertFalse(line.localizedCaseInsensitiveContains("mergevale"), line)
            XCTAssertFalse(line.localizedCaseInsensitiveContains("printwick"), line)
            XCTAssertLessThanOrEqual(line.count, 100, line)
        }
    }
}
```

- [ ] **Step 3: See them fail.** `xcodegen generate -q`, then app tests `StoryTextTests`.

Expected: the build fails; one of the errors is `cannot find 'StoryText' in scope`.

- [ ] **Step 4: The code.** `python3 tools/session/plan_code.py docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-05-chapter-1-s-words-check-the.md --code`

**Create `App/Model/StoryText.swift`:**

```swift
import Foundation
import MergevaleCore

/// Every word the villagers say in chapter 1, read from `App/Resources/Story/chapter-1.json`, so a line can change without
/// touching code (phase 5 spec section 8). The core decides when a scene plays; this file only says what is said.
/// `{piece}` in a line stands for a piece's name.
struct StoryText: Decodable, Equatable {
    /// The face a portrait wears while it speaks.
    enum Face: String, Codable, CaseIterable {
        case calm, happy, worried
    }

    /// The picture behind a scene.
    enum Place: String, Codable, CaseIterable {
        case meadow, townHall
    }

    /// Something shown in front of the portraits.
    enum Prop: String, Codable {
        /// Tansy's other poster, folded, with one line circled in pencil: the hook for chapter 2.
        case secondPoster
    }

    /// One tap's worth of a scene: a spoken line, or a caption when nobody speaks.
    struct Beat: Codable, Equatable {
        /// Nil for a caption.
        var who: Villager?
        var face: Face?
        var text: String
        /// True where the Town Hall bell sounds.
        var bell: Bool?
        var prop: Prop?
    }

    struct SceneText: Codable, Equatable {
        let place: Place
        /// The villagers on stage, in the order they stand.
        let cast: [Villager]
        let beats: [Beat]
    }

    struct OrderText: Codable, Equatable {
        let story: String
        let fillers: [String]
    }

    struct TutorialText: Codable, Equatable {
        /// The step in a few words, for the Goal card. Nil where the card's own next part says it better: which piece the
        /// cottage waits for.
        let goal: String?
        /// What Tansy says above the board.
        let line: String
        /// What she says on the Town tab, for the steps done there.
        let lineInTown: String?
        /// What she says while the piece the step needs is missing.
        let lineWhileMissing: String?
    }

    let scenes: [String: SceneText]
    /// The circled line on the second poster.
    let secondPosterLine: String
    let orders: [String: OrderText]
    let tutorial: [String: TutorialText]

    /// Chapter 1 from the app's bundle. `StoryTextTests` checks that it reads and has every line, so a build that passed its
    /// tests always has it.
    static let chapter1: StoryText = {
        guard let url = Bundle.main.url(forResource: "chapter-1", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let text = try? JSONDecoder().decode(StoryText.self, from: data) else {
            fatalError("chapter-1.json is missing or cannot be read")
        }
        return text
    }()

    /// The beats of `scene`, with the piece just made named in them.
    func beats(for scene: StoryScene, in state: GameState) -> [Beat] {
        let piece = state.firstTopPiece?.name ?? "piece"
        return (scenes[scene.rawValue]?.beats ?? []).map { beat in
            var named = beat
            named.text = beat.text.replacingOccurrences(of: "{piece}", with: piece)
            return named
        }
    }

    /// What the villager says with `order`. Filler lines take turns by the order's number, so one order always says the same.
    func line(for order: Order) -> String {
        guard let text = orders[order.villager.rawValue] else { return "One \(order.item.name), please." }
        let line = order.kind == .story || text.fillers.isEmpty ? text.story : text.fillers[order.id % text.fillers.count]
        return line.replacingOccurrences(of: "{piece}", with: order.item.name)
    }

    /// The tutorial step in a few words, for the Goal card. Nil where the card's own next part says it.
    func goal(for step: TutorialStep) -> String? {
        tutorial[step.rawValue]?.goal
    }

    /// What Tansy says above the board for `step`. `pieceMissing` is true while the piece the step needs is not there:
    /// Mavis's Plank, or a piece the cottage takes.
    func line(for step: TutorialStep, pieceMissing: Bool) -> String {
        guard let text = tutorial[step.rawValue] else { return "" }
        return pieceMissing ? text.lineWhileMissing ?? text.line : text.line
    }

    /// What she says on the Town tab, nil for a step that is done on the board.
    func lineInTown(for step: TutorialStep, pieceMissing: Bool) -> String? {
        guard let text = tutorial[step.rawValue], let line = text.lineInTown else { return nil }
        return pieceMissing ? text.lineWhileMissing ?? line : line
    }
}
```

**Create `App/Resources/Story/chapter-1.json`:**

```json
{
  "scenes": {
    "welcomeBack": {
      "place": "meadow",
      "cast": ["tansy"],
      "beats": [
        { "who": "tansy", "face": "happy", "text": "There you are. The town kept your place." },
        { "who": "tansy", "face": "calm", "text": "I put a poster up while you were out. Eight lines, and you've made some of them true already." },
        { "who": "tansy", "face": "happy", "text": "Everyone has a copy now. They'll each want a word." }
      ]
    },
    "arrival": {
      "place": "meadow",
      "cast": ["tansy", "mavis"],
      "beats": [
        { "who": "tansy", "face": "happy", "text": "I printed the town. You build it." },
        { "who": "mavis", "face": "calm", "text": "Oh, good. You're here. The baker's asked which turning." },
        { "who": "tansy", "face": "worried", "text": "This one. I'm quite sure now." }
      ]
    },
    "firstTopPiece": {
      "place": "meadow",
      "cast": ["tansy", "otto"],
      "beats": [
        { "who": "tansy", "face": "happy", "text": "That {piece} goes straight to the cottage plan." },
        { "who": "otto", "face": "calm", "text": "I came for the bell." }
      ]
    },
    "bakerArrives": {
      "place": "meadow",
      "cast": ["ada", "tansy"],
      "beats": [
        { "who": "ada", "face": "happy", "text": "A door and a place for the flour. That'll do." },
        { "who": "ada", "face": "calm", "text": "The finest bread in three valleys. I see you've left me room to improve." },
        { "who": "tansy", "face": "worried", "text": "The poster says a bakery. The poster is never wrong. Mostly." }
      ]
    },
    "secondCottageStarted": {
      "place": "meadow",
      "cast": ["otto", "tansy"],
      "beats": [
        { "who": "otto", "face": "calm", "text": "One site, one builder." },
        { "who": "tansy", "face": "happy", "text": "We can get pieces ready for the next one." }
      ]
    },
    "shopkeeperArrives": {
      "place": "meadow",
      "cast": ["len", "tansy"],
      "beats": [
        { "who": "len", "face": "calm", "text": "A cottage on the road earns coins. Off the road, folks walk right by." },
        { "who": "len", "face": "happy", "text": "I've brought the small scale. We can grow into the other one." }
      ]
    },
    "firstLoaf": {
      "place": "meadow",
      "cast": ["ada"],
      "beats": [
        { "who": "ada", "face": "happy", "text": "There's the first loaf." },
        { "who": "ada", "face": "calm", "text": "Put the first loaf here. The heel's yours." }
      ]
    },
    "ovenPlaced": {
      "place": "meadow",
      "cast": ["ada"],
      "beats": [
        { "who": "ada", "face": "happy", "text": "That's a good spot for the oven." }
      ]
    },
    "gardenerArrives": {
      "place": "meadow",
      "cast": ["bryn", "tansy"],
      "beats": [
        { "who": "bryn", "face": "happy", "text": "I brought my own basket." },
        { "who": "bryn", "face": "calm", "text": "I walked across the meadow twice. So has everybody else, by the look of it." }
      ]
    },
    "firstParkBed": {
      "place": "meadow",
      "cast": ["bryn"],
      "beats": [
        { "who": "bryn", "face": "calm", "text": "Leave that little gap by the path. I'd like a place to stand when we hear the bell." }
      ]
    },
    "warehouseStarted": {
      "place": "meadow",
      "cast": ["len", "otto"],
      "beats": [
        { "who": "len", "face": "worried", "text": "I've got things coming that need to stay dry." },
        { "who": "otto", "face": "calm", "text": "You'll have a roof in an hour." }
      ]
    },
    "townHallStarted": {
      "place": "meadow",
      "cast": ["otto", "tansy"],
      "beats": [
        { "who": "otto", "face": "calm", "text": "Four hours. I've got the bell on the last line." },
        { "who": "tansy", "face": "worried", "text": "I thought you'd put it first." },
        { "who": "otto", "face": "happy", "text": "I read from the top." }
      ]
    },
    "onlyTheBell": {
      "place": "meadow",
      "cast": ["tansy"],
      "beats": [
        { "who": "tansy", "face": "happy", "text": "Nearly there. Only the bell now." }
      ]
    },
    "bell": {
      "place": "townHall",
      "cast": ["otto", "mavis"],
      "beats": [
        { "who": "otto", "face": "calm", "text": "I've allowed a whole line for the bell." },
        { "text": "The bell rings.", "bell": true },
        { "who": "mavis", "face": "happy", "text": "I heard the bell coming up the road. I've brought your first gift." },
        { "who": "otto", "face": "happy", "text": "You take that site. I can mind this one." }
      ]
    },
    "posterTrue": {
      "place": "townHall",
      "cast": ["otto", "mavis", "tansy"],
      "beats": [
        { "who": "mavis", "face": "calm", "text": "I could hear the bell from the other road." },
        { "who": "otto", "face": "happy", "text": "Then that's the last line. I've put my pencil away." },
        { "who": "tansy", "face": "happy", "text": "All eight. Nobody has ever read one back to me before." },
        { "who": "mavis", "face": "calm", "text": "One more reply. It came folded around another of yours." },
        { "who": "otto", "face": "calm", "text": "Someone has been at it with a pencil.", "prop": "secondPoster" },
        { "who": "tansy", "face": "worried", "text": "Ah. I may have printed a second valley.", "prop": "secondPoster" },
        { "who": "tansy", "face": "happy", "text": "I left a little room at the bottom. I thought people might have things to add." }
      ]
    }
  },
  "secondPosterLine": "A footbridge at the crossing",
  "orders": {
    "mavis": {
      "story": "One {piece}, please. The innkeeper's reply shelf has given way again.",
      "fillers": [
        "One {piece}, please. The inn down the road is one short.",
        "One {piece}, please. I'll tie it on behind the mailbag.",
        "One {piece}, please. Two replies asked after it."
      ]
    },
    "tansy": {
      "story": "One {piece}, please. My proof keeps rolling shut.",
      "fillers": [
        "One {piece}, please. The print cart squeaks on the left side.",
        "One {piece}, please. I'm making a rack for the wet proofs.",
        "One {piece}, please. I measured it twice this time."
      ]
    },
    "otto": {
      "story": "One {piece}, please. I need a weight for this page.",
      "fillers": [
        "One {piece}, please. I've kept a line open for it.",
        "One {piece}, please. I'd like to check it against the last.",
        "One {piece}, please. No hurry. I've written down Tuesday."
      ]
    },
    "ada": {
      "story": "One {piece}, please. I'd like to see what we're starting with.",
      "fillers": [
        "One {piece}, please. The next batch won't wait for me.",
        "One {piece}, please. Somebody finished the last one.",
        "One {piece}, please. I'll know by the smell if it's right."
      ]
    },
    "len": {
      "story": "One {piece}, please. I could use a low shelf by the door.",
      "fillers": [
        "One {piece}, please. A carter asked for it by name.",
        "One {piece}, please. There's a gap on the second shelf.",
        "One {piece}, please. I'll weigh it and pay you fair."
      ]
    },
    "bryn": {
      "story": "One {piece}, please. I've found a sunny edge.",
      "fillers": [
        "One {piece}, please. There's a bare patch by the path.",
        "One {piece}, please. People slow down where something's growing.",
        "One {piece}, please. The bees have been past twice."
      ]
    }
  },
  "tutorial": {
    "tapToolShed": {
      "goal": "Tap the Tool shed",
      "line": "Tap the Tool shed. That's where our wood comes from."
    },
    "mergeTwigs": {
      "goal": "Drag two Twigs together",
      "line": "Drag a Twig onto its twin. Two alike make one better."
    },
    "handOverPlank": {
      "goal": "Hand Mavis her Plank",
      "line": "Mavis is after a Plank. Hand it over and she'll pay you.",
      "lineWhileMissing": "Mavis is after a Plank. Tap the Tool shed and merge two Twigs."
    },
    "makeTownPiece": {
      "goal": "Make a first town piece",
      "line": "Keep putting twins together. The sixth size is a town piece."
    },
    "sendToTown": {
      "goal": "Send it to the town",
      "line": "That one's for the town. Tap it, then Send to town."
    },
    "placeBlueprint": {
      "goal": "Put the cottage blueprint down",
      "line": "Open the Town tab and tap Build. The cottage goes first.",
      "lineInTown": "Tap Build. The cottage goes first."
    },
    "fillBlueprint": {
      "line": "That one goes in the cottage. Open the Town tab.",
      "lineInTown": "Tap a piece below, then the cottage plan.",
      "lineWhileMissing": "A cottage takes four pieces. Make the next one."
    }
  }
}
```

- [ ] **Step 5: The same tests pass.** Run Step 3's commands again.

Expected tests in each class, 0 failures: StoryTextTests 6.

- [ ] **Step 6: Everything passes.** All core tests and all app tests (they can run at the same time).

Expected: core 328, app 475, 0 failures.

- [ ] **Step 7: Commit.**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git status --short
git add App/Model/StoryText.swift \
  App/Resources/Story/chapter-1.json \
  AppTests/StoryTextTests.swift \
  docs/story/chapter-1-new-lines-check.md
git commit -m "Chapter 1's lines and their loader; check of the new lines"
git status --short
```

Expected: only the files of this task, then nothing. Add your harness's attribution lines to the commit.

