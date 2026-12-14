# Build state

The one file every session reads first. `/end-step` rewrites it at the end of each step. Keep it under about 60 lines; history goes in `logs/`.

Next step: 5A-00
Paused: no
Work folder: /Users/flynnkavanaugh/Documents/GitHub/mergevale
Branch: phase-5
Last step done: S-00
Last work commit: 04f650a
Tests last run: core 273, app 279 (end of phase 4B, 2026-12-13); not run since.

## Paused

Flynn resumed building on 2026-12-14 ("resume building"); it had been paused since 2026-12-13 ("3b"). Next step set to 5A-00 so building starts now; after it the ROADMAP order rule runs the short story and name steps above 5A (ST-01, NM-01, NM-01b), so Flynn's cast questions reach him early, plus the quick API-00 check, then 5A-01 onward. If Flynn pauses again, this list applies:
Allowed while paused: API-00, API-01, ST-01, ST-02, NM-01, NM-01b, ART-01.

## Waiting on Flynn

- Nothing right now. (API-00: signed in 2026-12-14; its session checks credits and makes one tiny test call.)

## Open issues

- Codex's sandbox could not run `swift test` on 2026-12-13 (clang module cache under `~/.cache`: Operation not permitted). `procedures/build.md` now points the cache into the project; 5A-00 tests whether that works.
- Codex's untested Task 1 draft is saved at `build/5a-00/task-01-codex-draft.patch` for comparison only; the side copy is removed and Codex may now edit this checkout (2026-12-14). 5A-01 redoes the task cleanly.
- Claude Code's own sign-in can end any time before 2026-12-17; the autopilot stops rather than run on the Console sign-in. Flynn runs `/login` in Claude Code to renew it.
- GPT's cast and chapter 1 draft (not checked) is in `build/story/chapter-1-gpt-draft-2026-12-13.md`; ST-01 checks it.

## Decisions (short; details in the spec and logs)

- iPhone first with SwiftUI; Android only later if the game does well (Flynn, 2026-12-13, "1a").
- Claude API set up now for Batch jobs (Flynn, "2b"); every batch needs a cost estimate and his yes.
- One step per session with this folder (Flynn, 2026-12-13).
- Full autonomy inside this repo: commit, push, PR and merge after CI without asking; TestFlight, testers, site, money and outside changes still ask (Flynn, 2026-12-13, "3a"; see CLAUDE.md).
- Steps allowed while paused kept as listed (Flynn, "4a"). Game name: Printwick (Flynn, "2a"; NM-01 records it).
