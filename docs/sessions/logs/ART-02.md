# ART-02: Gouache redraw drafts of pieces, generators and buildings (2026-12-18)

Result: done. Eight ChatGPT sheets in `build/art/board/` (five chains, generators, buildings, icons) cut into 41 transparent pictures in `build/art/board/cut/`, and a one-file preview page, `build/art/board/preview.html` (5.2 MB). Flynn has not seen it; this unattended session cannot send files, so the page is left in `build/`.

Changed (commit 1b17f8b):
- `docs/sessions/steps/ART-02-board-and-town-art.md`: new step file written from the ROADMAP line (none existed), then corrected after review (41 names not 43, one background color per sheet, no Gemini drafts, reference games file). The final log commit fixes its Read pointer to the cast file.
- `Art/prompts/board/`: `_base.txt`, eight prompts as sent, README with job ids and notes.
- `tools/art/piece_sheet.py` (new): grid sheet cutter, background color per sheet, holes stay open, blobs assigned to cells by center, halo report.
- `tools/art/board_preview.py` (new): builds the page (two phones with the same 63 cell board, chains new over now, generators and icons, buildings in their picture boxes).
- Not committed, by rule: the sheets, the 41 cutouts, the page, screenshots.

Verified:
- Every sheet was opened and looked at; 8 different checksums, one call each, no redo. No text, numbers or clock faces in any picture; the Town Hall has an open bell frame and no clock.
- 41 cutouts exist and all are RGBA (30 pieces, 5 generators, 3 buildings, coin, energy, basket-bread). All 41 were looked at on the dark board color and on cream (pieces at 144 px square; generators, buildings and icons at 144 px high, buildings in their own proportions): no halo, no eaten pale parts (flour, dough, grey stone, gutter). Halo metric 0.0 to 1.8 percent of edge pixels; the only blue dominant pixels in the lumber set are 39 px of window glass (3 at the edge).
- Holes: every enclosed see through region of 20 px or more was listed (10 pictures) and the four small ones that were not obviously frames or handles were looked at on magenta (Town Hall bell tower, bouquet ribbon, Park bed lamp bracket, wheat sheaf): all are real gaps, none punched into a picture.
- Match with the villagers and the meadow: cutouts were composited beside three villager portraits and over a crop of the meadow and looked at; brushwork, soft shapes and palette read as one set, the items are cleaner and glossier.
- Page rendered in headless Chrome and looked at in parts (phones, chains, generators, icons, buildings). `py_compile` passes on both tools; no em or en dashes in the new files; `git status` clean except the files committed.
- No Swift changed, so core and app tests were not run (last counts stay in STATE).

Not verified:
- Flynn's approval of any picture; how the pieces look on a real phone or in the app (the page is a web mockup: cells are white at 62 percent over the lumberyard scene).
- The look against the reference games. A Haiku subagent searched web text for the three merge games (Merge Mansion, Travel Town, Family Farm Merge); snippets only, no page opened, no tier lists or art style found for any of them. Nothing alike by name, order, color or shape, only generic themes (bricks, baskets, flowers, wheat). Animal Crossing and Dinkum are not merge games and were not searched for items. No pictures of any game were viewed.
- Buildings: the Town Hall draft is 559 by 793 px (about 0.70 wide to high) against its 192 by 208 box (0.92), so it fits by height with empty sides; making it as wide as the footprint needs a wider redraw, not only a code fit. The Flour sack generator and the Flour piece are both cream sacks now (in the shipping art one is tan); a redo could tint one. Buildings: the new pictures are fitted inside `ArtNames.buildingPicture` boxes on the page; their real fit on the town footprint is a code step.

Problems and plan fixes:
- The first cutter subtracted the background from the edge mix and left a blue rim; a ramp tied to distance alone made slate stone see through. Final method (nearest inner color plus mix ratio along the background line) is in `Art/prompts/board/README.md`.
- ART-01's log names three reference games, not five; the five are in the cast file. Fixed in the step file.
- Lumber is on periwinkle, the rest on teal; a light grey background would have eaten stone, flour, dough and the gutter.
- The new set is plainly more painterly and warmer than the shipping art (soft shine and shadow gone); that is the point of the change. Small looks to know: the stone foundation and Park bed are wide and low, so they read smaller in a square cell; the garden bud and flower are tall and thin.

Follow-ups:
- Flynn: open `build/art/board/preview.html` on the Mac mini; say "approve" or name changes per chain, generator, building or icon. ART-02b (redo and finish) waits on that.
- Not in this step: the three board scenes (lumberyard, quarry, meadow) and the new app icon, now named on the ART-02b ROADMAP line, and the shipping set on the LLC account (ART-LLC).
- Next: 5C-P1 (plan, opus).
