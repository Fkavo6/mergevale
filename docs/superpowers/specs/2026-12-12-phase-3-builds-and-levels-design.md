# Mergevale phase 3 design: builder timers, Town Charm, town levels and the Town Hall

Date: 2026-12-12. Status: decided. Flynn asked to start planning Phase 3 and, as his standing rule, to go with the recommended option and stop only for large decisions. Every choice below is the recommended one; Flynn approved the design, including the five large decisions in section 2, on 2026-12-12. Builds on the main spec (`2026-12-10-mergevale-design.md`), 2A (`2026-12-11-phase-2a-town-design.md`) and 2B (`2026-12-12-phase-2b-bakery-design.md`). Branch `phase-3`, made from `phase-1-board-prototype` after PR #1 (2A and 2B) was merged into it; 3A is built on `phase-3a`.

## 1. Goal

The game plan's Phase 3 is "Cottage, Warehouse and Town Hall blueprints, builder timers, Town Charm, 3 town levels". 2B already built the Cottage and Warehouse blueprints, so Phase 3 adds:

- builder timers: a full blueprint is built by a builder over time, not finished at once;
- the Garden chain, whose top piece (the Park bed) is decor that raises Town Charm;
- 3 town levels from residents plus Charm, which unlock blueprints and the Garden;
- the Town Hall blueprint, which brings a second builder and a daily gift.

The game plan's Phase 3 check ("a tester builds a cottage and the Warehouse from merged parts alone") already passes on 2B, so Phase 3 sets its own checks (section 9).

## 2. Large decisions taken with the recommended option (Flynn to confirm)

1. Split into two parts, each with its own plan, branch and review, built in this order:
   - 3A, builder timers. No new art. It also moves "finishing" out of the last part's tap, which fixes the 2B leftover where news reached while the app was closed showed no banner.
   - 3B, the Garden chain, Town Charm, town levels and the Town Hall. Needs new art (6 Garden pieces, the Flower basket, the Town Hall, a meadow scene).
   Why: the timers change how every building finishes and are worth testing on their own; 3B rests on them (the Town Hall's second builder) and carries all the art. One tester build after 3B.
2. Build times (starting values): Cottage 15 minutes, Warehouse 1 hour, Town Hall 4 hours. The first cottage of a town still finishes at once, so the first session (build a cottage, collect, the Flour sack arrives) stays as it is.
3. No way to skip a build in Phase 3. The game plan skips with Gems, which come in Phase 5. Coins do not skip, so they keep their meaning for roads, pieces and blueprints.
4. Blueprints keep 2B's "free at a goal or buy sooner with coins", as Flynn asked ("purchased or unlocked"). From 3B the goal is a town level: the Warehouse is free at level 2 and the Town Hall at level 3 (or 300 coins from level 2, once the Garden exists). Before the Garden exists only cottages give points, and level 2 needs exactly 3 finished cottages, so the Warehouse goal a player meets is the same as in 2B.
5. Timers run on the phone's clock, with the same rules as the oven (time spent is kept, setting the clock back never adds time). Phase 4 moves every timer to server time.

## 3. Numbers and smaller choices (starting values to tune)

| What | Value |
| --- | --- |
| Builders at start | 1 |
| Builders with a finished Town Hall | 2 |
| Cottage build time | 15 minutes; the town's first cottage finishes at once |
| Warehouse build time | 1 hour |
| Town Hall build time | 4 hours |
| Garden chain | Bud, Flower, Bouquet, Planter, Flower bed, Park bed (main spec section 3) |
| Flower basket drops | tier 1 at weight 85, tier 2 at 15 |
| Flower basket arrives | when the town reaches level 2, landing nearest (3,8) like the Flour sack |
| Park bed in the town | 1 by 1 decor, any number, works with or without a road |
| Charm per Park bed | 5 |
| Residents per finished cottage | 2 (game plan) |
| Town points | residents plus Charm |
| Level 2 | 6 points |
| Level 3 | 16 points (the top level in Phase 3) |
| Town Hall | 3 by 3; 4 Timber walls, 3 Stone foundations, 2 Roofs, 1 Park bed (game plan); one per town; works with or without a road |
| Town Hall unlock | free at level 3, or 300 coins from level 2 |
| Warehouse unlock | free at level 2, or 120 coins sooner (120 as in 2B) |
| Daily gift | once a calendar day from a finished Town Hall: 25 coins and 1 bread basket |

## 4. Rules, part 3A: builder timers

### 4.1 Building states

A building is in one of four states:

- Blueprint: still missing parts. At most one building in the town is a blueprint (2A rule, unchanged). The Build button works only when there is none.
- Waiting for a builder: all parts are in, no builder is free yet.
- Being built: a builder is on it; it finishes at its start moment plus its build time.
- Finished: as in 2A and 2B (earns, bakes, adds storage).

So the player can place and fill the next blueprint while a builder works. Waiting buildings start in the order their last part went in. The Bakery oven and a Park bed placed as decor are finished the moment they are placed and never need a builder.

| Rule | Blueprint | Waiting | Being built | Finished |
| --- | --- | --- | --- | --- |
| Counts as "the blueprint" (Build button off, next part, scene, basket) | yes | no | no | no |
| Takes parts | yes | no | no | no |
| Can be moved (tap or drag, as in 2A) | yes | yes | yes | yes |
| Can be removed | only when empty | no | no | no |
| Counts as "already in the town" for one-per-town kinds | yes | yes | yes | yes |
| Earns, bakes, adds storage | no | no | no | yes |

### 4.2 Starting and finishing

- When the last part goes in: if a builder is free, the build starts at that moment. Banner: "The cottage is being built. Ready in 15 min." If none is free: "All parts are in. The Warehouse waits for a builder." (Names follow 2B: the cottage lowercase in a sentence, other buildings keep their capital.)
- The first cottage: if the town has no finished cottage and none waiting or being built, the cottage's build time is zero, so it finishes the moment its last part goes in, as in 2B ("Cottage finished! The Flour sack has arrived.").
- A build finishes when the clock reaches its start plus its build time. Finishing has one path in the core, `GameState.catchUp(now:)` (section 7). Putting the last part in starts the build and then runs `catchUp` at the same `now`, and returns its news; that is how the first cottage (zero time) finishes inside the tap, through the same path as every other build.
- Every core action that takes `now` (putting a part in, collecting, moving, laying road, buying, tapping the gift) runs `catchUp` first, so no action works on a town that is behind the clock.
- `catchUp` handles everything due since the last time, in time order: each finished build frees its builder at its own finish moment, and the next waiting building starts at that moment (so no build time is lost while the app is closed). A finishing Town Hall adds its second builder at its finish moment, so a waiting building can start right then. After each finish it checks milestones (the Flour sack, and from 3B the levels).
- A finished building starts earning or baking from its finish moment, not from when the app noticed: a cottage that finished two hours ago on a road has two hours of coins waiting. Its starting amount (20 coins, 1 basket) is added at the finish.
- Setting the clock back: a build never goes backwards and never finishes early. Time is measured like `Earnings.settle`: elapsed time below zero counts as zero.

### 4.3 When the app checks

The app calls `catchUp` when a save is read, when the app comes back to the front, and at the next finish moment while it is open (a timer set to the earliest build end, so a build never sits at "under 1 min" after it is due; a once-a-minute refresh keeps the countdown text current). Whatever it reports becomes one banner and a save:

- one finish: "Cottage finished!" or "Warehouse finished! Storage holds 16.", plus any milestone sentence (2B wording);
- two finishes: "Cottage and Warehouse finished!" plus milestone sentences;
- three or more: "3 buildings finished!" plus milestone sentences;
- a build that starts because a builder came free gets no banner of its own; its countdown shows on the town.

Reading a save now reports what was reached while the app was closed, so the 2B leftover (a Flour sack or Warehouse appearing with no banner) is fixed: the decoder no longer runs milestones itself, `catchUp` does and returns the news.

### 4.4 On screen

- Waiting and being-built buildings show their finished picture faded (50 percent) inside the dashed blueprint outline, so the player sees what is coming.
- Being built: a chip where the coin bubble sits, with a hammer symbol and the time left, rounded up: "14 min", "1 h 5 min", "under 1 min". Waiting: the chip shows an hourglass and "Waiting". The chip and the VoiceOver label work out the state and time left from `now`, not from the last `catchUp`.
- The chip's text has a fixed size like the coin bubble's number; VoiceOver reads the full words.
- VoiceOver labels: "Cottage, being built, ready in 14 minutes, column 2, row 7"; "Warehouse, all parts in, waiting for a builder, column 5, row 8".
- The chip takes no taps; tapping the building picks it to move, as in 2A.
- A building that is waiting or being built never shows the "No road" badge (it makes nothing yet).

## 5. Rules, part 3B: Garden, Charm, levels and the Town Hall

### 5.1 Garden chain and Park bed

- Chain: Bud, Flower, Bouquet, Planter, Flower bed, Park bed; generator the Flower basket. It merges like the other chains.
- The Flower basket arrives when the town reaches level 2 (5.3), landing nearest (3,8); on a full board it waits like the Flour sack.
- A Park bed is decor. It goes to storage with Send to town like any top piece.

### 5.2 Placing a Park bed

A stored Park bed can go two ways, and the target decides:

- Tap its storage slot, then a grass tile (or drag it there): it is placed as decor on that tile. Banner: none; the Charm count goes up.
- Tap its slot, then the waiting Town Hall blueprint while it still needs its Park bed (or drag it there): it goes in as a part.
- On the Town Hall blueprint when it already has its Park bed: "The Town Hall has all its Park beds."
- On any other blueprint: "The cottage does not use Park beds." (or the Warehouse).
- On a road, a building or off the grid: "The Park bed does not fit there."

The Bakery oven keeps its 2B rule (always a building, never a part).

### 5.3 Town Charm, residents and levels

- Charm: 5 for each Park bed placed as decor. A Park bed inside a Town Hall counts as a part, not as Charm.
- Residents: 2 for each finished cottage.
- Town points: residents plus Charm. Levels: 1 at the start, 2 at 6 points, 3 at 16 points. Level 3 is the top level in Phase 3.
- Points never drop (finished buildings and decor are never removed; moving keeps them), so the level never drops.
- Reaching a level is news from `catchUp` (or from the action that raised the points, like placing a Park bed): "Town level 2! The Warehouse blueprint is free to build. The Flower basket has arrived." and "Town level 3! The Town Hall blueprint is free to build."

### 5.4 Blueprint unlocks

- Cottage: always.
- Warehouse: free at level 2, or 120 coins sooner (2B price). The Build menu message becomes "Warehouse: free at town level 2 (you are level 1), or buy it now for 120 coins."
- Town Hall: free at level 3, or 300 coins from level 2. At level 1 the menu shows it without a buy button: "Town Hall: free at town level 3 (you are level 1). It can be bought from level 2." Why: it needs a Park bed, which needs the Garden (level 2); a Town Hall placed earlier could take parts, could then not be removed, and would block every cottage blueprint, so the town could never reach level 2.
- Ownership stays as in 2B: saved, never taken away; a removed empty blueprint stays owned.

### 5.5 Town Hall

- 3 by 3, 4 Timber walls, 3 Stone foundations, 2 Roofs and 1 Park bed; build time 4 hours; one per town; works with or without a road.
- The next part order is walls, foundations, roofs, then the Park bed.
- A bread basket tapped while the next part is the Park bed drops tier 2 Garden pieces (Flowers). With no blueprint, baskets keep 2B's random choice among Lumber, Stone and Roofing.
- When finished: a second builder ("Town Hall finished! You have a second builder."), and the daily gift.
- Daily gift: once per calendar date on the phone's calendar (the same date key and injected calendar as the shop), the Town Hall shows a gift bubble. Tapping it gives 25 coins and drops 1 bread basket on the board nearest the middle. Banner: "Gift: 25 coins and a bread basket." On a full board nothing is given: "The board is full. Make room for the gift." The first gift is ready on the day the Town Hall finishes. Setting the clock back gives no extra gift (only a later date does).

### 5.6 The scene

The 2B rule gains one case: when the next part is a Park bed the board and town show a new meadow scene (flowers and a hedge, same soft style). Walls still show the lumberyard, a foundation or a roof the quarry, and no next part the lumberyard.

### 5.7 Level on screen

- Beside the Town title, on its row: "Level 2 · 11 of 16" with a thin progress bar; at the top level "Level 3". It wraps to a second line at large text sizes, where the bar is left out; town tiles must stay 44 points (checked as in 2B). (First written as a line under the title; the Task 12 check found that cost the tiles 2 points at the largest text sizes.)
- VoiceOver: "Town level 2, 11 of 16 points to level 3. 6 residents, 5 Charm."

### 5.8 Storage

Storage groups by kind as in 2B; with the Park bed there are at most 5 kinds, still one row.

Added in the 3B checks: a storage that is exactly full still takes one more top piece from Send to town when the open blueprint needs more of that piece than storage holds. Storage then shows one over its size ("Storage 7 of 6") and takes nothing more until a piece leaves it. Before this, a Town Hall with its parts in (so it cannot be removed) and storage full of parts it no longer needs could never be finished. The save keeps the extra piece.

## 6. Saves

- 3A writes version 4: each building gains an optional `buildEndsAt`, the moment its build finishes (absent means no builder has started it). Storing the end, not the start, means a later change to a build time never moves a build already under way, and the time left is the end minus now. A version 3 save loads with every building as it was: in 2B every full building was finished at once, so nothing is waiting or being built.
- 3B writes version 5: it adds the gift date and the highest level already told (`levelReached`). Charm, residents and points are worked out from the town; the level a town has is worked out from its points, and `levelReached` only records which "Town level N!" news has been shown, so each is told exactly once (level 3 has no other marker: a Town Hall bought at level 2 already owns its blueprint). A version 4 save reads `levelReached` as 1. A version 4 save that already has 3 finished cottages is level 2 on its first read; `catchUp` reports "Town level 2!" and the Flower basket lands (the Warehouse line is left out when it is already owned). One with 8 finished cottages reports levels 2 and 3 together.
- A save is checked when it is read. These make it unreadable (it goes to `.corrupt` and a new game starts, as for a bad piece today): a building whose origin or any tile is off the grid; for a building that is not finished yet, a part its blueprint does not take, more of a part than it needs, or an end moment set with parts missing; a road tile off the grid; a next building id that is not above every building id, or is above 1,000,000,000. Amounts are clamped instead, so the save still reads: a building's bubble to between 0 and its cap, the coins to between 0 and 1,000,000,000, and the road stock to between 0 and 1,000,000. The parts of a finished building are not checked at all. Caps and part lists are starting values to tune, so a later change to one must not send real saves away; only a shape that cannot exist means a broken file. This closes the final 2B review's crash on hand-edited numbers.
- `Earnings.settle` compares elapsed time with the room left before turning it into a whole number, so no saved time can overflow it. Build timers use the same math.

## 7. Code layout

Core (`Packages/MergevaleCore`):
- `Builds.swift` (new, 3A): build times, builder count, building state.
- `GameState+Builds.swift` (new, 3A): starting a build when the last part goes in, `catchUp(now:) -> TownNews` (builds in time order, then milestones).
- `GameState+Milestones.swift`: called from `catchUp`, no longer from the decoder.
- `TownLevel.swift` (new, 3B): Charm, residents, points, level, unlocks by level.
- `GameState+Gift.swift` (new, 3B): the daily gift.
- `Buildings.swift`, `Catalog.swift`, `Economy.swift`: the Town Hall, the Park bed, the Garden chain, the numbers in section 3.

App (`App/`):
- `GameModel`: calls `catchUp` on load, on coming to the front and every minute; shows the news; routes the Park bed (5.2); the gift tap.
- `TownGridView`: the faded picture with the chip (4.4), the gift bubble, the Town Hall picture.
- `TownView`: the level line (5.7). `TownToolRow`: the Build menu for three blueprints.
- `SceneBackground`: the meadow scene.

Art (3B only): `Art/garden.svg` (6 pieces, the Flower basket), the Town Hall in `Art/town.svg`, the meadow in `tools/art/scene.mjs`. Contact sheets go to Flynn before the art goes into the app.

## 8. Tests

- Core: build start and finish at the exact second; the first cottage at once; waiting order; a waiting build starting at the previous finish moment while the app was closed; earning from the finish moment; clock set back; `catchUp` news order and milestones; save upgrades (version 3 to 4, version 4 to 5 with a level 2 town); the building checks on read; the Park bed routing; Charm, residents and level thresholds; unlocks by level; the gift by calendar date with a fixed odd time zone.
- App: the banners in 4.2, 4.3, 5.2, 5.3 and 5.5 word for word; the chip and VoiceOver text; the Build menu for three blueprints.
- Existing tests that change:
  - tests that finish the first cottage keep "Cottage finished!";
  - tests that finish a second cottage or the Warehouse through the last part now see "being built" and need a `catchUp` past the build time to see "finished";
  - `SaveUpgradeTests` that expect the Flour sack (a 2A save with a finished cottage) or the Warehouse (three finished cottages) straight after decoding now get them from the first `catchUp`; the round-trip test that gained a `reachMilestones()` line in 2B changes the same way. These also run on Linux CI.
- A throwaway UI test from seeded saves on the iPhone 17e, as in 2B: a build started 16 minutes ago finishes with a banner when the app opens; for 3B, level 2 brings the Flower basket, a Park bed raises Charm, level 3 offers the Town Hall, a seeded Town Hall finishes and the gift drops a basket.

## 9. Done when

3A:
- On the 17e: the last part of a second cottage starts a 15 minute build with a countdown; a seeded save whose build ended while the app was closed opens with "Cottage finished!"; two full blueprints with one builder build one after the other.
- A 2B save (version 3) loads unchanged.
- Every core and app test passes.

3B:
- On the 17e: reaching level 2 brings the Flower basket and frees the Warehouse; a Park bed placed as decor raises Charm; level 3 frees the Town Hall; a finished Town Hall gives a second builder and the daily gift; the meadow scene shows when the Town Hall needs its Park bed.
- A 3A save loads, with the level news shown once.
- Every core and app test passes; a Release archive builds. The upload waits for Flynn's yes in chat.

## 10. Decided for later, not designed here

- Districts that open with each level, more levels, and residents posting orders (game plan).
- The Clock tower, Market square and Fountain (game plan).
- Skipping builds with Gems and a third builder for purchase (Phase 5).
- Server time for every timer (Phase 4).
- Push notifications for finished builds, opt-in only (Phase 6).
