# Board and town art prompts (ART-02)

Made 2026-12-18 through ai-bridge on Flynn's personal ChatGPT plan (`generate_image`, engine `openai`, default model `gpt-6-luna` at low effort, size 1536x1024, one image per call, no repeats and no redo). These are drafts. The images are not in the repo (`build/art/board/<sheet>.png`, not committed); only the prompts are. The shipping set is redrawn later on the LLC account (step ART-LLC). No words are drawn in any picture.

Each file here is the full prompt as sent. `_base.txt` is the shared style and layout text for the six item chain sheets (the words `BGHEX, BGNAME` stand for the background color of the sheet). The generators, buildings and icons sheets use the same style words with their own layout paragraph.

| Sheet | Prompt file | Background | ChatGPT job | Cut into (`build/art/board/cut/`) |
| --- | --- | --- | --- | --- |
| Lumber chain | `lumber.txt` | periwinkle #6E7FE0 | 20261218095758-ea8b9f | `piece-lumber-1` to `-6` |
| Stone chain | `stone.txt` | teal #2A8C82 | 20261218100041-d93be8 | `piece-stone-1` to `-6` |
| Roofing chain | `roofing.txt` | teal #2A8C82 | 20261218100213-df8981 | `piece-roofing-1` to `-6` |
| Bakery chain | `bakery.txt` | teal #2A8C82 | 20261218100300-68a5ad | `piece-bakery-1` to `-6` |
| Garden chain | `garden.txt` | teal #2A8C82 | 20261218100349-8db475 | `piece-garden-1` to `-6` |
| Generators (five, last cell empty) | `generators.txt` | teal #2A8C82 | 20261218100545-12155b | `generator-lumber`, `-stone`, `-roofing`, `-bakery`, `-garden` |
| Buildings (cottage, warehouse, Town Hall) | `buildings.txt` | teal #2A8C82 | 20261218100740-e9c132 | `building-cottage`, `-warehouse`, `-townhall` |
| Icons (coin, energy, bread basket) | `icons.txt` | teal #2A8C82 | 20261218100834-fafc73 | `coin`, `energy`, `basket-bread` |

Every sheet was made once and kept. All eight files have different checksums, each from its own job (checked with `md5`). Each sheet was opened and looked at before it was cut; none has text, numbers or a clock face.

Notes for whoever repeats these:

- Background colors: the first sheet used periwinkle because wood is orange and green. Stone, roofing, bakery and garden use teal (as ART-01c did for cream paper) because they hold grey, pale and warm colors; none of those sheets has a teal or blue green part. Pick a flat color far from every color on the sheet, and write its hex in the prompt. A light grey background would have eaten the stone, flour, dough and gutter.
- Cutting: `tools/art/piece_sheet.py` (no other cutter fits: `cutout.cut()` eats pale and grey subjects and `cut_prop()` fills holes and keeps one object). Every pixel near the background color is transparent, connected to the border or not, so the open middle of the timber frame and the stone arch stay open. Only a 3 px band around the picture is soft: its colors come from the nearest pixel deeper inside, and its alpha from the mix ratio along the line from the background color to that color. The first try (subtract the background from the mix) left a blue rim; the ramp tied to the distance alone made slate blue stone see through. Halo check on the finished cutouts: 0.0 to 1.8 percent of edge pixels still lean to the background color, and no visible rim on the cream card or the dark board color at 144 px.
- Each blob goes to the grid cell that holds its center, so a piece made of several blobs (pebbles, flour dust, a gutter drip, a lamp post) stays whole. Pieces are scaled to fill a 512 px square with a 6 percent margin (`--fit square`); buildings keep their own proportions (`--fit trim`).
- The ai-bridge image agent shortened the generators prompt in its own report text (it restated the layout in fewer words). The file here is the text sent.
- ai-bridge `generate_image` takes no reference image, so the match with the villagers and scenes comes from the shared style words only. The match with the villagers and the meadow was checked by eye in a composite of the cutouts beside the villager portraits and over a crop of the meadow: brushwork, soft flat shapes and the muted warm palette read as one set, but the items are cleaner and glossier than the portraits. Flynn has not yet seen any of them.
- Names follow `App/Model/ArtNames.swift`. The oven and Park bed on the town reuse the top tier pieces in the app, so `piece-bakery-6` and `piece-garden-6` are also the oven and Park bed pictures.
- `tools/art/board_preview.py` builds `build/art/board/preview.html` (about 5 MB, one file).
