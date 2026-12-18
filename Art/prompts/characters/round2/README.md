# Character sheet prompts (ART-01b, round 2)

Made 2026-12-18 through ai-bridge on Flynn's personal ChatGPT plan (`generate_image`, engine `openai`, size 1536x1024, default model and effort, one image per call). These are drafts. The images are not in the repo (`build/art/characters/<name>-r2.png`, not committed); only the prompts are. The shipping set is redrawn later on the LLC account (step ART-LLC).

Each file here is the full prompt as sent: `_base.txt` (shared style and layout) followed by the villager's "The character: ..." paragraph. Round 1 prompts are in the folder above.

| Villager | Prompt file | ChatGPT job |
| --- | --- | --- |
| Tansy Platen | `tansy.txt` | 20261218071209-107d11 (second try; the first, 20261218071004-39e179, drew an upright swirl and an apron, dropped) |
| Otto Brindle | `otto.txt` | 20261218071004-68b3d0 |
| Mavis Trot | `mavis.txt` | 20261218071004-77b857 |
| Ada Kett | `ada.txt` | 20261218071004-19e264 |
| Len Vale | `len.txt` | 20261218071004-d8556f |
| Bryn Marlow | `bryn.txt` | 20261218071004-34d7de |

What changed from round 1 (old -> new):

- Background: warm paper tint with texture -> one flat light grey (about #D3D3D3 on the sheets, within 2 levels across all six) so the figure cuts out. `tools/art/cutout.py` cuts each sheet; the edge was checked at the dialogue size (190 by 200 points at 3x) on a cream card and on the dark green board, with no halo or grey patches left.
- Expressions: calm, happy, surprised or worried -> calm, happy, worried (round 1 never drew a clean "surprised"). Eyes look at the viewer in every head.
- Tansy: upright bun -> coil that overhangs the forehead and leans forward; no freckles, no apron.
- Len: beard -> clean shaven (words taken from the Gemini draft that matched).
- Bryn: violet drift -> "deep true indigo blue ... not violet"; basket held at the waist or hip -> held up at shoulder height.
- Mavis: loose wild hair -> one neat silver streaked braid swept over a shoulder.
- Ada: dark brown hair -> "jet black hair in a low sweep".
- Otto: words unchanged (he already matched); only the shared base changed.

Notes for whoever repeats these:

- ai-bridge job 19e264 (Ada) reported in its own text that it could not copy the image, yet the folder holds `ada-r2-1.png`. The picture matches her prompt (raspberry dress, pale apron block, bread board, black hair) and its checksum differs from the other five, so it is hers. Check that each saved file belongs to its own job when running several at once.
- The sheet is cut at the waist, so a shipping portrait needs the cutout anchored to the bottom of its card.
