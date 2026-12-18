### Task 1: Branch and core pair finder

**Files:**
- Modify: `Packages/MergevaleCore/Sources/MergevaleCore/Board.swift` (append after line 150, the closing brace of `struct Board` and the end of the file)
- Test: `Packages/MergevaleCore/Tests/MergevaleCoreTests/BoardTests.swift` (lines 60 to 68: the last test and the class's closing brace)

- [ ] **Step 0: Check Flynn's answers to spec section 2.1**

Open `docs/superpowers/specs/2026-12-13-phase-5-polish-and-story-design.md` section 2.1. Each of items 1 to 6 must have Flynn's answer recorded. If any answer differs from the recommended option, stop and revise the affected tasks first: 7 and 16 (gear, Start over, Music switch), 11 and 14 (send to town), 12 (dust puff), 4 and 13 (level card), 2 (clock hold refusal). If no answers are recorded, stop: nothing in 5A is built before them.

- [ ] **Step 1: Create the branch**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git switch phase-5 && git switch -c phase-5a
```

Expected: `Already on 'phase-5'` (or `Switched to branch 'phase-5'`), then `Switched to a new branch 'phase-5a'`.

- [ ] **Step 2: Write the failing tests**

In `BoardTests.swift`, replace the last test and the closing brace (lines 60 to 68) so the new tests sit at the end of the class.

Before:

```swift
    func testNearestEmptyIsNilOnAFullBoard() {
        var board = Board()
        for c in Board.allCoords {
            board[c] = .item(Item(chain: .lumber, tier: 1))
        }
        XCTAssertEqual(board.emptyCount, 0)
        XCTAssertNil(board.nearestEmpty(to: Coord(3, 4)))
    }
}
```

After:

```swift
    func testNearestEmptyIsNilOnAFullBoard() {
        var board = Board()
        for c in Board.allCoords {
            board[c] = .item(Item(chain: .lumber, tier: 1))
        }
        XCTAssertEqual(board.emptyCount, 0)
        XCTAssertNil(board.nearestEmpty(to: Coord(3, 4)))
    }

    // MARK: The first mergeable pair (the idle nudge, phase 5 spec section 4.1)

    func testFirstMergeablePairOnANewGameIsTheTwoTwigs() {
        XCTAssertEqual(
            GameState.newGame().board.firstMergeablePair(),
            MergeablePair(first: Coord(2, 4), second: Coord(4, 4))
        )
    }

    func testFirstMergeablePairStartsFromTheEarliestCellInReadingOrder() {
        var board = Board()
        let twig = Item(chain: .lumber, tier: 1)
        let pebble = Item(chain: .stone, tier: 1)
        board[Coord(3, 2)] = .item(twig)
        board[Coord(4, 2)] = .item(twig)
        board[Coord(6, 1)] = .item(pebble)
        board[Coord(0, 5)] = .item(pebble)
        // The Pebble at (6, 1) comes first in reading order, so its pair wins over the two Twigs side by side.
        XCTAssertEqual(board.firstMergeablePair(), MergeablePair(first: Coord(6, 1), second: Coord(0, 5)))
    }

    func testFirstMergeablePairTakesTheFirstLaterPartnerInReadingOrder() {
        var board = Board()
        let clay = Item(chain: .roofing, tier: 1)
        board[Coord(1, 0)] = .item(clay)
        board[Coord(4, 6)] = .item(clay)
        board[Coord(2, 3)] = .item(clay)
        XCTAssertEqual(board.firstMergeablePair(), MergeablePair(first: Coord(1, 0), second: Coord(2, 3)))
    }

    func testFirstMergeablePairSkipsGenerators() {
        var board = Board()
        board[Coord(0, 0)] = .generator(Generator(chain: .lumber))
        board[Coord(1, 0)] = .generator(Generator(chain: .lumber))
        XCTAssertNil(board.firstMergeablePair())
    }

    func testFirstMergeablePairSkipsBreadBaskets() {
        var board = Board()
        board[Coord(0, 0)] = .basket(Basket(pieces: 2))
        board[Coord(1, 0)] = .basket(Basket(pieces: 2))
        XCTAssertNil(board.firstMergeablePair())
    }

    func testFirstMergeablePairSkipsTopTierPieces() {
        var board = Board()
        let wall = Item(chain: .lumber, tier: 6)
        let brick = Item(chain: .stone, tier: 3)
        board[Coord(0, 0)] = .item(wall)
        board[Coord(1, 0)] = .item(wall)
        XCTAssertNil(board.firstMergeablePair(), "two top tier pieces do not merge")
        board[Coord(5, 7)] = .item(brick)
        board[Coord(6, 8)] = .item(brick)
        XCTAssertEqual(board.firstMergeablePair(), MergeablePair(first: Coord(5, 7), second: Coord(6, 8)))
    }

    func testFirstMergeablePairIsNilWhenNoTwoPiecesMerge() {
        var board = Board()
        XCTAssertNil(board.firstMergeablePair(), "an empty board")
        board[Coord(3, 4)] = .item(Item(chain: .lumber, tier: 1))
        XCTAssertNil(board.firstMergeablePair(), "a lone Twig")
        board[Coord(4, 4)] = .item(Item(chain: .lumber, tier: 2))
        XCTAssertNil(board.firstMergeablePair(), "a Twig and a Plank are different tiers")
        board[Coord(5, 4)] = .item(Item(chain: .stone, tier: 1))
        XCTAssertNil(board.firstMergeablePair(), "a Twig and a Pebble are different chains")
    }

    func testFirstMergeablePairFindsAPairSplitFarApart() {
        var board = Board()
        let bud = Item(chain: .garden, tier: 1)
        board[Coord(0, 0)] = .item(bud)
        board[Coord(6, 8)] = .item(bud)
        XCTAssertEqual(board.firstMergeablePair(), MergeablePair(first: Coord(0, 0), second: Coord(6, 8)))
    }

    func testFirstMergeablePairSkipsALonePieceBeforeALaterPair() {
        var board = Board()
        let wheat = Item(chain: .bakery, tier: 1)
        let pebble = Item(chain: .stone, tier: 1)
        board[Coord(0, 0)] = .item(wheat)
        board[Coord(3, 3)] = .item(pebble)
        board[Coord(5, 7)] = .item(pebble)
        XCTAssertEqual(board.firstMergeablePair(), MergeablePair(first: Coord(3, 3), second: Coord(5, 7)))
    }
}
```

- [ ] **Step 3: Run the tests and see them fail**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale/Packages/MergevaleCore && swift test --filter BoardTests
```

Expected: the build fails with `error: cannot find 'MergeablePair' in scope` and `error: value of type 'Board' has no member 'firstMergeablePair'`.

- [ ] **Step 4: Write the pair finder**

Append to the end of `Board.swift`, after line 150. Add no import: the core runs on Linux CI.

```swift
/// Two cells whose items merge with each other, for the idle nudge (phase 5 spec section 4.1).
public struct MergeablePair: Hashable, Sendable {
    /// The pair's cell that comes first in reading order.
    public let first: Coord
    /// The later cell, holding an item equal to the one in `first`.
    public let second: Coord

    public init(first: Coord, second: Coord) {
        self.first = first
        self.second = second
    }
}

extension Board {
    /// The first two cells, in reading order, whose items merge: the earliest cell holding an item below the top tier that
    /// has an equal item later on the board, paired with the first such later cell. Generators and bread baskets never
    /// merge, so they are skipped. Nil when no two items merge. Used by the idle nudge (phase 5 spec section 4.1).
    public func firstMergeablePair() -> MergeablePair? {
        let coords = Board.allCoords
        for (index, first) in coords.enumerated() {
            guard case .item(let item)? = self[first], !item.isTopTier else { continue }
            if let second = coords[(index + 1)...].first(where: { self[$0] == .item(item) }) {
                return MergeablePair(first: first, second: second)
            }
        }
        return nil
    }
}
```

- [ ] **Step 5: Run the tests and see them pass**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale/Packages/MergevaleCore && swift test --filter BoardTests
```

Expected: `Executed 16 tests, with 0 failures` (7 old and 9 new). Then run the whole core suite:

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale/Packages/MergevaleCore && swift test
```

Expected: `Executed 282 tests, with 0 failures` (273 before this task). These were the results on 2026-12-13 in a scratch copy of phase-5 with this exact code.

- [ ] **Step 6: Commit**

```bash
cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git add Packages/MergevaleCore/Sources/MergevaleCore/Board.swift Packages/MergevaleCore/Tests/MergevaleCoreTests/BoardTests.swift && git commit -m "Core: find the first mergeable pair for the idle nudge" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>" -m "Claude-Session: https://claude.ai/code/session_01D2hRLCfr1EYdscNGXVKJP1"
```

---

