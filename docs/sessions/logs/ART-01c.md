# ART-01c: Scene backgrounds, poster paper, folded second poster (2026-12-18)

Result: done. Four ChatGPT drafts in `build/art/scenes/` (crossroads meadow, Town Hall steps, poster paper, folded second poster) and a one-file preview page, `build/art/scenes/preview.html` (2.7 MB). Flynn has not seen it; this unattended session cannot send files, so the page is left in `build/`.

Changed (commit 26e92d6):
- `docs/sessions/steps/ART-01c-scene-art.md`: new step file, written this session from the ROADMAP line (none existed).
- `Art/prompts/scenes/`: `_base.txt`, four full prompts as sent and a README (job ids, notes).
- `tools/art/cutout.py`: new `cut_prop()` for flat paper on a plain background (hard threshold, 3 px shrink, light feather).
- `tools/art/scene_preview.py` (new): builds the page, with the round 2 character cutouts over each scene.
- Not committed, by rule: the four pictures, the cutouts, the page, the screenshots.

Verified:
- Every picture was opened and looked at, and each file matches its own job (distinct checksums, one call each, no redo). No letters, numbers, clock faces or marks that read as words in any of them; zoomed crops of the poster border and corners, the pencil oval, the bell and the hall front were looked at.
- Meadow: empty, no buildings, lower third calm. All six cutouts over the grass and road look right; Len and Bryn do not vanish. Steps scene: the hall follows the game's Town Hall (open bell frame, no clock); Otto, Mavis and Tansy read over the stone, timber and dirt.
- Paper pieces: `cut()` left a teal fringe (about 18% of rim pixels); `cut_prop()` leaves none (0 teal rim pixels in both) and no transparent holes inside either sheet. Checked on the card cream and the dark board green.
- Page rendered in headless Chrome and looked at in four parts. Embedding each picture once cut it from 12.8 MB to 2.7 MB. `py_compile` passes; no em or en dashes in the new files. No Swift changed, so core and app tests were not run.

Not verified:
- Flynn's approval of any picture. The look against the five reference games is still text only (see the ART-01 log); no reference pictures were viewed.
- How a scene crops and pans in the real app (the phone mockups are a web page and the portrait spots are guesses until the 5B plan).
- ART-01b is also unseen by Flynn, so these scenes sit with characters he has not approved.

Problems and plan fixes:
- The `cut()` character cutout is wrong for cream paper on teal; added `cut_prop()` instead of loosening the character one.
- `scene_preview.py` was written here, not by Codex (a small page script that copied `character_preview.py`).
- Small looks to know: the paper has ink spots that can land behind a poster line; the pencil oval holds one short line at about 17 points and a long one wraps onto the pencil; the Town Hall forecourt is a large orange dirt area (the meadow's road is paler); the meadow's crossing reads as a T more than a cross.
- ai-bridge could be asked for one redo per picture if Flynn names a change; none was needed.

Follow-ups:
- Flynn: open `build/art/scenes/preview.html` on the Mac mini; say "approve" or name changes per picture.
- Next: 5B-P1 (plan, opus).
