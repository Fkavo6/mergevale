# Mergevale

An iPhone merge game by Dune Water Studio. Tap generators for pieces, merge two of a kind into the next tier, and place the top pieces in your town. Phase 1 is the merge board only: two generators (Tool shed, Quarry cart), two chains (Lumber, Stone), no energy, town or store yet.

Design spec: `docs/superpowers/specs/2026-12-10-mergevale-design.md`. Phase 1 plan: `docs/superpowers/plans/2026-12-10-phase-1-board-prototype.md`.

## Layout

Same setup as TileStride.

- `Packages/MergevaleCore/` pure Swift package: catalog, board, generators, moves, saving. No UI imports.
- `App/` the SwiftUI app (iOS 17+, iPhone, portrait).
- `AppTests/` app tests (the game model and its notices), run on an iPhone simulator.
- `project.yml` XcodeGen spec. `Mergevale.xcodeproj` and `App/Info.plist` are generated and not committed.
- `.github/workflows/core-tests.yml` runs the core tests on Linux.

## Commands

Requires Xcode and XcodeGen (`brew install xcodegen`).

```
cd Packages/MergevaleCore && swift test
cd ../.. && xcodegen generate
xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,name=iPhone 18 Pro' -derivedDataPath .build/dd build
xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,name=iPhone 18 Pro' -derivedDataPath .build/dd test
open Mergevale.xcodeproj
```

If two simulators share a name, use `id=<UDID>` from `xcrun simctl list devices` in place of `name=...`.

In Xcode, pick an iPhone simulator and press Run.

## How to play (phase 1)

- Tap the Tool shed or the Quarry cart: a piece drops into the nearest empty cell.
- Drag a piece onto an equal piece to merge them into the next tier. Drag onto an empty cell to move, onto anything else to swap.
- No dragging needed: tap a piece, then tap where it should go.
- Six tiers per chain. The top tiers (Timber wall, Stone foundation) get a gold border: they are ready for the town (phase 2).
- A banner just above the board says when a piece is ready for the town, when a piece is new, or when the board is full. It stays for 3 seconds, even while you keep playing, and VoiceOver reads it out.
- The game saves after every change.
