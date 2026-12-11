# Mergevale handoff

Written 2026-12-11 at the end of the claude.ai session that planned and started Mergevale. A new Claude Code session should read this first, then `README.md`, the spec and the Phase 1 plan in `docs/superpowers/`.

## What Mergevale is

A free iPhone merge game by Dune Water Studio. Tap generators for pieces, merge two of a kind into the next tier; the top tier of each chain is placed in a town, which is built only from merged pieces. Energy, generator cooldowns, producer timers and build timers set session length; the store sells skips. Full plan with sources: the Claude Doc "Mergevale game plan" (claude.ai).

## Decisions made by Flynn (2026-12-10)

- Merge game where merged pieces build a **town** (not a farm or a base).
- Merge **2 into 1**.
- Reuse **TileStride's iOS setup** (repo `Fkavo6/wendway`): SwiftUI, iOS 17+, iPhone, portrait, XcodeGen, pure Swift core package, same Apple team.
- Name **Mergevale**. mergevale.com showed as free on 2026-12-10; not bought as of this note. Name risk: Merge Valley (a town merge game on the App Store, and a UK trademark filing in class 9) and Merge Ville sound close. A USPTO search and a lawyer's view were not done.
- Not wanted: slide-out puzzle games.

## Current state

- Branch `phase-1-board-prototype`, nothing merged to `main` yet.
- Phase 1 (board prototype) is written: 7 x 9 board, Tool shed and Quarry cart generators, Lumber and Stone chains (6 tiers each), drag or tap-then-tap to move, merge, swap; long press or the VoiceOver action picks up a generator; autosave to JSON.
- **Verified:** core package, 34 tests, 0 failures, on GitHub Actions (ubuntu-24.04, `core-tests` workflow), 2026-12-11.
- **Not verified:** the SwiftUI app has never been compiled. Nobody has run it in the simulator. Placeholder art (SF Symbols, flat colors), system fonts.

## Next steps

1. `cd Packages/MergevaleCore && swift test` on the Mac (expect 34 passing).
2. `xcodegen generate`, then build for an iPhone simulator (`xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,name=<a simulator from xcrun simctl list devices>' build`). Fix any compile errors with the smallest change; rerun core tests after.
3. Flynn plays it in the simulator: spawn, merge up to a Timber wall, quit, relaunch, board is the same (Phase 1 plan task T6).
4. Then the phase check: 5 outside testers reach a top tier piece and want to keep going.
5. Phase 2 (board to town) gets its own plan in `docs/superpowers/plans/` and its own branch.

## How Flynn works

- One step per turn when he has to act: where it runs, the exact command, expected output, "reply with the output".
- At a hiccup: 2 to 4 options, recommended first.
- Ask before pushing, merging, deleting or spending. Commits end with the Co-Authored-By trailer.
- No em dashes or en dashes in docs or comments. Design: "a little less generic", free fonts; ask whether Dewpoint's font taste applies here.
