# Mergevale design spec

Date: 2026-12-10. Owner: Flynn Kavanaugh (Dune Water Studio LLC). Status: decisions from chat on 2026-12-10. The full game plan, with sources, is the Claude Doc "Mergevale game plan".

## 1. Product

Mergevale is a free iPhone merge game. The screen has a merge board and a town. On the board the player taps generators for pieces and merges two of a kind into the next tier. The top tier of each chain leaves the board and is placed in the town, which is built only from merged pieces. The town feeds the board back: producers drop pieces and coins on a timer, and finished buildings add generators and storage. Energy, generator cooldowns, producer timers and build timers set how long a session lasts; the store sells ways to skip each wait.

Decisions (2026-12-10): pieces build a town (not a farm or a base); merge 2 into 1; reuse Tilestride's iOS setup (SwiftUI, iOS 17+, iPhone, portrait, XcodeGen, a pure Swift core package). Name Mergevale; trademark not checked yet (similar names exist: Merge Valley, Merge Ville).

Scope out for v1: Android, iPad, accounts, multiplayer, paid random crates.

## 2. Board rules (exact)

- The board is 7 columns by 9 rows. `x` is the column from 0 at the left, `y` the row from 0 at the top.
- A cell is empty, holds one item, or holds one generator.
- An item has a chain and a tier from 1 to the chain's top tier.
- Tapping a generator spawns one item of its chain into the nearest empty cell. Nearest means the smallest Chebyshev distance (the number of king moves); ties go to the smallest `y`, then the smallest `x`. With no empty cell, nothing spawns and the tap is refused as "board full".
- The tier a generator drops comes from its weighted drop table (phase 1: tier 1 weight 85, tier 2 weight 15).
- Moving a piece from cell `a` to cell `b` (drag, or tap `a` then tap `b`):
  - `b` empty: the piece moves.
  - `a` and `b` hold the same chain and the same tier, below the top tier: they merge. `b` gets the next tier, `a` becomes empty.
  - anything else (different items, two top tier items, an item and a generator): the two swap places.
  - `a` equal to `b`, or `a` empty: nothing happens.
- A top tier item stays on the board in phase 1 and is marked ready for the town. Phase 2 moves it into the town.

## 3. Chains (launch set, tier names in order)

| Chain | Generator | Tiers 1 to 5 (board) | Tier 6 (town piece) | Kind |
|---|---|---|---|---|
| Lumber | Tool shed | Twig, Plank, Board stack, Beam, Frame | Timber wall | Building part |
| Stone | Quarry cart | Pebble, Stone, Brick, Brick stack, Arch | Stone foundation | Building part |
| Roofing | Clay pit | Clay, Tile, Tile stack, Gutter, Roof frame | Roof | Building part |
| Bakery | Flour sack | Wheat, Flour, Dough, Loaf, Pastry tray | Bakery oven | Producer |
| Garden | Flower basket | Bud, Flower, Bouquet, Planter, Flower bed | Park bed | Decor |

Phase 1 ships Lumber and Stone only.

## 4. Later phases (from the plan)

2 board to town (split into 2A, the cottage loop in `2026-12-11-phase-2a-town-design.md`, and 2B, the bakery, the first blueprints (the Warehouse, earned or bought), shop pieces and the quarry scene in `2026-12-12-phase-2b-bakery-design.md`), 3 more blueprints and town levels, 4 energy and timers on server time, 5 store, 6 live ops, 7 soft launch, 8 launch. Each phase gets its own plan in `docs/superpowers/plans/` and its own branch.

## 5. Look (decisions from chat, 2026-12-11)

- Cartoon style. Each piece looks like the thing it is (a Twig is a twig, a Plank a plank), not a colored tile with an icon. The phase 1 tiles were placeholders.
- The board background is a scene. Which scene shows follows the next part the active blueprint needs: walls show the lumberyard and forest, a stone foundation or a roof shows the quarry, and so on for later chains (Flynn, 2026-12-11; the phase 2B spec defines the rule: walls show the lumberyard, a foundation or a roof the quarry).
- Fonts follow the Dewpoint rule: free fonts only, and no Helvetica, Arial, Inter, Roboto or Times New Roman.
- Style choices are shown first as one HTML preview page with phone mockups, before any art goes into the app.
- Picks from round 1 of the preview (`docs/design/art-preview.html`): the Soft style (no outlines, soft shading, frosted board), the tier number on each piece, and font pair 2 (Grandstander for titles, Mali for text).
