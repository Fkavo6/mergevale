# Mergevale phase 2A design: the cottage loop

Date: 2026-12-11. Status: draft for Flynn's review. Builds on `2026-12-10-mergevale-design.md` (the main spec). Branch `phase-2a-town`, made from `art-pass-1`, which is not merged or pushed yet.

## 1. Goal

Phase 2A makes the whole loop work once: merge a top tier piece, send it to the town, fill a cottage blueprint with it, collect the coins the finished cottage earns, and spend them on road.

2A is done when all of these hold:

- On the iPhone 17 and iPhone 17e simulators, a new game reaches a finished cottage, collects its coins, and buys and lays a road.
- A Phase 1 save loads with its board unchanged.
- Every core and app test passes.

After 2A comes the 5-tester TestFlight build, so testers try the board and the town together (Flynn, 2026-12-11). The game plan's Phase 2 check ("testers place 5 pieces and come back to collect without being told to") is run at the end of 2B.

## 2. Decisions (Flynn, 2026-12-11)

- Screens: Board and Town are two screens, switched by a bar at the bottom (layout A in `docs/design/town-preview.html`).
- Town grid: square tiles, with buildings drawn from the front at an angle like the board pieces (layout C).
- Phase 2 is split. 2A is the cottage loop in this spec. 2B is the Bakery chain and oven, the quarry scene with switching, and the Phase 2 tester check.
- A top tier piece leaves the board when the player taps it and then taps "Send to town".
- Coins come only from playing. In 2A the shop sells road. Later the shop also sells decor, building upgrades, some buildings, and tier 3 and 4 board pieces.
- Gems: in Flynn's words, "gems can buy almost anything it is just expensive". Which things Gems cannot buy is set in Phase 5.
- A building earns only while it touches a road.
- Building size depends on the building, and bigger buildings earn more. 2A has one building, the cottage, 2 by 2 tiles.
- Earned coins wait in a bubble over the building until the player taps to collect them. The bubble has a cap.
- The board scene follows the next part the active blueprint needs: walls show the lumberyard, a foundation or a roof shows the quarry. The 2B spec defines this rule exactly. It replaces the "main material" rule in section 5 of the main spec.

## 3. Starting numbers (assumed, not yet confirmed by Flynn)

All of these are starting values to tune after testers play.

| What | Value |
| --- | --- |
| Storage size | 6 pieces |
| Town grid | 8 columns by 10 rows |
| Starting road | 3 tiles: (3,7), (3,8), (3,9) |
| Starting coins | 0 |
| Cottage earning | 10 coins an hour while it touches a road |
| Cottage bubble cap | 30 coins (3 hours) |
| Coins in a new cottage's bubble | 20, so the first purchase happens in the first session |
| Road tile price | 5 coins |
| Unfinished blueprints at once | 1 |

With the starting road, up to four cottages can touch a road before the player buys more (top left corners at (1,6), (1,8), (4,6) and (4,8)).

## 4. Rules

### 4.1 Roofing chain

- Chain Roofing, generator Clay pit. Tiers from the main spec: Clay, Tile, Tile stack, Gutter, Roof frame, and Roof (the town piece, a building part).
- The Clay pit drops tier 1 at weight 85 and tier 2 at weight 15, like the other generators.
- A new game puts the Tool shed at (2,8), the Clay pit at (3,8) and the Quarry cart at (4,8), plus the two Twigs at (2,4) and (4,4) as today.

### 4.2 Send to town

- Tapping a top tier item picks it, as today, and the hint panel above the board shows "Timber wall is ready for the town." with a "Send to town" button (with the piece's name). The button never covers a cell, so tapping another cell still moves, merges or swaps.
- Tapping "Send to town" moves the item into storage, empties its cell and clears the pick. A banner says "Timber wall went to the town." (with the piece's name).
- When storage is full, nothing moves. A problem banner says "Storage is full. Put a part in the blueprint first."
- Only top tier items can be sent. Generators never leave the board.
- VoiceOver users get a "Send to town" action on a top tier cell.

### 4.3 Storage

- Storage holds up to 6 town pieces, in the order they arrived, shown as a row on the Town screen.
- In 2A every stored piece is a building part: Timber wall, Stone foundation or Roof.

### 4.4 Town grid

- The grid is 8 columns by 10 rows, with `x` and `y` counted like the board. A tile is empty, a road, or covered by a building or blueprint.
- A new town has the starting road from section 3, no buildings, and an empty storage.
- Tile side = the smaller of (width / 8) and (height / 10), rounded down, and never under 44 points (Apple's smallest comfortable tap target). Computed for today's layout: 46 points on the iPhone 17 (402 by 874 points) and 44 on the iPhone 17e (390 by 844). The build measures both in the simulator.
- Text in the Town header, tool row and storage row grows up to the xxxLarge text size and no further, like the title today, so tiles stay at 44 points or more. The build checks the 17e at the largest text size.
- The hint panel above the board grows one size further, up to the first accessibility text size (AX1), and stops there, so the board keeps its full width at every text size.
- The grid does not scroll or zoom in 2A.

### 4.5 Cottage blueprint

- The Town screen has a Build button. It offers "Cottage, 2 by 2: needs 2 Timber walls, 1 Stone foundation, 1 Roof". After choosing it, the player taps a tile. The blueprint's top left corner goes on that tile. It needs 4 tiles on the grid that are empty and not road, or it is refused with a banner.
- Only one unfinished blueprint can exist at a time. While one exists, Build is off and says why.
- To fill a slot, the player taps a part in storage and then the blueprint, or drags the part onto it. The part takes a free slot of its kind. If there is no free slot of that kind, nothing moves and a banner says "The cottage has all its Timber walls." (with the part's name).
- Parts cannot be taken back out of a blueprint in 2A.
- When the 4th part goes in, the cottage is finished at once (builder timers come in Phase 3). A banner says "Cottage finished!", and its bubble starts with 20 coins.
- An empty blueprint can be removed. A blueprint with parts in it can be moved but not removed.
- The player can build any number of cottages, one blueprint at a time.

### 4.6 Roads

- Road stock is the number of road tiles owned but not laid. The shop sells one road tile for 5 coins per tap. With fewer than 5 coins the button is off and shows the price.
- The Road button on the Town screen shows the stock. In road mode, tapping an empty tile lays a road (stock goes down by 1), and tapping a road tile lifts it (stock goes up by 1). Done ends road mode.
- With a stock of 0, tapping an empty tile lays nothing, and a banner says "No road left. Buy more in the Shop."
- Roads cannot go on a building or blueprint. The starting road can be lifted and moved like any other road.
- A building touches a road when a road tile shares a side with one of its tiles. Touching only at a corner does not count.

### 4.7 Earning and collecting

- A finished cottage earns 10 coins an hour while it touches a road, into its bubble, up to 30 coins.
- Coins are whole numbers. Time already spent toward the next coin is kept while the building stays on a road. If it loses its road, that part coin (under 6 minutes) is dropped.
- Time spent at the cap earns nothing. When a full bubble is collected, earning starts again from that moment.
- A cottage that does not touch a road earns nothing, and its bubble keeps what it holds. Moving a cottage keeps its bubble; earning follows the new spot.
- A finished cottage that touches no road shows a dark "No road" badge with a signpost on its front edge, and VoiceOver reads "no road, not earning". The badge takes no taps. A blueprint gets no badge.
- The bubble shows over the cottage once it holds 1 coin or more. Tapping the bubble or the cottage collects it: the coins go to the total and the bubble empties. A "+24" style number rises from the bubble, except under Reduce Motion.
- Before any change to roads or buildings, the town settles: each cottage adds what it earned up to now, under the rules it had until that moment. So laying or lifting a road never pays for time before the change.
- Time: core functions take `now` as an argument, the way `tap` takes a `SeededRNG`, and `MergevaleCore` never reads the clock itself. The app passes the phone's clock. Until Phase 4 moves to server time, setting the phone clock forward does pay out. Setting it back earns nothing, never takes coins away, and keeps the saved time, so nothing is paid twice when the clock is put right.

### 4.8 Moving town pieces

- Tapping a building or blueprint picks it, with an outline. Tapping a tile then moves it so its top left corner is on that tile, if all its tiles fit on empty, non-road tiles. If not, it stays and a banner says it does not fit. Tapping the picked piece again drops the pick.
- Dragging works too.
- VoiceOver users pick and place through actions on the tiles, the same pattern as the board.

### 4.9 Coins

- The coin total shows in the header of both screens. It never goes below 0.

### 4.10 New game

- The Board header keeps "New game", which now asks first: "Start over? This clears the board, the town, storage and coins." The choices are "Start over" and "Cancel".
- The Town header has "Shop" where the Board header has "New game".

## 5. Saves

- `GameState` gains `version` (2 from now on), `town` (roads, buildings, road stock), `storage`, `coins`, and `pendingGenerators`.
- `GameState` gets its own decoder, in which every new key is optional. A Phase 1 save has no `version`. It loads with its board and discovered list unchanged, plus a new town, empty storage and 0 coins.
- Loading a Phase 1 save adds the Clay pit: it goes in the empty cell nearest (3,8), by the same rule a generator uses to drop pieces. If the board is full, the Clay pit waits in `pendingGenerators` and lands in the first cell freed by a merge or a send to town. A banner then says "The Clay pit has arrived."
- Times are saved as dates. A file that cannot be read is still kept as `.corrupt`, as today.
- A test fixture shaped like a real Phase 1 save (items, both generators and a discovered list) must load with its board unchanged.

## 6. Screens

- A bar at the bottom switches between Board and Town.
- Board screen: as today, plus the "Send to town" button. Header: title, coins, "New game". The bar takes about 49 points. The cell size comes out at 45 points on the iPhone 17 and 43 on the 17e, the same as without the bar, because the width limits the board first. The build checks this in the simulator.
- Town screen: header "Town", coins and "Shop". Then the grid, a tool row (Build, Road with its stock) and the storage row. Banners use the same banner as the board.
- The Shop opens as a sheet that lists the road tile, its price and a Buy button.
- Both screens show the lumberyard scene in 2A. Scene switching comes in 2B.
- The town ground, roads, blueprint outline and coin bubble are drawn in SwiftUI. The cottage, the coin, the six Roofing pieces and the Clay pit are drawn as art.

## 7. Code layout

`MergevaleCore` (the pure Swift package, covered by its own tests):

- `Catalog`: `ChainID.roofing`, its chain and generator, and a building catalog with the cottage's footprint, parts, earning rate, cap and starting coins.
- `Economy`: grid size, storage size, starting road and road price.
- `Town.swift`: the grid, buildings (blueprint or finished), roads and road stock.
- `Earnings.swift`: settle and collect, as pure functions of `now`.
- `GameState+Town.swift`: send to town, place blueprint, add part, move, remove blueprint, lay road, lift road, buy road and collect, each returning a result enum like `MoveResult`.
- `GameState` decoding and the Phase 1 upgrade.

App:

- `GameModel` gains the town actions and a clock it is given (`() -> Date`), so tests can fix the time.
- New views: the root view with the bar, `TownView`, the town tile view, the storage row and the shop sheet.
- `ArtNames` gains the Roofing pieces, the Clay pit, the cottage and the coin.
- Art: `Art/roofing.svg` (6 pieces and the Clay pit) and `Art/town.svg` (cottage and coin), exported by `tools/art/export.mjs` in the Soft style.

## 8. Tests

- Core: the Roofing chain and Clay pit; send to town (works, storage full, not top tier); blueprint placing (fits, off the grid, on road, second blueprint refused); adding parts (right kind, full slot, finishing); road lay, lift, stock, buying with and without coins; touching by side but not corner; earning per hour, cap, kept partial time, off the road, after a move; clock set back; collect; moving; removing an empty blueprint; the Phase 1 save fixture; the Clay pit added to an old save, including a full board.
- App: art names and bundled art for the new pieces; the `GameModel` town flow with a fixed clock.
- Simulator: the full loop on the iPhone 17 and 17e, including the largest text size on the 17e. Flynn's save on the iPhone 17 is backed up first and restored after.
- Not testable in 2A: a real phone, until the TestFlight build after 2A.

## 9. Decided for later, not designed here

- 2B: the Bakery chain (Flour sack generator, ending in the Bakery oven, a producer); the oven in the town at 1 by 1; the shop selling tier 3 and 4 board pieces; the quarry scene and the exact next-part rule; the Phase 2 tester check.
  - Changed in 2B (`2026-12-12-phase-2b-bakery-design.md`): the Warehouse and blueprints that are earned or bought moved from Phase 3 into 2B.
- Phase 3: more buildings in more sizes; coins buying some buildings and upgrades; builder timers; Town Charm and town levels; the Warehouse adding storage.
- Phase 4: timers on server time.
- Phase 5: Gems for speedups and production boosts, and able to buy almost anything at a high price.
