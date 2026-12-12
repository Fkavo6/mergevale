# Mergevale

An iPhone merge game by Dune Water Studio. Tap generators for pieces, merge two of a kind into the next tier, and place the top pieces in your town. Phase 2A adds the town: three generators (Tool shed, Clay pit, Quarry cart), three chains (Lumber, Stone, Roofing), and a Town screen where top pieces build cottages that earn coins for road. No energy or store yet.

Design spec: `docs/superpowers/specs/2026-12-10-mergevale-design.md`. Phase 1 plan: `docs/superpowers/plans/2026-12-10-phase-1-board-prototype.md`. Phase 2A spec and plan: `docs/superpowers/specs/2026-12-11-phase-2a-town-design.md`, `docs/superpowers/plans/2026-12-11-phase-2a-town.md`.

## Layout

Same setup as TileStride.

- `Packages/MergevaleCore/` pure Swift package: catalog, board, generators, moves, the town (buildings, roads, earning, storage, coins) and saving, including loading phase 1 saves. No UI imports.
- `App/` the SwiftUI app (iOS 17+, iPhone, portrait). `App/Resources/` holds the bundled fonts (SIL Open Font License texts beside them) and the asset catalog.
- `Art/` the cartoon drawings as SVG (`pieces.svg` for Lumber, generators and the soft shading filter; `stone.svg` for Stone; `roofing.svg` for Roofing and the Clay pit; `town.svg` for the cottage and the coin). `tools/art/` renders them, the lumberyard scene and the app icon (`icon.mjs`, drawn from the cottage) into the asset catalog.
- `AppTests/` app tests (the game model, its town actions and notices, art names, that every picture and font is bundled, text contrast), run on an iPhone simulator.
- `project.yml` XcodeGen spec. `Mergevale.xcodeproj` and `App/Info.plist` are generated and not committed.
- `.github/workflows/core-tests.yml` runs the core tests on Linux.
- `docs/RELEASING.md` the TestFlight steps and the run log of each build.

## Commands

Requires Xcode and XcodeGen (`brew install xcodegen`).

```
cd Packages/MergevaleCore && swift test
cd ../.. && xcodegen generate
xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,name=iPhone 18 Pro' -derivedDataPath .build/dd build
xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,name=iPhone 18 Pro' -derivedDataPath .build/dd test
open Mergevale.xcodeproj
```

After changing a drawing in `Art/` or the scene in `tools/art/scene.mjs`, render the pictures again (needs Node and Google Chrome; `--style ink` gives the outlined look instead of the soft one):

```
node tools/art/export.mjs
```

`--icon-only` renders just the app icon (`--icon vale|coins|tile` picks the variant shown in `docs/design/icon-preview.html`).

If two simulators share a name, use `id=<UDID>` from `xcrun simctl list devices` in place of `name=...`.

In Xcode, pick an iPhone simulator and press Run.

## How to play (phase 1)

- Tap the Tool shed or the Quarry cart: a piece drops into the nearest empty cell.
- Drag a piece onto an equal piece to merge them into the next tier. Drag onto an empty cell to move, onto anything else to swap.
- No dragging needed: tap a piece, then tap where it should go.
- Six tiers per chain. The top tiers (Timber wall, Stone foundation) get a gold border: they are ready for the town (phase 2).
- A banner just above the board says when a piece is ready for the town, when a piece is new, or when the board is full. It stays for 3 seconds, even while you keep playing, and VoiceOver reads it out.
- The game saves after every change.

## The town (phase 2A)

- The bar at the bottom switches between Board and Town.
- Tap a top tier piece on the board, then Send to town in the panel above the board: it goes into storage (6 slots).
- On the Town screen, tap Build and choose the cottage, then tap where its top left corner goes. Tap a part in storage, then the blueprint, or drag the part onto it. The fourth part finishes the cottage with 20 coins waiting.
- A cottage earns 10 coins an hour while it touches a road on a side, up to 30 waiting. Tap the bubble or the cottage to collect.
- The Shop sells road tiles for 5 coins. Tap Road, then grass to lay road or a road to lift it.
- Tap or long press a building, then a tile, to move it, or drag it. An empty blueprint can be removed.
- A phase 1 save loads with its board unchanged and the Clay pit added near the other generators.
