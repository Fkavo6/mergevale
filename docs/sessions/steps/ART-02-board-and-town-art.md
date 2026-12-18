# ART-02: Gouache redraw drafts of pieces, generators and buildings

Type: art
Phase: 5C
Session model: sonnet
Branch: the branch in STATE (no images committed)
Depends on: ART-01b
Gate: none

## Goal

Draft gouache redraws, in the look of the six villagers and the scenes, of the 30 pieces (5 chains of 6 tiers), the 5 generators, the 3 buildings that have their own picture (cottage, warehouse, Town Hall) and the coin, energy bolt and bread basket (41 pictures). They are cut out on transparent backgrounds and shown to Flynn on one HTML page: first at the real cell size (about 48 points wide) inside the real board layout on a phone mockup, then larger. Final prompts are saved in `Art/prompts/board/`. Nothing goes into `App/Resources`.

## Read

- docs/superpowers/specs/2026-12-13-phase-5-polish-and-story-design.md, section 6.2 (the new look) and section 9.1 (a style passes only if its pieces work as cutouts at about 48 points wide, with chains told apart by shape and color at a glance)
- Art/prompts/scenes/README.md and `Art/prompts/scenes/_base.txt` (the gouache words that already match the villagers and scenes)
- Art/prompts/characters/round2/README.md (the flat grey background and the cutout rule)
- App/Model/ArtNames.swift (the picture names and the building picture sizes)
- Packages/MergevaleCore/Sources/MergevaleCore/Catalog.swift, lines 40 to 100 (chain, tier and generator names; read nothing else in the package)
- tools/art/cutout.py (`cut()` and `cut_prop()` do not fit sheets of several pieces: `cut()` eats pale and grey subjects, `cut_prop()` fills holes and keeps one object; a new grid cutter is needed)
- docs/story/chapter-1-cast-poster.md lines 112 to 114 (the five reference games: Animal Crossing, Dinkum, Merge Mansion, Travel Town, Family Farm Merge; only the last three are merge games with item chains; `docs/sessions/logs/ART-01.md` names just three)
- App/Views/Palette.swift lines 1 to 60 and `tools/art/scene_preview.py` (real cell and board colors for the preview)

## Do

1. Look at the current drawings first (`Art/pieces.svg`, `Art/bakery.svg`, `Art/garden.svg`, `Art/roofing.svg`, `Art/stone.svg`, `Art/town.svg`) so each redraw keeps the same subject per tier name (Twig, Plank, Board stack, Beam, Frame, Timber wall and so on), and so chains stay told apart by color and silhouette. Do not copy a reference game's pieces, items or look; the tier names above are the only brief.
2. One sheet per chain (6 tiers in a 3 by 2 grid with generous space between them, no text, no numbers, no shadows that run into the neighbors). View: the same gentle three quarter view from slightly above as the current art, each piece on a flat base so it sits in a cell; buildings sit on a footprint (`ArtNames.buildingPicture`) with the front edge at the bottom. Background: for each sheet list its expected colors and pick one flat color far from all of them (the stone, flour, dough, gutter and oven sheets are pale or grey, so not light grey; ART-01c used teal #2A8C82 for cream paper), and put the hex in the prompt. Make the lumber sheet first, then build the cutter (item 4) and prove it on that sheet, then stone (the hard case: grey, pale, holes in the Arch and Frame), then write the other prompts from what actually came out (same brush words, same light). Then one sheet of the 5 generators, one of the 3 buildings (the Town Hall matches the Town Hall steps picture; no clock face) and one small sheet for the coin, the energy bolt and the bread basket. All kept pictures are ChatGPT (`engine: "openai"`, no Gemini drafts: the style is already picked). No repeats of a generation to retry (one image per call; at most one redo per sheet with one targeted prompt change).
3. Look at every sheet against the prompt and the tier names before using it. Check that each saved file belongs to its own job (see the character README note). Write down the job id of each kept sheet.
4. Cut the pieces out: add `tools/art/piece_sheet.py` that splits a sheet by grid cell (not by connected blob: Pebble, flour dust and a gutter drip are several blobs), removes the sheet's flat background color per cell (hard threshold, small shrink and feather like `cut_prop`, but keep enclosed background transparent so the Frame, Arch and Roof frame stay open), crops each piece to a square with equal padding and saves `build/art/board/<name>.png` named like `ArtNames` (`piece-lumber-1`, `generator-stone`, `building-cottage`, `coin`, `energy`, `basket-bread`). Check the cut at about 48 points (144 px at 3x) on a cell (white at 62 percent over a scene) and on the cream card: no halo, no eaten pale parts, no merged neighbors. Report any piece that does not cut cleanly instead of forcing it.
5. Build `build/art/board/preview.html` with a new `tools/art/board_preview.py`: (a) a phone mockup of the real board layout (cells white at 62 percent over a board scene, as in `Palette.swift`) with a mix of pieces at the real cell size from the new set, and the same mix from the current shipping art beside it, with the buildings placed in their `ArtNames.buildingPicture` boxes, (b) each chain as a row of six at about 96 points so tier steps can be compared, (c) the generators, buildings and small icons larger. Stay under about 6 MB for one file. Nothing is committed from `build/art/`.
6. Compare the set with the five reference games named in the ART-01 log by web text only (a Haiku subagent runs the searches): note anything that sounds alike (colors, shapes, item names) and change it if so. State plainly that no pictures of those games were viewed.
7. Write the prompts and a README with job ids to `Art/prompts/board/` (prompt text as sent, one file per sheet, plus `_base.txt` and `README.md` like the scenes folder). No image is committed.
8. Update STATE: the preview page path under "Waiting on Flynn" (approve or name changes per chain, generator or building; a change request adds a redo step), and the art-tools line under "Open issues" if a tool was added.

## Done when

- Sheets exist in `build/art/board/`, the cutouts for all 41 names (30 pieces, 5 generators, 3 buildings, coin, energy, basket-bread) exist or the failures are listed, and `build/art/board/preview.html` is built.
- Prompts and README with job ids are committed in `Art/prompts/board/`; no image is committed; `git status` shows nothing from `build/`.
- The report asks Flynn to approve or name changes, and says what was and was not checked (the look checked on the Mac by eye in still pictures only; not on a phone; the reference check by web text only).

## Notes

- If the step runs long, the clean slice is the 30 pieces and 5 generators with the preview; buildings and the three small icons then become a new ROADMAP step (ART-02a) before ending.
- The shipping set is redrawn on the LLC account later (step ART-LLC). The board scenes (lumberyard, quarry, meadow) and the new app icon are not in this step: they go to ART-02b once Flynn picks, so a redo does not repeat them.
- Flynn has not yet looked at the character and scene pages (STATE). This step runs on those looks as drawn; a change request becomes a redo step.
- Unattended `claude -p` sessions cannot send files, so the page is left in `build/art/board/` and listed in STATE.
- Run 2026-12-18 (unattended): all eight sheets made once with ChatGPT, no redo needed; see `docs/sessions/logs/ART-02.md`.
