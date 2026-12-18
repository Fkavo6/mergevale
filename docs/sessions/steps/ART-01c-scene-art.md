# ART-01c: Scene backgrounds, the poster's paper and the folded second poster

Type: art
Phase: 5B
Session model: sonnet
Branch: the branch in STATE (no images committed)
Depends on: ART-01b, SPEC-5B
Gate: none

## Goal

Four finished gouache drafts that match the six villagers: the crossroads meadow (most scenes), the Town Hall steps (the bell and the ending), the poster's paper and the folded second poster. They are shown to Flynn on one HTML page with phone mockups that put the real cutout portraits over each scene, with the final prompts saved in `Art/prompts/scenes/`. No words are drawn into any picture.

## Read

- docs/superpowers/specs/2026-12-13-phase-5-polish-and-story-design.md, sections 5.1 to 5.3 (the poster sheet and the scenes) and section 9.2
- docs/story/chapter-1-cast-poster.md, sections 5 and 6 (which scene shows what)
- Art/prompts/characters/round2/README.md (the style words and the cutout rule)

## Do

1. Meadow: a portrait picture (about 1024 by 1536) of a grassy meadow where two dirt roads cross, soft hills and a few trees, empty of people and buildings except far away, calm and low contrast in the lower third so portraits and a dialogue card read over it. It is wider on screen than the phone, so the sides can be cropped and panned. Same gouache words as the characters (soft flat shapes, visible brush edges, no outlines).
2. Town Hall steps: the same crossroads with a small timber and stone Town Hall, a wide low flight of stone steps in front and a bell hung in an open bell frame on the roof, seen from the front, empty of people. Same palette and light as the meadow, so the two scenes belong together.
3. Poster paper: one sheet of aged printer's paper, nailed or pinned at the top, a plain printed looking border and soft fold marks, the whole middle empty (the words are live text in the app), on one flat grey background so it cuts out. A portrait picture.
4. Folded second poster: a paper folded in thirds, one strip showing, with a loose pencil oval drawn around an empty band where a line would sit and no writing, on one flat grey background so it cuts out.
5. Look at every picture against the prompt, the cast file and the six cutouts. Redo with one targeted change if it is off; keep the job id of each kept picture. Check every saved file belongs to its own job.
6. Cut the poster pictures out with `tools/art/cutout.py` (check it takes a non-character sheet; adjust or add a small script if not), then build the preview page with a new `tools/art/scene_preview.py`: each scene as a phone mockup with Tansy and Mavis (meadow) and Otto and Mavis (Town Hall steps) cutouts over it, and the paper and folded poster on the dialogue card color and on the board color. Drafts stay in `build/art/scenes/`; prompts of the kept images go in `Art/prompts/scenes/`.
7. Nothing goes into `App/Resources`. The shipping set is redrawn on the LLC account later (step ART-LLC).

## Done when

- Four finished pictures exist in `build/art/scenes/` and the preview page is built; the report asks Flynn to approve or name changes. Prompts and a README with job ids are committed; no image is.

## Notes

- Flynn's answer to ART-01b's picks is still open (he had not looked at the page when this step was made); this step runs on those characters. A change request becomes a redo step.
- Unattended `claude -p` sessions cannot send files, so the page is left in `build/art/scenes/` and listed in STATE.
