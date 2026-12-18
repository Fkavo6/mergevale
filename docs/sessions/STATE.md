# Build state

The one file every session reads first. `/end-step` rewrites it at the end of each step. Keep it under about 60 lines; history goes in `logs/`.

Next step: 5B-16
Paused: no
Work folder: /Users/flynnkavanaugh/Documents/GitHub/mergevale
Branch: phase-5b
Last step done: 5B-15
Last work commit: 8daa5a5
Tests last run: core 328, 0 failures (5B-15, 2026-12-18); app 552, 0 failures (5B-15, 2026-12-18, full run on the spare simulator, with the draft catalog on this Mac; without it the app builds and one test skips). The story is switched on from 5B-10: a fresh install plays the arrival scene (one screenshot looked at, motion and later scenes not seen). The Goal card and order cards (5B-12) replace the hint panel and open the poster sheet (5B-11); the delivery motion (5B-13) flies a handed over piece to its card and the coins to the count; Tansy's tutorial (5B-14) shows her line above the board and in the Town tool row, with a pointing hand. 5B-15 made the idle wiggle wait for a touch (not a tab trip, sheet or scene) and the Start over question say the story starts again (logic tested, not watched on a screen). None of these was drawn on a screen, only measured and tested. Phase 5A is on main (PR #5) and 0.5.0 (1) is uploaded to TestFlight (5A-TF, 2026-12-18; processing not checked). SPEC-5B (2026-12-18, docs only) updated the phase 5 spec for the poster story. API-01 (2026-12-18): batch helper tests 14, 0 failures, plus one live two request batch (no Swift changed). ART-01, ART-01b and ART-01c (2026-12-18): art only, no Swift changed, tests not run. 5B-P1 and 5B-P2 (2026-12-18): plan only, no Swift changed in the repo; the plan's code passed core 328 and app 552, 0 failures, in a throwaway copy (run again by 5B-P2 after its fixes).

## Paused

Flynn resumed building on 2026-12-14 ("resume building"); it had been paused since 2026-12-13 ("3b"). The ROADMAP order rule now runs the short story and name steps above 5A (API-00, ST-01, NM-01, NM-01b), so Flynn's cast questions reach him early, then 5A-01 onward. If Flynn pauses again, this list applies:
Allowed while paused: API-00, API-01, ST-01, ST-02, NM-01, NM-01b, ART-01.

## Waiting on Flynn

- Flynn, on his phone: when build 1 of 0.5.0 shows in TestFlight (App Store Connect, TestFlight, iOS Builds), add yourself as an internal tester and run the phone checks (`docs/RELEASING.md` section 6, "On the 0.5.0 build"; the unseen list is under Open issues). Not a step; nothing else waits on it.
- NM-01c: run it in an interactive session with the Chrome extension on, because unattended `claude -p` sessions have no Chrome tools: in Terminal `cd ~/Documents/GitHub/mergevale && claude --chrome`, then `/next-step NM-01c`. Its answer (1a 2a) is already recorded; only the browser is missing. NM-02 (rename) waits on it.
- MUS-01 (music loop): needs his yes because it spends ElevenLabs credits. It has no cost yet: `tools/session/next.sh MUS-01` checks the balance and the price first, then asks. Nothing else waits on it.
- Art drafts, not a blocker: open `build/art/characters/preview-r2.html` (six villagers, 4.4 MB) and `build/art/scenes/preview.html` (meadow, Town Hall steps, poster paper, folded second poster, 2.7 MB) on the Mac mini, one file each. Say "approve" or name changes per villager or picture. A change request adds a redo step; the scenes were made to match the villagers as drawn. His approval also decides what testers see: until then the 0.6.0 TestFlight build leaves the drafts out and shows colored circles with first letters (5B plan, D13). Round 1 picks were recorded under your standing rule (ChatGPT for all six); say "A for <name>" if you want Gemini's look for anyone.
- Flynn's standing rule (2026-12-14): take every recommended answer and stop as little as possible. Still stops only for money beyond his plans, a public release, or a question with no recommended option (CLAUDE.md).

## Open issues

- The Claude API sign in (`ant`) renews itself: a free call and a batch on 2026-12-18 worked after the 2026-12-14 expiry. If a later call fails with an auth error, Flynn runs `ant auth login` in Terminal.
- Batch helper (API-01): `build/venv/bin/python tools/batch/batch.py estimate|submit|fetch`, rules in `tools/batch/README.md`. Cached system text over 1,024 tokens is untested. Every batch still needs the estimate shown to Flynn first; `submit` itself refuses a ceiling over $3 (`--max-usd`).

- Art tools (`tools/art/cutout.py`, `character_preview.py`, `scene_preview.py`) run with `build/venv/bin/python`, which now also holds Pillow, numpy and scipy (git-ignored; reinstall with `pip install pillow numpy scipy` if the venv is rebuilt). Sheets on a flat grey background cut out cleanly; round 2 prompts show how (`Art/prompts/characters/round2/README.md`). Flat paper props on a plain teal background use `cutout.cut_prop` (the character `cut()` leaves a fringe on cream); scene prompts and notes are in `Art/prompts/scenes/README.md`.
- Draft art in the build (5B-09): `build/venv/bin/python tools/art/draft_catalog.py`, then `xcodegen generate -q`, puts the 28 drafts in `build/art/DraftArt.xcassets` (git-ignored, optional in `project.yml`). Without it the app shows letters and the daytime scene, and one test skips. A TestFlight archive must be made without the catalog until Flynn approves the art (5B plan D13; Task 16 writes it into `docs/RELEASING.md`).
- Unattended `claude -p` sessions have no file-send tool, so art preview pages are left in `build/art/` and listed here instead of being sent.
- Codex can run core `swift test` only with `--disable-sandbox` (5A-00, 2026-12-14; `procedures/build.md` section 2 has the command). It never runs `xcodebuild`; this session runs app tests.
- Still unseen after the 5A-17 walkthrough (which saw the motion, Settings, Reduce Motion and large text on the simulator; `docs/RELEASING.md` run log): every sound by ear (the 14 sounds were picked by file name, 5A-06, and the order delivered and bell sounds the same way, 5B-06; a swap updates `App/Resources/Sounds/SOURCES.md`), the silent switch, haptics, the press shrink, a Shop buy, VoiceOver (hidden hints and Send to town not read, level card title first), the notes card on a first refusal, iOS 17. Check on a phone now that 0.5.0 (1) is uploaded (5A-TF).
- Scenes (5B-10) seen only as one still picture (the arrival). Not yet seen: the pan and breathing, tapping through lines, Skip, the second poster and the bell, Reduce Motion, VoiceOver and large text in a scene. The poster sheet (5B-11), the Goal card and the order cards (5B-12) the delivery motion (5B-13) and Tansy's tutorial (5B-14) have not been drawn on a screen yet (only measured and tested): her line on both tabs, the hand's tap and drag and its stillness with Reduce Motion, the slide in and out, the tick, Hand over, the glow on the board, the piece's flight, the coins and the count's roll, the town's coin flight after its move into `CoinFlight.swift`, Reduce Motion, VoiceOver and large text. The 5B-16 walkthrough covers them, and also the idle wiggle after a tab trip and the new Start over wording (5B-15).
- 5A review leftovers: items 1, 3 and 4 are fixed (5B-08); 2 and 8 are fixed (5B-15); 5, 6 and 7 are carried to 5C (the plan's `99-after-the-tasks.md`). List: `docs/sessions/logs/5A-17.md`.
- Claude Code was still signed in with the claude.ai plan on 2026-12-18. The autopilot stops rather than run on the Console sign-in; Flynn runs `/login` in Claude Code to renew it.
- The cast is approved (ST-02): `docs/story/chapter-1-cast-poster.md`. ART-01 (2026-12-18) compared the drafts with the five reference games by web text only: the one outfit on record (Pearl Wu, pink suit over a yellow blouse) matches none of the six; no pictures of those casts were viewed, so the look check stays weak. The ART-01 drafts and the ART-01b round 2 sheets (`<name>-r2.png`, cutouts, `preview-r2.html`) are in `build/art/characters/` (not committed); prompts in `Art/prompts/characters/` and `round2/`.
- 5B plan: reviewed and split into `docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/` (the `.md` beside it is the index). Its code goes in with `tools/session/plan_code.py`, not Codex (`procedures/build.md` section 2). Change the task files by hand from now on: `build/5b-scratch` and `build/plan5b/` (`mkplan.py`, `verify.sh`) are from before the review and would bring the old text back. Its 39 new story lines were checked on the web and in the stores by 5B-05 (no match in the places listed, search snippets only; `docs/story/chapter-1-new-lines-check.md`).
- `docs/HANDOFF.md` still describes the dropped "travelling builders" story as direction history; the spec and the cast file are the current ones.

## Decisions (short; details in the spec and logs)

- iPhone first with SwiftUI; Android only later if the game does well (Flynn, 2026-12-13, "1a").
- Claude API set up now for Batch jobs (Flynn, "2b"); every batch needs a cost estimate and his yes.
- One step per session with this folder (Flynn, 2026-12-13).
- Full autonomy inside this repo: commit, push, PR and merge after CI without asking (Flynn, 2026-12-13, "3a"). Widened 2026-12-14: take every recommended answer (TestFlight internal uploads, testers, the game's site pages included); stop only for money beyond his plans, a public release, or no recommended option (see CLAUDE.md).
- Steps allowed while paused kept as listed (Flynn, "4a"). Game name: Printwick (Flynn, "2a"; recorded by NM-01, 2026-12-14). NM-01b found no blocker for Printwick (`docs/story/name-check-printwick.md`); NM-02 also needs NM-01c (live register search).
