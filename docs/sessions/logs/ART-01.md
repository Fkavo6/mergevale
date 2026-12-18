# ART-01: Character sheet drafts for the six villagers (2026-12-18)

Result: done. Twelve drafts (two per villager) and a one-file preview page are in `build/art/characters/`. The page was built and checked here but not sent: this unattended session had no file-send tool (see Problems).

Changed (commit 2eea8f3):
- `Art/prompts/characters/`: `_base.txt`, one prompt file per villager (full text as sent), and a README with the job ids, settings and what round 1 showed.
- `tools/art/character_preview.py`: builds `build/art/characters/preview.html` (images embedded, about 6.6 MB, thumbnail strip, phone mockups, notes per draft).
- `docs/sessions/steps/ART-01b-finish-character-art.md`: new step file, with Flynn's pick recorded under the standing rule (B, ChatGPT, for all six).
- Not committed, by rule: the drafts and the page (`build/` is ignored).

Verified:
- All twelve images were opened and looked at. Each file was matched to its own job (the job's prompt names the villager). Gemini: 1248 by 832 JPEG; ChatGPT: 1536 by 1024 PNG.
- Each sheet has the front portrait plus three heads (calm, happy, worried) and no words, letters or logos. Neither engine used outlines.
- The preview page was rendered in headless Chrome and looked at (thumbnail strip, sheets, phone mockup); the phone crop was enlarged after the first look.
- Repo: `git status` shows no images staged; no em or en dashes in the new files.
- Look check against the reference games (the weak point left by ST-01): web searches for the Merge Mansion, Travel Town and Family Farm Merge casts found text only. Only Pearl Wu (Merge Mansion) has an outfit on record, a pink suit over a yellow blouse; none of the six villagers has that. No outfit or prop description was found for Maddie, Holden, Travel Town villagers or Ella. Still weak: pictures of the five games were not compared, because these tools cannot view their cast art.

Not verified:
- Core and app tests were not run (no Swift changed).
- The look check against the actual cast art of the five games (text only, see above).
- Flynn has not seen the page. Gemini's terms for commercial use are a gray area, so its drafts are for choosing only (spec section 9.3).

Problems and plan fixes:
- The step says the page is "sent" to Flynn. No `SendUserFile` tool exists in an unattended `claude -p` session, so the page is at `build/art/characters/preview.html` on the Mac mini for him to open.
- The picks have no firm preference from Flynn. Under his standing rule (CLAUDE.md) the recommended option was recorded in the ART-01b step file: ChatGPT (B) for all six. Reasons: only ChatGPT output may ship, its brush texture fits gouache, Tansy's hair is closest. He can override any villager before ART-01b runs.
- "Surprised" came out as "worried" on every sheet; kept as the third expression (the spec allows either).

Follow-ups:
- ART-01b (next): word fixes for Tansy, Len, Bryn, Mavis and a flat cut-out background; listed in the step file and the prompts README.
- Flynn: look at the page when convenient and say "A for <name>" for any villager he prefers from Gemini.
