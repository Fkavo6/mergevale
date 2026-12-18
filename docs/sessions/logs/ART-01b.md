# ART-01b: Finish the character art (2026-12-18)

Result: done. Six finished ChatGPT sheets on a flat grey background, cut out and checked at the dialogue size, and a one-file preview page (`build/art/characters/preview-r2.html`, 4.4 MB). Flynn has not seen it; the page was left in `build/` because this unattended session has no file-send tool.

Changed (commit 1b4f548):
- `Art/prompts/characters/round2/`: `_base.txt`, six full prompts (as sent) and a README with job ids and the old -> new list. The top README points to it.
- `tools/art/cutout.py` (new): cuts a sheet off the grey, splits the portrait and the three heads, prints the background color and edge stats.
- `tools/art/character_preview.py`: rewritten for round 2 (cutouts, phone mockups, thumbnail strips). It no longer rebuilds the round 1 page; the round 1 drafts and `preview.html` stay in `build/`.
- Not committed, by rule: the sheets (`build/art/characters/<name>-r2.png`), cutouts (`cutout/`), page and screenshots.

Verified:
- All six new sheets were opened and looked at against the cast file and the README fixes: Tansy's hair leans forward (second try), Len has no beard, Bryn's smock reads blue and her basket is held at the shoulder, Mavis has one neat braid, Ada's hair is black. Otto was kept as is.
- Background: the six sheets are flat grey within 2 levels (210 to 212), with noise under 6. Checksums differ across all six files.
- Cutout: portraits were composited at the dialogue size (190 by 200 points at 3x) on the cream card and the dark green board and looked at; no halo. Two defects were found and fixed (grey patches inside arms on hips, stray specks).
- The page was rendered in headless Chrome and looked at (strips, sheets, phone mockups, heads). Heads were mis-split at first (cut at thirds); now split at the empty rows.
- No em or en dashes in the new files; `py_compile` passes. No Swift changed, so core and app tests were not run.

Not verified:
- Flynn's approval of the looks. The look check against the five reference games is still text only (see ART-01 log).
- The phone mockup is a web page, not the app; how the portrait sits in the real dialogue card is for the 5B build.
- The shipping set (redrawn on the LLC account, step ART-LLC) is untouched.

Problems and plan fixes:
- ai-bridge job 19e264 (Ada) said in its own text that it could not copy the image, yet its folder held `ada-r2-1.png`. The picture matches her prompt and has its own checksum, so I used it. Noted in the round2 README.
- Tansy's first try drew an apron and an upright swirl; one more call with stronger words fixed the lean. That is the only repeat. These run on Flynn's plans, so no extra cost.
- The sheet is cut at the waist, so the portrait must be anchored to the bottom of its card. Bryn's raised basket makes her figure wide, so she shows smaller on a 190 point card than the others; she may need a crop.
- Pillow, numpy and scipy were installed into `build/venv` (git-ignored) for the cutout tool; they are not project dependencies.

Follow-ups:
- ART-01c (next): scene backgrounds and the poster paper, to match these characters. If Flynn names changes, a redo step is added before it matters.
- Flynn: open `build/art/characters/preview-r2.html` on the Mac mini; say "approve" or name changes per villager.
