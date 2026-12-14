# Build state

The one file every session reads first. `/end-step` rewrites it at the end of each step. Keep it under about 60 lines; history goes in `logs/`.

Next step: 5A-17
Paused: no
Work folder: /Users/flynnkavanaugh/Documents/GitHub/mergevale
Branch: phase-5a
Last step done: 5A-16
Last work commit: 4da081c
Tests last run: core 282, 0 failures (5A-16, 2026-12-14; unchanged). App 469, 0 failures (5A-16, 2026-12-14; 6 new ViewSoundsTests, 5 new GameModelNotesTests, 3 new ViewTextTests).

## Paused

Flynn resumed building on 2026-12-14 ("resume building"); it had been paused since 2026-12-13 ("3b"). The ROADMAP order rule now runs the short story and name steps above 5A (API-00, ST-01, NM-01, NM-01b), so Flynn's cast questions reach him early, then 5A-01 onward. If Flynn pauses again, this list applies:
Allowed while paused: API-00, API-01, ST-01, ST-02, NM-01, NM-01b, ART-01.

## Waiting on Flynn

- ST-02 (cast answers): read `docs/story/chapter-1-cast-poster.md` section 9 and answer three questions, for example "1a 2a 3a" (recommended first). 1: how Tansy found the player (a: hired directly, b: answered a poster). 2: a child villager later (a: a household child with an adult handling orders, b: adults only). 3: the six characters (a: approved, with Bryn Marlow replacing the clashing gardener name; b: changes). Record the answers under Notes in `docs/sessions/steps/ST-02-record-cast-answers.md`.
- NM-01c (name check, not urgent: NM-02 runs after 5A): answer two questions, for example "1a 2a". 1: who searches the live USPTO register and TMview for PRINTWICK (a: a Claude session in your Chrome with the Claude in Chrome extension, run while you are there; b: you search tmsearch.uspto.gov and tmdn.org/tmview yourself and paste what you find). 2: domain, since printwick.com is taken (a: decide at NM-02, nothing bought now; b: register printwick.app now, price checked first). Record under Notes in `docs/sessions/steps/NM-01c-live-trademark-register-search.md`.

## Open issues

- The Claude API sign in (`ant`) expires 2026-12-14 08:08 -05:00. Its test call worked before that; whether the token renews itself is unverified. If a later `ant` call fails with an auth error, Flynn runs `ant auth login` in Terminal again (API-00 log).

- Codex can run core `swift test` only with `--disable-sandbox` (5A-00, 2026-12-14; `procedures/build.md` section 2 has the command). It never runs `xcodebuild`; this session runs app tests.
- The 14 bundled sounds were picked by file name and length, not by ear (5A-06, 2026-12-14). The 5A-17 walkthrough on the phone is the first listen; a swap updates `App/Resources/Sounds/SOURCES.md`. The sound player's tests (5A-07) never play audio either, so the ambient session, the player pools and the rising merge pitch are first heard in that walkthrough. Likewise the haptics (5A-08) are only mapped and compared in tests, never felt, until that walkthrough. 5A-09 wired both to RootView through the feel director; it is tested only against a fake player and a launch smoke check (no tapping), so the first real sound and haptic from a tap is that walkthrough too.
- 5A-11 board motion was seen only through a launch screenshot and timed snapshots of a throwaway hosted test that called the model directly (spawn arc, send to town flight, rest pose). Not seen: touch taps and drags through the wrapped cells (including a drag during a flight and rapid taps), the refused shake, the tap merge pull and sparkles, VoiceOver focus, and Reduce Motion. First sight is the 5A-17 walkthrough; no tap tool is installed on this Mac and nothing was installed unattended (5A-11 log).
- 5A-12 town motion was checked only by tests (432 pass) and a launch screenshot of the Board. Not seen: coin flights and the rolling count, the settle and dust puff, a finish held under the Shop or while the app is away, Reduce Motion, large text, and the energy pulse (the level card now exists, but closing it needs a tap). First sight is the 5A-17 walkthrough; no tap tool is installed on this Mac and nothing was installed unattended (5A-12 log).
- 5A-16 Settings sheet: seen only as the gear in the board header on a launch screenshot (no clipping). The sheet was never drawn on a screen (a throwaway render came out blank) and nothing that needs a tap was tried: opening it, the switches and a relaunch, the notes row and the system prompt, Start over (Cancel and confirm), Close and swipe down, the press feel on the gear, Shop, buy and Build, and every button and sheet sound. Record in the 5A-17 walkthrough whether Mergevale's page in the Settings app shows a Notifications row after the prompt was answered Don't Allow (5A-16 log).
- 5A-15 idle nudge: the wiggle was seen once, from a launch screen recording (about 10 s after the board appeared, both Twigs turned; frame at 12.5 s). Not seen: a second wiggle not happening, a tap or drag re-arming the wait, nothing while a piece is picked or dragged or under the Start over dialog, the wait after returning from the Town tab, a tap during a wiggle, Reduce Motion. First sight of those is the 5A-17 walkthrough (5A-15 log).
- 5A-14 town tab badge was checked only by tests (440 pass); the manual check was skipped (needs taps). Not seen: the badge after a send, clearing on opening Town, Reduce Motion, large text, and the energy pulse after a level refill (5A-12 and 5A-13 left that for this check too). First sight is the 5A-17 walkthrough (5A-14 log).
- 5A-13 level card was seen on a screen only at launch, from a seeded catch-up (screenshots: confetti early, gone later, card stays; largest text fits). Not seen: taps (the half second delay, closing from the dim area, the card or Continue), Reduce Motion, the jingle and haptic, VoiceOver focus and the escape gesture, the banner after the card closes, the three line layout. First sight is the 5A-17 walkthrough (5A-13 log).
- Codex's untested Task 1 draft is saved at `build/5a-00/task-01-codex-draft.patch` for comparison only; the side copy is removed and Codex may now edit this checkout (2026-12-14). 5A-01 redid the task cleanly without it; the patch can be deleted at the phase end.
- Claude Code's own sign-in can end any time before 2026-12-17; the autopilot stops rather than run on the Console sign-in. Flynn runs `/login` in Claude Code to renew it.
- ST-01 checked the cast: `docs/story/chapter-1-cast-poster.md`. The look check is weak (no outfits or props seen for the five reference games; Merge Mansion and Travel Town rosters not opened). ART-01 compares the drawn drafts against those games' cast art before Flynn picks.
- For SPEC-5B: the chapter end should wait for both town level 3 and the bell (level 3 usually comes first); Tansy guides the tutorial; order cards and the poster Goal card are proposals the spec must add.

## Decisions (short; details in the spec and logs)

- iPhone first with SwiftUI; Android only later if the game does well (Flynn, 2026-12-13, "1a").
- Claude API set up now for Batch jobs (Flynn, "2b"); every batch needs a cost estimate and his yes.
- One step per session with this folder (Flynn, 2026-12-13).
- Full autonomy inside this repo: commit, push, PR and merge after CI without asking; TestFlight, testers, site, money and outside changes still ask (Flynn, 2026-12-13, "3a"; see CLAUDE.md).
- Steps allowed while paused kept as listed (Flynn, "4a"). Game name: Printwick (Flynn, "2a"; recorded by NM-01, 2026-12-14). NM-01b found no blocker for Printwick (`docs/story/name-check-printwick.md`); NM-02 also needs NM-01c (live register search).
