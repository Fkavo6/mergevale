# Build state

The one file every session reads first. `/end-step` rewrites it at the end of each step. Keep it under about 60 lines; history goes in `logs/`.

Next step: 5C-P1
Paused: no
Work folder: /Users/flynnkavanaugh/Documents/GitHub/mergevale
Branch: main
Last step done: ART-02
Last work commit: 1b17f8b
Tests last run: core 330, 0 failures (5B-TF, 2026-12-18, on `main` at e3a308c; CI `core-tests` green on PR #6); app 552, 0 failures, none skipped (5B-16, at dfbc300, with the draft catalog on this Mac; without it the app builds and one test skips; no app code changed since; ART-02 changed no Swift, so no tests were run). Phase 5B is on main (PR #6, merge 670b19a), version 0.6.0 (1), and 0.6.0 (1) is uploaded to TestFlight (5B-TF, 2026-12-18, from e3a308c, letter stand-ins, no drafts; processing not checked). Phase 5A is on main (PR #5) and 0.5.0 (1) is uploaded too (processing not checked).

## Paused

Flynn resumed building on 2026-12-14 ("resume building"); it had been paused since 2026-12-13 ("3b"). The ROADMAP order rule now runs the short story and name steps above 5A (API-00, ST-01, NM-01, NM-01b), so Flynn's cast questions reach him early, then 5A-01 onward. If Flynn pauses again, this list applies:
Allowed while paused: API-00, API-01, ST-01, ST-02, NM-01, NM-01b, ART-01.

## Waiting on Flynn

- Flynn, on his phone: when builds 0.5.0 (1) and 0.6.0 (1) show in TestFlight (App Store Connect, TestFlight, iOS Builds), add yourself as an internal tester and run the phone checks (`docs/RELEASING.md` section 6, "On the 0.5.0 build" and "On the 0.6.0 build"). Not a step; nothing else waits on it.
- NM-01c: run it in an interactive session with the Chrome extension on, because unattended `claude -p` sessions have no Chrome tools: in Terminal `cd ~/Documents/GitHub/mergevale && claude --chrome`, then `/next-step NM-01c`. Its answer (1a 2a) is already recorded; only the browser is missing. NM-02 (rename) waits on it.
- MUS-01 (music loop): needs his yes because it spends ElevenLabs credits. It has no cost yet: `tools/session/next.sh MUS-01` checks the balance and the price first, then asks. Nothing else waits on it.
- Art drafts, not a blocker: open `build/art/characters/preview-r2.html` (six villagers, 4.4 MB), `build/art/scenes/preview.html` (meadow, Town Hall steps, poster paper, folded second poster, 2.7 MB) and `build/art/board/preview.html` (30 pieces, 5 generators, 3 buildings, coin, energy, bread basket, new beside the shipping art on a board mockup, 5.2 MB) on the Mac mini, one file each. Say "approve" or name changes per villager, picture, chain, generator or building. ART-02b (finish the board and town art, then the three board scenes and the new icon) waits on your look at the board page; no approval is recorded for you because the choice is your eye, not a recommended option. Looks to judge: the Town Hall draft is narrower than its footprint box, and the Flour sack generator and Flour piece are both cream sacks. A change request adds a redo step; the scenes were made to match the villagers as drawn. His approval also decides what testers see: until then TestFlight builds leave the drafts out (the uploaded 0.6.0 (1) shows colored circles with first letters, 5B plan, D13). Round 1 picks were recorded under your standing rule (ChatGPT for all six); say "A for <name>" if you want Gemini's look for anyone.
- Flynn's standing rule (2026-12-14): take every recommended answer and stop as little as possible. Still stops only for money beyond his plans, a public release, or a question with no recommended option (CLAUDE.md).

## Open issues

- The Claude API sign in (`ant`) renews itself: a free call and a batch on 2026-12-18 worked after the 2026-12-14 expiry. If a later call fails with an auth error, Flynn runs `ant auth login` in Terminal.
- Batch helper (API-01): `build/venv/bin/python tools/batch/batch.py estimate|submit|fetch`, rules in `tools/batch/README.md`. Cached system text over 1,024 tokens is untested. Every batch still needs the estimate shown to Flynn first; `submit` itself refuses a ceiling over $3 (`--max-usd`).

- Art tools (`tools/art/cutout.py`, `character_preview.py`, `scene_preview.py`, `piece_sheet.py`, `board_preview.py`) run with `build/venv/bin/python`, which now also holds Pillow, numpy and scipy (git-ignored; reinstall with `pip install pillow numpy scipy` if the venv is rebuilt). Sheets on a flat grey background cut out cleanly; round 2 prompts show how (`Art/prompts/characters/round2/README.md`). Flat paper props on a plain teal background use `cutout.cut_prop` (the character `cut()` leaves a fringe on cream); scene prompts and notes are in `Art/prompts/scenes/README.md`. Sheets of several pictures (chains, generators, buildings, icons) use `piece_sheet.py` with one flat background color per sheet that no picture uses; prompts, job ids and cutting notes are in `Art/prompts/board/README.md`.
- Draft art in the build (5B-09): `build/venv/bin/python tools/art/draft_catalog.py`, then `xcodegen generate -q`, puts the 28 drafts in `build/art/DraftArt.xcassets` (git-ignored, optional in `project.yml`). Without it the app shows letters and the daytime scene, and one test skips. A TestFlight archive must be made without the catalog until Flynn approves the art (5B plan D13; `docs/RELEASING.md` section 3 has the commands and the check).
- Unattended `claude -p` sessions have no file-send tool, so art preview pages are left in `build/art/` and listed here instead of being sent.
- Codex can run core `swift test` only with `--disable-sandbox` (5A-00, 2026-12-14; `procedures/build.md` section 2 has the command). It never runs `xcodebuild`; this session runs app tests.
- Still needs a real phone (5A and 5B): every sound by ear (picked by file name, 5A-06 and 5B-06; a swap updates `App/Resources/Sounds/SOURCES.md`), the silent switch, haptics, the press shrink, a Shop buy, VoiceOver, the notes card on a first refusal, iOS 17. The lists are in `docs/RELEASING.md` section 6.
- The 5B-16 walkthrough saw every new kind of 5B screen in still pictures, and 7 of the 15 scenes (`docs/RELEASING.md` run log). Not seen: the other 8 scenes (same view, other words), the scenes' slow pan and breathing, and the crossfade with Reduce Motion.
- Carried to 5C: 5A review items 5, 6 and 7 and six minor points from 5B-16 (the plan's `99-after-the-tasks.md`).
- Claude Code was still signed in with the claude.ai plan on 2026-12-18. The autopilot stops rather than run on the Console sign-in; Flynn runs `/login` in Claude Code to renew it.
- The cast is approved (ST-02): `docs/story/chapter-1-cast-poster.md`. ART-01 (2026-12-18) compared the drafts with the five reference games by web text only (ART-02 did the same for the item art: search snippets for the three merge games only, nothing alike, no pictures viewed): the one outfit on record (Pearl Wu, pink suit over a yellow blouse) matches none of the six; no pictures of those casts were viewed, so the look check stays weak. The ART-01 drafts and the ART-01b round 2 sheets (`<name>-r2.png`, cutouts, `preview-r2.html`) are in `build/art/characters/` (not committed); prompts in `Art/prompts/characters/` and `round2/`.
- 5B plan: reviewed and split into `docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/` (the `.md` beside it is the index). Its code goes in with `tools/session/plan_code.py`, not Codex (`procedures/build.md` section 2). Change the task files by hand from now on: `build/5b-scratch` and `build/plan5b/` (`mkplan.py`, `verify.sh`) are from before the review and would bring the old text back. Its 39 new story lines were checked on the web and in the stores by 5B-05 (no match in the places listed, search snippets only; `docs/story/chapter-1-new-lines-check.md`).
- `docs/HANDOFF.md` still describes the dropped "travelling builders" story as direction history; the spec and the cast file are the current ones.

## Decisions (short; details in the spec and logs)

- iPhone first with SwiftUI; Android only later if the game does well (Flynn, 2026-12-13, "1a").
- Claude API set up now for Batch jobs (Flynn, "2b"); every batch needs a cost estimate and his yes.
- One step per session with this folder (Flynn, 2026-12-13).
- Full autonomy inside this repo: commit, push, PR and merge after CI without asking (Flynn, 2026-12-13, "3a"). Widened 2026-12-14: take every recommended answer (TestFlight internal uploads, testers, the game's site pages included); stop only for money beyond his plans, a public release, or no recommended option (see CLAUDE.md).
- Steps allowed while paused kept as listed (Flynn, "4a"). Game name: Printwick (Flynn, "2a"; recorded by NM-01, 2026-12-14). NM-01b found no blocker for Printwick (`docs/story/name-check-printwick.md`); NM-02 also needs NM-01c (live register search).
