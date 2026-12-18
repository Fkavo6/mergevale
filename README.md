# Mergevale

An iPhone merge game by Dune Water Studio. Tap generators for pieces, merge two of a kind into the next tier, and place the top pieces in your town. Phase 2A added the town: three generators (Tool shed, Clay pit, Quarry cart), three chains (Lumber, Stone, Roofing), and a Town screen where top pieces build cottages that earn coins for road. Phase 2B adds the bakery: a fourth chain (Bakery: Wheat, Flour, Dough, Loaf, Pastry tray, Bakery oven) with a Flour sack that arrives when the first cottage is finished. The Bakery oven is a 1 by 1 building you place from storage; on a road it bakes a bread basket every 4 hours (it holds 2 and starts with 1). A basket on the board gives 4 tier 2 pieces of the chain the waiting blueprint needs next (walls, then foundation, then roof). The Warehouse is the first new blueprint (3 by 2: 4 Timber walls, 2 Stone foundations, 1 Roof): it is free after 3 finished cottages or 120 coins sooner, and it raises storage from 6 to 16. The shop now sells tier 3 and 4 Lumber, Stone and Roofing pieces from 15 and 30 coins; each buy raises that piece's price by about half (rounded up to 5), and the prices start over on a later calendar date. The board and the town show the quarry scene when the next part is a foundation or a roof, and the lumberyard otherwise. Phase 3A adds builders: a blueprint with every part in is built over time (a cottage in 15 minutes, the Warehouse in an hour; the town's first cottage at once), by one builder at a time. Phase 3B adds the fifth chain, Garden (Bud, Flower, Bouquet, Planter, Flower bed, Park bed), whose Flower basket arrives at town level 2. The town has a level: each finished cottage brings 2 residents and each Park bed placed as decor 5 Charm, and level 2 comes at 6 points, level 3 at 16. Blueprints are earned by level (the Warehouse at 2, the Town Hall at 3, or bought sooner), and the Town Hall (3 by 3, its last part a Park bed) gives a second builder and a daily gift of 25 coins and a bread basket. Phase 4A adds energy: it turns on, full, when the first cottage is finished; each generator tap uses 1, 1 comes back every 2 minutes up to 100, and each new town level fills it. Phase 4B runs every timer on a game clock read from the studio's web site, and asks once whether to send notes when energy is full or a build finishes. No store yet.

Design spec: `docs/superpowers/specs/2026-12-10-mergevale-design.md`. Phase 1 plan: `docs/superpowers/plans/2026-12-10-phase-1-board-prototype.md`. Phase 2A spec and plan: `docs/superpowers/specs/2026-12-11-phase-2a-town-design.md`, `docs/superpowers/plans/2026-12-11-phase-2a-town.md`. Phase 2B spec and plan: `docs/superpowers/specs/2026-12-12-phase-2b-bakery-design.md`, `docs/superpowers/plans/2026-12-12-phase-2b-bakery.md`. Phase 3 spec and plans: `docs/superpowers/specs/2026-12-12-phase-3-builds-and-levels-design.md`, `docs/superpowers/plans/2026-12-12-phase-3a-builder-timers.md`, `docs/superpowers/plans/2026-12-12-phase-3b-garden-levels.md`. Phase 4 spec and plans: `docs/superpowers/specs/2026-12-13-phase-4-energy-and-game-clock-design.md`, `docs/superpowers/plans/2026-12-13-phase-4a-energy.md`, `docs/superpowers/plans/2026-12-13-phase-4b-game-clock.md`.

## Layout

Same setup as TileStride.

- `Packages/MergevaleCore/` pure Swift package: catalog, board, generators, moves, the town (buildings, roads, earning, storage, coins), the oven and bread baskets, blueprints and their goals, the shop's rising prices, builders and build timers, town levels and the daily gift, energy, and saving (save version 6; phase 1, 2A, 2B, 3A and 3B saves still load, and a save with an impossible building is kept aside as `.corrupt`). No UI imports.
- `App/` the SwiftUI app (iOS 17+, iPhone, portrait). `App/Resources/` holds the bundled fonts (SIL Open Font License texts beside them) and the asset catalog.
- `Art/` the cartoon drawings as SVG (`pieces.svg` for Lumber, generators and the soft shading filter; `stone.svg` for Stone; `roofing.svg` for Roofing and the Clay pit; `bakery.svg` for Bakery, the Flour sack and the bread basket; `garden.svg` for Garden and the Flower basket; `town.svg` for the cottage, the Warehouse, the Town Hall, the coin and the energy bolt). `tools/art/` renders them, the lumberyard, quarry and meadow scenes (`scene.mjs`) and the app icon (`icon.mjs`, drawn from the cottage) into the asset catalog.
- `AppTests/` app tests (the game model, its town, bakery and energy actions and notices, the game clock and notes, the privacy manifest, how storage groups pieces, art names, that every picture and font is bundled, text contrast), run on an iPhone simulator.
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
- Tap a top tier piece on the board, then Send to town in the panel above the board: it goes into storage (6 slots, 16 with a Warehouse). Storage shows one slot per kind of piece, with a count.
- On the Town screen, tap Build and choose the cottage, then tap where its top left corner goes. Tap a part in storage, then the blueprint, or drag the part onto it. The fourth part finishes the town's first cottage at once, with 20 coins waiting (later cottages take a builder 15 minutes, see phase 3A below).
- A cottage earns 10 coins an hour while it touches a road on a side, up to 30 waiting. Tap the bubble or the cottage to collect.
- The Shop sells road tiles for 5 coins. Tap Road, then grass to lay road or a road to lift it.
- A cottage or oven that touches no road wears a small "No road" sign and makes nothing until it does (the Warehouse needs no road).
- Tap or long press a building, then a tile, to move it, or drag it. An empty blueprint can be removed.
- A phase 1 save loads with its board unchanged and the Clay pit added near the other generators.

## The bakery and blueprints (phase 2B)

- Finishing the first cottage brings the Flour sack to the board. Merge up to the Bakery oven and send it to town.
- Tap the oven in storage, then a grass tile (or drag it there). On a road it bakes a bread basket every 4 hours, up to 2. Tap it to send its baskets to the board.
- Tap a bread basket on the board 4 times: each tap drops a tier 2 piece for the part the blueprint needs next (walls, then foundation, then roof), and the last piece lands where the basket was.
- Build offers the Warehouse once it is owned: free at town level 2 (phase 3B; 3 finished cottages get there), or buy it from the Build menu for 120 coins. When its 7 parts are in and the builder is done (phase 3A), storage holds 16.
- The Shop also sells tier 3 and 4 Lumber, Stone and Roofing pieces. Each buy raises that piece's price for the day; prices start over the next day.
- The scene behind the board and the town shows the quarry while the blueprint needs a foundation or a roof, and the lumberyard otherwise.
- A 2A save loads unchanged, plus the Flour sack if a cottage is already finished and the Warehouse blueprint if 3 cottages are (shown in a banner when the app opens).

## Builders (phase 3A)

- When the last part goes into a blueprint, a builder starts: "The cottage is being built. Ready in 15 min." A cottage takes 15 minutes and the Warehouse an hour. The town's first cottage is still finished at once.
- There is one builder. A second full blueprint waits ("All parts are in. The Warehouse waits for a builder.") and starts the moment the builder is free.
- While a building waits or is being built, the next blueprint can be placed and filled.
- A building under way shows its picture faded inside a dashed outline, with a chip: a hammer and the time left, or an hourglass and "Waiting". It can be moved, but not removed, and it earns nothing yet.
- Builds that end while the app is closed are finished at their own end time (a cottage has been earning since then) and reported in one banner when the app opens. Setting the phone clock back never finishes a build early.

## Garden, levels and the Town Hall (phase 3B)

- The town has a level, shown beside the Town title ("Level 2 · 11 of 16" with a thin bar). Each finished cottage brings 2 residents and each Park bed placed as decor 5 Charm; residents plus Charm are the town's points. Level 2 comes at 6 points and level 3 at 16. Each new level is told once in a banner.
- Level 2 brings the Flower basket to the board (the Garden chain: Bud, Flower, Bouquet, Planter, Flower bed, Park bed) and makes the Warehouse blueprint free. Level 3 makes the Town Hall blueprint free; from level 2 it can be bought for 300 coins.
- A stored Park bed goes where it is tapped or dragged: on grass it is decor (more Charm); on the Town Hall blueprint it is the last part. Other blueprints do not use it.
- The Town Hall is 3 by 3: 4 Timber walls, 3 Stone foundations, 2 Roofs and a Park bed, then 4 hours of building. The meadow scene shows while it needs its Park bed, and a bread basket then drops Flowers.
- A finished Town Hall gives a second builder, so two buildings can be built at once, and a gift once per calendar day: tap its gift bubble for 25 coins and a bread basket.
- Catch-up news that comes while the Shop, the Build menu or the Settings sheet is open waits until it closes. Banners can run to 3 lines and stay longer when they are long (up to 8 seconds).
- A 3A save loads with its town level told once in a banner when the app opens (and the Flower basket, if the town has reached level 2).

## Energy (phase 4A)

- Generator taps are free until the town's first cottage is finished. Then energy turns on, full at 100, and the banner says "Energy is on: each tap uses 1, and 1 comes back every 2 min."
- Each generator tap uses 1. With none left the tap is refused with "Out of energy. 1 more in 1 min 32 s." Bread basket taps, merges and the town use no energy.
- 1 comes back every 2 minutes up to 100, also while the app is closed. Each new town level fills it ("Energy refilled.").
- The bolt and number sit beside the coins on the board. Tapping them shows how long until energy is full. To make room, New game became a round arrow icon; since 5A the Settings gear has that spot and Start over is in Settings (it still asks first).
- Saves are version 6. Older saves load with energy off; a town that already has a finished cottage turns it on, full, the first time it opens.

## Game clock and notes (phase 4B)

- Every timer (builds, energy, cottage coins, the oven, shop prices, the daily gift) runs on the game clock, not the phone's clock. When the app opens or comes back to the front it reads the time from the Date line of `https://www.dunewaterstudio.com/mergevale/` (a HEAD request, at most once a minute, no cookies, no player data, a plain "Mergevale" user agent). Between readings it counts the phone's time since it started, which changing the clock does not move. Game time never goes back: if it got ahead, it stands still until real time catches up.
- Setting the phone's clock forward does nothing while the phone is online when the app opens, or while the phone has not restarted since the app last ran. After a restart, game time holds at its last value until a web reading comes in; a failed or slow check tries again. Only when 3 tries in a row fail quickly with no trip to the background (the phone is offline; about 4 to 19 seconds with the app in front) does it go on from the phone's clock, until the next reading. No network for the first few seconds after a restart counts as offline.
- While game time holds, actions that use the time (generator and oven taps, putting a part in, tapping a town tile, moving a building, collecting from a bubble, buying a piece or a blueprint, the gift) wait with "Checking the time. Try again in a moment.", so none is stamped with the held time. Merges and picking pieces go on.
- The first time energy runs out or a timed build starts, a card asks "Get a note when energy is full or a build finishes?". Yes shows the system prompt; Not now does not ask again. With notes allowed, going to the background schedules "Energy is full." and "Cottage is finished." (and so on for every build under way or waiting); opening the app removes them. News that comes while the card or the system prompt is up waits until they close.
- The clock's last readings and the card's answer are kept in the app's settings, not in the save, so New game keeps them. The privacy manifest declares the time since start (reason 35F9.1) and the app's own settings (reason CA92.1).

## Orders and the story (phase 5B)

- Tansy's poster has eight lines about the town. The Goal card above the board shows the next one that is not true yet and what to do for it. Tap it to open the whole poster.
- Villagers ask for pieces on up to two order cards. When the piece is on the board the card shows Hand over; it takes the piece and pays 1, 2, 4, 8 or 16 coins for tier 1 to 5. Each villager's first order is part of the story. Other orders come once energy is on, only for pieces whose generator is on the board.
- Chapter 1 is 15 short scenes, from the arrival to the closing scene when all eight lines are true and the town is at level 3. A scene waits for a drag or an open sheet to end. What the villagers say is in `App/Resources/Story/chapter-1.json`.
- In a new game Tansy shows the first steps with a pointing hand until the first cottage is finished. Start over plays it again.
- Saves are version 7. An older save with a finished cottage skips the tutorial and the scenes it has passed, and gets one welcome back scene.
- The villagers' pictures are drafts that are not in this repo. Without them the app shows a colored circle with the first letter.
