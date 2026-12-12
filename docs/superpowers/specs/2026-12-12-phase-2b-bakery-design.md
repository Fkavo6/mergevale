# Mergevale phase 2B design: the bakery, blueprints, the shop and the quarry

Date: 2026-12-12. Status: decided. Flynn picked the options in section 2 and then asked to go with the recommended option for everything else and stop only for large decisions; section 3 lists the numbers and smaller choices taken that way. Builds on `2026-12-10-mergevale-design.md` (the main spec) and `2026-12-11-phase-2a-town-design.md` (2A). Branch `phase-2b`, made from the tip of `phase-2a-town` (not merged or pushed yet) plus the two quarry preview commits.

## 1. Goal

Phase 2B gives the town something to feed back to the board and something to aim for after the first cottage: the Bakery chain and its oven, a second blueprint (the Warehouse) that can be earned or bought, tier 3 and 4 pieces in the shop, and the quarry scene behind the board when the blueprint needs stone or roofing.

2B is done when all of these hold:

- On the iPhone 17 and 17e simulators: the first finished cottage brings the Flour sack; a Bakery oven goes from storage onto the town and its bread basket lands on the board and drops pieces; the Warehouse can be bought, built and adds storage; the shop sells a piece and the price rises; the scene switches to the quarry and back.
- A 2A save (version 2) loads with its board, town, storage and coins unchanged, except that a save with a finished cottage gains the Flour sack (section 5).
- Every core and app test passes.
- A Release archive builds for the Phase 2 tester check. The upload waits for Flynn's yes in chat (CLAUDE.md).

The game plan's Phase 2 check ("testers place 5 pieces and come back to collect without being told to") runs on the TestFlight build after 2B.

## 2. Decisions (Flynn, 2026-12-12)

- Bread basket (1a): a basket holds 4 tier 2 pieces for the part the blueprint needs next. Each tap drops one onto the board; then the basket is gone.
- Scene rule (2a): the next part is the first part still missing in the order walls, foundation, roof (the blueprint's own part order). Walls show the lumberyard; a foundation or a roof shows the quarry. One switch per cottage.
- Flour sack (3a): it arrives when the first cottage is finished, landing like the Clay pit did.
- Oven road (4a): the oven bakes only while it touches a road, like the cottage.
- Shop (5a): tier 3 and 4 pieces of Lumber, Stone and Roofing. Flynn added: "make the price increase with each purchase to make it harder to just buy out the merge."
- Quarry look (6a): look A, grey stone, from `docs/design/quarry-preview.html`.
- Icon (7, option 1): the valley, already in the build.
- Blueprints: "implement blueprints that can be purchased or unlocked that allow for new buildings/parts to be made." Taken with the recommended options: blueprints come in 2B (not a later 2C); the first new one is the Warehouse, built from today's parts (no new generator); each blueprint is free once a goal is reached or can be bought sooner with coins; the shop's rising prices go back to the start at midnight.

## 3. Numbers and smaller choices (recommended defaults, starting values to tune)

| What | Value |
| --- | --- |
| Bakery chain | Wheat, Flour, Dough, Loaf, Pastry tray, Bakery oven (main spec section 3) |
| Flour sack drops | tier 1 at weight 85, tier 2 at 15, like the other generators |
| Bakery oven in the town | 1 by 1 tile (2A section 9) |
| Oven baking | 1 bread basket every 4 hours while it touches a road (game plan) |
| Oven holds | 2 baskets, then it stops (game plan) |
| Baskets in a new oven | 1, so the player sees what it does at once (like the cottage's 20 starting coins) |
| Pieces in a basket | 4 |
| Shop tier 3 start price | 15 coins (Board stack, Brick, Tile stack) |
| Shop tier 4 start price | 30 coins (Beam, Brick stack, Gutter) |
| Price after each buy | 1.5 times the last price, rounded up to a multiple of 5: tier 3 goes 15, 25, 40, 60, 90; tier 4 goes 30, 45, 70, 105 |
| Price reset | at midnight on the phone's calendar, every piece back to its start price |
| Warehouse | 3 by 2 tiles; 4 Timber walls, 2 Stone foundations, 1 Roof (game plan) |
| Warehouse adds | 10 storage spaces, so storage holds 16 (game plan) |
| Warehouse unlock | free once 3 cottages are finished, or 120 coins sooner |
| Warehouses per town | 1 |
| Storage without a Warehouse | 6, as in 2A |

Smaller choices taken the same way:

- The next part looks only at the blueprint, not at storage, as Flynn picked: the lumberyard shows until both walls are in the blueprint. With no blueprint there is no next part.
- With no next part the board shows the lumberyard, and a bread basket drops tier 2 pieces of a random chain among Lumber, Stone and Roofing.
- The Warehouse works with or without a road: storage does not run on time, so there is nothing to stop. It never shows the "No road" badge.
- Storage groups pieces of the same kind into one slot with a count, so 16 pieces still fit one row of 44 point slots (there are at most 4 kinds: Timber wall, Stone foundation, Roof, Bakery oven).
- Shop pieces land on the board in the empty cell nearest the middle, (3,4).
- Bread baskets from the oven land in the empty cells nearest the middle, (3,4).
- Only one unfinished blueprint at a time, as in 2A. The oven is never a blueprint: it is finished the moment it is placed.
- Ovens: any number, each made by merging.

## 4. Rules

### 4.1 Bakery chain and Flour sack

- Chain Bakery, generator Flour sack. Tiers: Wheat, Flour, Dough, Loaf, Pastry tray, and Bakery oven (the town piece, a producer).
- A new game does not have the Flour sack. When the first cottage is finished, the Flour sack goes in the empty cell nearest (3,8), the same rule the Clay pit used for old saves. If the board is full it waits in `pendingGenerators` and lands in the first cell freed by a merge or a send to town.
- The cottage banner carries both news items: "Cottage finished! The Flour sack has arrived." When it lands later: "The Flour sack has arrived."
- The Bakery oven is a top tier piece, so "Send to town" moves it into storage like a building part.

### 4.2 The Bakery oven in the town

- Tapping the oven in storage picks it. The tool row says "Tap where the Bakery oven goes." Tapping an empty, non-road tile places it there. Dragging it from storage onto a tile does the same. A tile that is road, under a building or off the grid (the spare room around the tiles counts as off the grid) refuses it with "The Bakery oven does not fit there."
- Placing needs no blueprint, and works while a blueprint is waiting.
- A placed oven is finished at once with 1 basket ready. It bakes 1 more every 4 hours while it touches a road, up to 2. Time already spent toward the next basket is kept while it stays on a road; off the road it bakes nothing and that time is never paid later; time spent full bakes nothing. These are the cottage's coin rules with baskets for coins (2A section 4.7), including the clock rules.
- The bubble over the oven shows a small bread basket and the number waiting. Tapping the bubble or the oven sends the waiting baskets to the board, one per empty cell, nearest (3,4). A banner says "2 bread baskets went to the board." (or "Bread basket went to the board."). Baskets that find no cell stay in the oven, and the banner adds "The board is full." With no empty cell at all, nothing moves and the problem banner says "The board is full. Make room for the bread basket."
- A finished oven that touches no road shows the "No road" badge. On a 1 tile building the badge is the signpost alone in an 18 point dark circle in the tile's bottom right corner, so it stays inside its tile and leaves the oven in view; VoiceOver still reads "no road, not baking".
- Ovens move like buildings (2A section 4.8). They cannot go back to storage in 2B.

### 4.3 Bread basket on the board

- A bread basket is a board piece with 4 pieces in it, shown as a number badge where items show their tier.
- Tapping it drops one tier 2 piece into the empty cell nearest the basket, the way a generator drops. The piece is tier 2 of the chain of the next part (section 4.6): Plank for a Timber wall, Stone for a Stone foundation, Tile for a Roof. With no next part, the chain is picked at random among Lumber, Stone and Roofing. The chain is chosen at each tap, so a basket follows the blueprint as it fills.
- The 4th tap drops the last piece into the basket's own cell, and the basket is gone. So the last tap always works.
- With no empty cell for taps 1 to 3, nothing changes and the board full banner shows, as for a generator.
- A basket can be dragged, swapped and picked like a generator. Two baskets do not merge.
- VoiceOver: "Bread basket, 3 pieces left. Double tap for a Plank." (with the count and the piece).

### 4.4 Blueprints

- The Build menu lists the blueprints the player can use, and the ones still to get:
  - Cottage: always there (any number).
  - Warehouse, once owned and not yet built or placed: "Warehouse, 3 by 2". After it is placed or built it leaves the menu.
  - Warehouse, not owned yet: "Buy Warehouse blueprint, 120 coins". The menu message says "Warehouse: free once 3 cottages are finished (1 of 3 so far), or buy it now for 120 coins."
- Buying spends 120 coins, makes the Warehouse owned for good, and goes straight to choosing where it goes. With fewer than 120 coins nothing is spent and the problem banner says "The Warehouse blueprint costs 120 coins."
- When the 3rd cottage is finished the Warehouse becomes owned for free, if it is not owned already. The cottage banner adds "The Warehouse blueprint is free to build."
- Ownership is saved and never taken away. The goal counts finished cottages at that moment.
- A Warehouse blueprint fills, moves and is removed exactly like a cottage blueprint (2A section 4.5). Removing an empty Warehouse blueprint keeps it owned, so it is back in the menu.
- When the 7th part goes in, the Warehouse is finished at once (builder timers come in Phase 3). Banner: "Warehouse finished! Storage holds 16."
- The Warehouse earns no coins and has no bubble.
- Building names in the tool row and the banners: the cottage is written in lowercase as in 2A ("Tap where the cottage goes.", "Tap where the cottage goes first.", "The cottage does not fit there.", "The cottage has all its Timber walls."). The Warehouse and the Bakery oven keep their capitals ("Tap where the Warehouse goes.", "Tap where the Warehouse goes first.", "The Warehouse does not fit there.", "The Warehouse has all its Timber walls.", "The Bakery oven does not fit there.").

### 4.5 Storage

- Storage holds 6 pieces, or 16 with a finished Warehouse.
- The storage row shows one slot per kind of piece, in the order each kind first arrived, with a count badge when there are 2 or more. Empty slots fill the row up to 6 slots, as today. The label says "Storage 9 of 16".
- When storage is full, sending a top tier piece from the board moves nothing, and the problem banner says "Storage is full. Use a piece from storage first." (2A said "Put a part in the blueprint first."; storage can now hold an oven too.)
- Tapping or dragging a slot takes one piece of that kind (the oldest). A building part goes into the blueprint as in 2A; a Bakery oven goes onto a tile (section 4.2).
- VoiceOver: "Timber wall, 3 in storage".

### 4.6 The next part and the board scene

- The next part is the first part, in the blueprint's own order (walls, then foundation, then roof), that the blueprint is still missing. Storage is not counted. There is none with no blueprint.
- Walls, or no next part: the lumberyard scene. A Stone foundation or a Roof: the quarry scene (look A).
- Both screens show the same scene. A change crossfades over 0.4 seconds, with no fade under Reduce Motion. The lumberyard stays at full opacity underneath and only the quarry fades in and out over it, so the screen never dips halfway.

### 4.7 Shop

- The shop sheet keeps the road tile at the top and adds "Pieces": Board stack, Beam, Brick, Brick stack, Tile stack and Gutter, each with its picture, its name and a buy button with today's price.
- Buying spends the price and puts the piece on the board in the empty cell nearest (3,4). The banner says "Brick went to the board." The piece counts as discovered.
- Each buy raises that piece's price for the rest of the day (section 3). Each piece has its own count. At midnight on the phone's calendar every piece is back to its start price, and a shop sheet left open across midnight shows the new prices.
- The button is off, and says why, with too few coins ("Buy, 40 coins" dimmed) or a full board ("Board full").
- The sheet scrolls and opens at medium height, with a large height available.
- The counts go back to 0 only on a later calendar date than the one they were made on, read in the phone's time zone (so moving west across time zones on the same date keeps them). Until Phase 4 moves to server time, moving the phone's date forward resets prices; that is accepted for now, like the coin clock in 2A. Moving it back keeps today's counts, so it never makes pieces cheaper.

### 4.8 New game

- A new game has no Flour sack, no owned Warehouse, and fresh shop prices. "Start over?" text stays as in 2A.

## 5. Saves

- Version 3. New keys, each optional when reading: `ownedBlueprints` (a list of building kinds) and `shop` (the day of the counts and a count per piece).
- New values inside existing keys: `ChainID.bakery`, `BuildingKind.oven` and `.warehouse`, and a board occupant `basket` with its piece count. A version 2 save has none of them, so it reads unchanged.
- After reading any save, the milestones are checked: a save with a finished cottage and no Flour sack on the board or waiting gets the Flour sack (landed by the 4.1 rule), and a save with 3 or more finished cottages gets the Warehouse. A version 2 save with no cottage gains nothing.
- The oven reuses a building's bubble (the baskets waiting) and its earning time (the baking time), so buildings save as in 2A.
- A test fixture shaped like a real 2A save (town with a finished cottage and a blueprint, storage, coins) must load with everything unchanged plus the Flour sack.

## 6. Screens

- Board: the bread basket and the Bakery pieces. The scene follows section 4.6. The hint panel text stays as in 2A (it names the three starting generators); the Flour sack's arrival banner introduces the fourth.
- Town: the Build menu from section 4.4; storage from section 4.5; the oven with its basket bubble and 1 tile badge; the Warehouse at 3 by 2.
- Shop: section 4.7.
- The tool row's idle text stays "Build a cottage, then fill it with parts from storage." with no blueprint, and becomes "Tap where the Bakery oven goes." while an oven is picked.
- Art (Soft style, exported by `tools/art/export.mjs`): the 6 Bakery pieces, the Flour sack, the bread basket, the Warehouse, and the quarry scene from the preview's look A. The oven on the town uses the same picture as the Bakery oven piece. The town draws each building picture by its own size (the cottage is 128 by 144), so a picture's roof can rise above its footprint.

## 7. Code layout

`MergevaleCore`:

- `Catalog.swift`: `ChainID.bakery`, its chain and the Flour sack.
- `Buildings.swift`: `BuildingKind.oven` and `.warehouse`; `BuildingSpec` gains `output` (coins, bread baskets, or none) in place of the coin-only fields; the blueprint list for the Build menu, each blueprint's unlock goal and price, and which kinds are one per town.
- `Economy.swift`: Warehouse storage, blueprint price and goal, shop start prices, the oven's numbers.
- `Board.swift`: `Basket` and `Occupant.basket`.
- `Earnings.swift`: settle by the building's output (coins or baskets), unchanged rules.
- `Shop.swift` (new): the shop's piece list, the price rule and the day ledger, as pure functions of `now` and a `Calendar`.
- `GameState.swift`: version 3, new keys, milestones after reading, the basket tap.
- `GameState+Town.swift`: storage size, placing an oven, collecting baskets, the next part.
- `GameState+Blueprints.swift` (new): owned blueprints, the unlock goal, buying a blueprint.
- `GameState+Milestones.swift` (new): milestones after a finish and after reading a save (Flour sack, Warehouse).
- `GameState+Shop.swift` (new): buying a piece.

App:

- `GameModel`: oven placing and collecting, basket taps (through `tapCell`), buying blueprints and pieces, the scene to show, and the banners in section 4.
- `TownMode`: `.producer(index:)` for a picked oven.
- `ArtNames`: Bakery pieces, Flour sack, basket, Warehouse, quarry scene, and each building picture's size.
- Views: `CellView` (basket), `StorageRow` (grouped slots, 16), `ShopSheet` (pieces), `TownToolRow` (blueprint menu), `TownGridView` (picture sizes, basket bubble, 1 tile badge), `SceneBackground` (scene name and crossfade).
- Art: `Art/bakery.svg` (6 pieces, the Flour sack, the bread basket), `Art/town.svg` (adds the Warehouse), `tools/art/scene.mjs` (adds the quarry).

## 8. Tests

- Core: the Bakery chain and Flour sack; the Flour sack after the first cottage, and waiting on a full board; placing an oven (fits, refused on road or building, with a blueprint waiting); baking per 4 hours, the cap of 2, kept partial time, off the road, the clock set back, the starting basket; collecting baskets (all fit, some fit, none fit); the basket tap (next part chain, random with no blueprint, nearest cell, board full, the last tap into its own cell); the next part (walls first, then foundation, then roof; storage not counted); the Warehouse goal at 3 cottages, buying it, coins short, one per town, removing an empty one keeps it owned, finishing it raises storage to 16; send to town with 16 storage; shop prices (the sequence for tier 3 and 4, per piece, reset after midnight in a fixed time zone made with `TimeZone(secondsFromGMT:)` so Linux CI agrees, no reset when the clock goes back), buying with too few coins and a full board; the 2A save fixture; milestones on load.
- App: art names and bundled art for every new picture; the `GameModel` flows above with a fixed clock, including the banners; the storage grouping.
- Simulator: the loop in section 1 on the iPhone 17e from a seeded save, and both screens at the default, xxxLarge and largest text sizes. Flynn's iPhone 17 save is backed up first; 2B is installed there only after the 17e passes, and his board must load unchanged (plus the Flour sack if his save has a finished cottage).
- Not testable in 2B: a real phone, until the TestFlight build.

## 9. Decided for later, not designed here

- Phase 3: town levels and Town Charm (they need the Garden chain), builder timers, the Town Hall and more blueprints, including blueprints that bring a new generator (the game plan's Clock tower).
- Phase 4: timers and the shop's day on server time.
- Phase 5: Gems, which can also buy blueprints and pieces at a high price.
