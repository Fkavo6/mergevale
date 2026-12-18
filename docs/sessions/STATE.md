# Build state

The one file every session reads first. `/end-step` rewrites it at the end of each step. Keep it under about 60 lines; history goes in `logs/`.

Next step: 5A-TF
Paused: no
Work folder: /Users/flynnkavanaugh/Documents/GitHub/mergevale
Branch: main
Last step done: 5A-RL
Last work commit: d034fd5
Tests last run: core 282, 0 failures (5A-RL, 2026-12-18); app 469, 0 failures (5A-17, 2026-12-14, full run on the spare simulator; no code changed since). Phase 5A is merged into main (PR #5); 5A-TF runs first, ahead of the ROADMAP order, so the tested 0.5.0 (1) is uploaded before NM-02 renames the app; after it the order rule applies again (ST-02, NM-01c, NM-02).

## Paused

Flynn resumed building on 2026-12-14 ("resume building"); it had been paused since 2026-12-13 ("3b"). The ROADMAP order rule now runs the short story and name steps above 5A (API-00, ST-01, NM-01, NM-01b), so Flynn's cast questions reach him early, then 5A-01 onward. If Flynn pauses again, this list applies:
Allowed while paused: API-00, API-01, ST-01, ST-02, NM-01, NM-01b, ART-01.

## Waiting on Flynn

- Nothing. Flynn's standing rule (2026-12-14): take every recommended answer and stop as little as possible; ST-02 (1a 2a 3a), NM-01c (1a 2a) and 5A-TF (1a, upload) are recorded in their step files. Still stops only for money beyond his plans, a public release, or a question with no recommended option (CLAUDE.md).

## Open issues

- The Claude API sign in (`ant`) renews itself: a free call on 2026-12-18 worked after the 2026-12-14 expiry. If a later call fails with an auth error, Flynn runs `ant auth login` in Terminal.

- Codex can run core `swift test` only with `--disable-sandbox` (5A-00, 2026-12-14; `procedures/build.md` section 2 has the command). It never runs `xcodebuild`; this session runs app tests.
- Still unseen after the 5A-17 walkthrough (which saw the motion, Settings, Reduce Motion and large text on the simulator; `docs/RELEASING.md` run log): every sound by ear (the 14 sounds were picked by file name, 5A-06; a swap updates `App/Resources/Sounds/SOURCES.md`), the silent switch, haptics, the press shrink, a Shop buy, VoiceOver (hidden hints and Send to town not read, level card title first), the notes card on a first refusal, iOS 17. Check on a phone after 5A-TF.
- For 5B-P1: the 5A whole branch review's minor items (idle nudge re-arms without a touch, D11; two sounds for one tap when held jingles release, D12; a banner swallowed under the level card, D4; and five more) are listed with file and line in `docs/sessions/logs/5A-17.md`. Fix or carry them in the 5B plan.
- Claude Code was still signed in with the claude.ai plan on 2026-12-18. The autopilot stops rather than run on the Console sign-in; Flynn runs `/login` in Claude Code to renew it.
- ST-01 checked the cast: `docs/story/chapter-1-cast-poster.md`. The look check is weak (no outfits or props seen for the five reference games; Merge Mansion and Travel Town rosters not opened). ART-01 compares the drawn drafts against those games' cast art before Flynn picks.
- For SPEC-5B: the chapter end should wait for both town level 3 and the bell (level 3 usually comes first); Tansy guides the tutorial; order cards and the poster Goal card are proposals the spec must add.

## Decisions (short; details in the spec and logs)

- iPhone first with SwiftUI; Android only later if the game does well (Flynn, 2026-12-13, "1a").
- Claude API set up now for Batch jobs (Flynn, "2b"); every batch needs a cost estimate and his yes.
- One step per session with this folder (Flynn, 2026-12-13).
- Full autonomy inside this repo: commit, push, PR and merge after CI without asking (Flynn, 2026-12-13, "3a"). Widened 2026-12-14: take every recommended answer (TestFlight internal uploads, testers, the game's site pages included); stop only for money beyond his plans, a public release, or no recommended option (see CLAUDE.md).
- Steps allowed while paused kept as listed (Flynn, "4a"). Game name: Printwick (Flynn, "2a"; recorded by NM-01, 2026-12-14). NM-01b found no blocker for Printwick (`docs/story/name-check-printwick.md`); NM-02 also needs NM-01c (live register search).
