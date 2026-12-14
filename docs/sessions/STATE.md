# Build state

The one file every session reads first. `/end-step` rewrites it at the end of each step. Keep it under about 60 lines; history goes in `logs/`.

Next step: 5A-RL
Paused: no
Work folder: /Users/flynnkavanaugh/Documents/GitHub/mergevale
Branch: phase-5a
Last step done: 5A-17
Last work commit: 7a4d02f
Tests last run: core 282, 0 failures; app 469, 0 failures (5A-17, 2026-12-14, full runs on the spare simulator; unchanged since 5A-16).

## Paused

Flynn resumed building on 2026-12-14 ("resume building"); it had been paused since 2026-12-13 ("3b"). The ROADMAP order rule now runs the short story and name steps above 5A (API-00, ST-01, NM-01, NM-01b), so Flynn's cast questions reach him early, then 5A-01 onward. If Flynn pauses again, this list applies:
Allowed while paused: API-00, API-01, ST-01, ST-02, NM-01, NM-01b, ART-01.

## Waiting on Flynn

- ST-02 (cast answers): read `docs/story/chapter-1-cast-poster.md` section 9 and answer three questions, for example "1a 2a 3a" (recommended first). 1: how Tansy found the player (a: hired directly, b: answered a poster). 2: a child villager later (a: a household child with an adult handling orders, b: adults only). 3: the six characters (a: approved, with Bryn Marlow replacing the clashing gardener name; b: changes). Record the answers under Notes in `docs/sessions/steps/ST-02-record-cast-answers.md`.
- NM-01c (name check, not urgent: NM-02 runs after 5A): answer two questions, for example "1a 2a". 1: who searches the live USPTO register and TMview for PRINTWICK (a: a Claude session in your Chrome with the Claude in Chrome extension, run while you are there; b: you search tmsearch.uspto.gov and tmdn.org/tmview yourself and paste what you find). 2: domain, since printwick.com is taken (a: decide at NM-02, nothing bought now; b: register printwick.app now, price checked first). Record under Notes in `docs/sessions/steps/NM-01c-live-trademark-register-search.md`.
- 5A-TF (TestFlight upload of 0.5.0 (1), after 5A-RL merges): answer 1a (yes, upload for internal testing; recommended, since sound and haptics can only be checked on a phone) or 1b (not yet). Record under Notes in `docs/sessions/steps/5A-TF-testflight-upload.md`.

## Open issues

- The Claude API sign in (`ant`) expires 2026-12-14 08:08 -05:00. Its test call worked before that; whether the token renews itself is unverified. If a later `ant` call fails with an auth error, Flynn runs `ant auth login` in Terminal again (API-00 log).

- Codex can run core `swift test` only with `--disable-sandbox` (5A-00, 2026-12-14; `procedures/build.md` section 2 has the command). It never runs `xcodebuild`; this session runs app tests.
- Still unseen after the 5A-17 walkthrough (which saw the motion, Settings, Reduce Motion and large text on the simulator; `docs/RELEASING.md` run log): every sound by ear (the 14 sounds were picked by file name, 5A-06; a swap updates `App/Resources/Sounds/SOURCES.md`), the silent switch, haptics, the press shrink, a Shop buy, VoiceOver (hidden hints and Send to town not read, level card title first), the notes card on a first refusal, iOS 17. Check on a phone after 5A-TF.
- For 5B-P1: the 5A whole branch review's minor items (idle nudge re-arms without a touch, D11; two sounds for one tap when held jingles release, D12; a banner swallowed under the level card, D4; and five more) are listed with file and line in `docs/sessions/logs/5A-17.md`. Fix or carry them in the 5B plan.
- Claude Code's own sign-in can end any time before 2026-12-17; the autopilot stops rather than run on the Console sign-in. Flynn runs `/login` in Claude Code to renew it.
- ST-01 checked the cast: `docs/story/chapter-1-cast-poster.md`. The look check is weak (no outfits or props seen for the five reference games; Merge Mansion and Travel Town rosters not opened). ART-01 compares the drawn drafts against those games' cast art before Flynn picks.
- For SPEC-5B: the chapter end should wait for both town level 3 and the bell (level 3 usually comes first); Tansy guides the tutorial; order cards and the poster Goal card are proposals the spec must add.

## Decisions (short; details in the spec and logs)

- iPhone first with SwiftUI; Android only later if the game does well (Flynn, 2026-12-13, "1a").
- Claude API set up now for Batch jobs (Flynn, "2b"); every batch needs a cost estimate and his yes.
- One step per session with this folder (Flynn, 2026-12-13).
- Full autonomy inside this repo: commit, push, PR and merge after CI without asking; TestFlight, testers, site, money and outside changes still ask (Flynn, 2026-12-13, "3a"; see CLAUDE.md).
- Steps allowed while paused kept as listed (Flynn, "4a"). Game name: Printwick (Flynn, "2a"; recorded by NM-01, 2026-12-14). NM-01b found no blocker for Printwick (`docs/story/name-check-printwick.md`); NM-02 also needs NM-01c (live register search).
