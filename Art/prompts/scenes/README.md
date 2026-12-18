# Scene art prompts (ART-01c)

Made 2026-12-18 through ai-bridge on Flynn's personal ChatGPT plan (`generate_image`, engine `openai`, default model `gpt-6-luna` at low effort, one image per call, no repeats). These are drafts. The images are not in the repo (`build/art/scenes/`, not committed); only the prompts are. The shipping set is redrawn later on the LLC account (step ART-LLC). No words are drawn in any picture; the poster's lines are live text in the app.

Each file here is the full prompt as sent. `_base.txt` is the shared style words; `meadow.txt` is `_base.txt` plus its scene paragraph. `steps.txt` reworded the base after the meadow came out (it names the meadow's actual sky, grass and road colors and adds "no clock faces"), so the two scenes share a light and palette. The paper pieces use their own wording and a flat teal background (about #2A8C82) because the cutout must tell cream paper from its background.

| Picture | Prompt file | Size | ChatGPT job | File in `build/art/scenes/` |
| --- | --- | --- | --- | --- |
| Crossroads meadow | `meadow.txt` | 1024x1536 | 20261218072010-e56dcd | `meadow.png` |
| Town Hall steps | `steps.txt` | 1024x1536 | 20261218072236-68184b | `townhall-steps.png` |
| Poster paper | `poster-paper.txt` | 1024x1536 | 20261218072059-833b06 | `poster-paper.png` |
| Folded second poster | `folded-poster.txt` | 1536x1024 | 20261218072140-d6811a | `folded-poster.png` |

Each picture was made once and kept (no redo).

Notes for whoever repeats these:

- ai-bridge `generate_image` takes no reference image, so the match with the characters comes from words only. Make the meadow first, look at it, then write the steps prompt from what actually came out.
- The Town Hall is drawn from the game's own Town Hall (`Art/town.svg`: log hall, stone foundation, tiled roof, plank tower) with an open bell frame and a gold bell in place of the clock tower, so there is no clock face to read.
- The paper pieces are cut off the teal with `cutout.cut_prop` in `tools/art/cutout.py` (hard threshold, 3 px shrink, light feather). The character cutout `cut()` left a teal fringe on cream paper (about 18% of the edge pixels); `cut_prop` leaves none. No transparent holes inside the paper in either piece.
- The poster paper has a few ink spots and a fold cross; live text can land on a spot. The pencil oval on the folded poster holds one short line at about 17 points; a long line wraps and touches the pencil.
- `tools/art/scene_preview.py` builds `build/art/scenes/preview.html` (one file, about 2.7 MB) from the four pictures and the character cutouts in `build/art/characters/cutout/`.
