# Roadmap: every step to launch, one session each

Platform: iPhone first, built with SwiftUI (Flynn, 2026-12-13, "1a"); Android only later if the game does well.

How to read a line: `- [ ] <id> <type>, <session model>: <title> (needs <steps>)`. `[x]` means done, with the date; `[-]` means skipped, with the date and why, and counts as done for needs. "Flynn" in needs means it waits for his answer or action. Each step has a file in `docs/sessions/steps/` (a session writes a missing one from `_template.md` when it reaches the line).

Order rule: the next step is the first open line, top to bottom, whose step needs are all ticked and that is not waiting on Flynn; if none qualifies, `Next step: none`. A step is waiting on Flynn when its ROADMAP needs include "Flynn" and his answer or yes is not yet recorded under `## Notes` in its step file (as `Flynn's answer (YYYY-MM-DD): ...`). Waiting steps are listed by id under `## Waiting on Flynn` in STATE, each with what he must do. While `Paused: yes`, only the steps STATE allows while paused qualify. `/end-step` applies the rule and writes the result into `STATE.md`.

Phases further out have only their planning steps listed. Their build steps (`<phase>-01` onward) are written by that phase's split step, because the task list comes from its plan.

## Setup

- [x] S-00 general, opus: Session system: CLAUDE.md, next and end skills, procedures, steps, launcher (2026-12-13)
- [x] API-00 general, haiku: Claude API sign in, credits and a test call (needs Flynn) (2026-12-14)

## Story and name (not building; allowed while the build is paused)

- [x] ST-01 research, sonnet: Check the cast and chapter 1 draft, write it up, ask Flynn (needs none) (2026-12-14)
- [x] ST-02 research, sonnet: Record Flynn's cast answers and settle chapter 1 (needs ST-01, Flynn) (2026-12-18)
- [x] NM-01 general, haiku: Pick the game name (needs Flynn) (2026-12-14, Printwick)
- [x] NM-01b research, sonnet: Trademark and domain check for a new name, only if renaming (needs NM-01) (2026-12-14, no blocker seen; live registers not reached, see NM-01c)
- [ ] NM-01c research, sonnet: Live USPTO and TMview search for Printwick in a browser page (NM-01b could not reach the registers) (needs NM-01b, Flynn) (blocked 2026-12-18: unattended session had no Chrome tools, see log; run interactively with `claude --chrome`)
- [ ] NM-02 general, sonnet: Rename in the app, store record and site, only if renaming; each outside change needs Flynn's yes (needs NM-01b, NM-01c, 5A-17)

## Phase 5A: feel and sound (plan split, one task per step)

- [x] 5A-00 general, sonnet: Set up the work folder, branch and test baselines (needs S-00, Flynn) (2026-12-14)
- [x] 5A-01 build, sonnet: Branch and core pair finder (needs 5A-00) (2026-12-14)
- [x] 5A-02 build, sonnet: Feel log and board events (needs 5A-01) (2026-12-14)
- [x] 5A-03 build, sonnet: Town feel events and holding them under a cover (needs 5A-02) (2026-12-14)
- [x] 5A-04 build, sonnet: Level moment as a cover (needs 5A-03) (2026-12-14)
- [x] 5A-05 build, sonnet: Feel switches in the settings store (needs 5A-04) (2026-12-14)
- [x] 5A-06 build, sonnet: Bundled sounds (needs 5A-05) (2026-12-14)
- [x] 5A-07 build, sonnet: The sound player and which sound each event plays (needs 5A-06) (2026-12-14)
- [x] 5A-08 build, sonnet: Haptic and motion mapping (needs 5A-07) (2026-12-14)
- [x] 5A-09 build, sonnet: Feel director, and sounds and haptics from RootView (needs 5A-08) (2026-12-14)
- [x] 5A-10 build, sonnet: BoardGeometry, the board's cell math in one testable place (needs 5A-09) (2026-12-14)
- [x] 5A-11 build, sonnet: Board motion (needs 5A-10) (2026-12-14)
- [x] 5A-12 build, sonnet: Town motion (coins fly to a rolling count, buildings settle with a dust puff, the energy count pulses) (needs 5A-11) (2026-12-14)
- [x] 5A-13 build, sonnet: Level card (needs 5A-12) (2026-12-14)
- [x] 5A-14 build, sonnet: Town tab badge (needs 5A-13) (2026-12-14)
- [x] 5A-15 build, sonnet: Idle nudge (needs 5A-14) (2026-12-14)
- [x] 5A-16 build, sonnet: Settings sheet, press feel and sounds on buttons (needs 5A-15) (2026-12-14)
- [x] 5A-17 phase-end, opus: Finish: version, full test run, walkthrough, docs and report (needs 5A-16) (2026-12-14)
- [x] 5A-RL general, sonnet: Release 5A: push, PR, merge into main once CI passes (needs 5A-17) (2026-12-18, PR #5, merge d034fd5)
- [x] 5A-TF general, sonnet: TestFlight upload of 0.5.0 for internal testing (needs 5A-RL, Flynn) (2026-12-18, uploaded from 38abffb)

## Phase 5B: orders, story scenes, chapter 1, tutorial

- [x] API-01 general, sonnet: Batch API helper script (needs API-00; nothing before 5B uses it) (2026-12-18)
- [x] SPEC-5B plan, opus: Update the phase 5 spec for the poster story (needs ST-02, NM-01) (2026-12-18)
- [x] ART-01 art, sonnet: Character sheet drafts for the six villagers (needs ST-02) (2026-12-18)
- [x] ART-01b art, sonnet: Finish the character art Flynn picked (needs ART-01, Flynn) (2026-12-18; Flynn has not yet looked at the page, see STATE)
- [x] ART-01c art, sonnet: Two scene backgrounds (crossroads meadow, Town Hall steps), the poster's paper and the folded second poster, to match the picked characters (needs ART-01b, SPEC-5B) (2026-12-18; Flynn has not yet looked at the page, see STATE)
- [x] 5B-P1 plan, opus: Write the 5B plan (needs SPEC-5B, 5A-17) (2026-12-18)
- [x] 5B-P2 plan, opus: Review the 5B plan, split it, make its steps (needs 5B-P1) (2026-12-18)
- [x] 5B-01 build, sonnet: The villagers and the poster's eight lines (needs 5B-P2) (2026-12-18)
- [x] 5B-02 build, sonnet: What the Goal card asks for (needs 5B-01) (2026-12-18)
- [x] 5B-03 build, sonnet: Scenes, tutorial steps and orders in the save (version 7) (needs 5B-02) (2026-12-18)
- [x] 5B-04 build, sonnet: Making and delivering orders (needs 5B-03) (2026-12-18)
- [x] 5B-05 build, sonnet: Chapter 1's words: check the new lines, then the text file and its loader (needs 5B-04) (2026-12-18)
- [x] 5B-06 build, sonnet: Two sounds and the delivery in the feel log (needs 5B-05) (2026-12-18)
- [x] 5B-07 build, sonnet: The model: orders after every action, handing over, villagers' lines (needs 5B-06) (2026-12-18)
- [x] 5B-08 build, sonnet: The model: scenes as a cover, and three leftovers from 5A (needs 5B-07) (2026-12-18)
- [x] 5B-09 build, sonnet: Draft art in the build, portraits, and Len in the Shop (needs 5B-08) (2026-12-18)
- [x] 5B-10 build, sonnet: The scene view, and the story switched on (needs 5B-09) (2026-12-18)
- [x] 5B-11 build, sonnet: The whole poster as a sheet (needs 5B-10) (2026-12-18)
- [x] 5B-12 build, sonnet: The Goal card and the order cards above the board (needs 5B-11) (2026-12-18)
- [x] 5B-13 build, sonnet: The delivery motion (needs 5B-12) (2026-12-18)
- [x] 5B-14 build, sonnet: Tansy's tutorial and the pointing hand (needs 5B-13) (2026-12-18)
- [x] 5B-15 build, sonnet: Small leftovers from the 5A review (needs 5B-14) (2026-12-18)
- [x] 5B-16 phase-end, opus: Finish: version, full test run, walkthrough, docs and report (needs 5B-15) (2026-12-18)
- [ ] MUS-01 general, sonnet: Music loop with ElevenLabs: balance check, cost, Flynn's yes for the batch (needs SPEC-5B, Flynn)
- [x] 5B-RL general, sonnet: Release 5B: push, PR, merge into main once CI passes (needs 5B-16) (2026-12-18, PR #6)
- [x] 5B-TF general, sonnet: TestFlight upload of the 5B build (needs 5B-RL, Flynn) (2026-12-18, 0.6.0 (1) uploaded, processing not checked)

## Phase 5C: the discover board and the new look

- [x] ART-02 art, sonnet: Gouache redraw drafts of pieces, generators and buildings (needs ART-01b) (2026-12-18; Flynn has not yet looked at the page, see STATE)
- [ ] ART-02b art, sonnet: Finish the board and town art Flynn picked, then make the three board scenes (lumberyard, quarry, meadow) and the new app icon in the same look, shown to him before the icon replaces the current one (spec section 6.2) (needs ART-02, Flynn)
- [ ] 5C-P1 plan, opus: Write the 5C plan (spec section 6) (needs 5B-RL)
- [ ] 5C-P2 plan, opus: Review the 5C plan, split it, make its steps (needs 5C-P1)
- [ ] 5C-RL general, sonnet: Release 5C: push, PR, merge into main once CI passes (needs the 5C finish step)
- [ ] 5C-TF general, sonnet: TestFlight upload of the 5C build (needs 5C-RL, Flynn)

## Phase 6: idle layer (villagers work while you are away, capped)

- [ ] 6-S1 plan, opus: Write the phase 6 spec for Flynn's review (needs 5C-RL)
- [ ] 6-P1 plan, opus: Write the phase 6 plan (needs 6-S1, Flynn)
- [ ] 6-P2 plan, opus: Review, split, make steps (needs 6-P1)
- [ ] 6-RL general, sonnet: Release 6: push, PR, merge into main once CI passes (needs the 6 finish step)
- [ ] 6-TF general, sonnet: TestFlight upload of the phase 6 build (needs 6-RL, Flynn)

## Phase 7: server and accounts (before the store)

- [ ] 7-R1 research, sonnet: Hosting and server options with costs, Sign in with Apple, account deletion rules (needs 6-RL)
- [ ] 7-S1 plan, opus: Write the phase 7 spec for Flynn's review (needs 7-R1, Flynn)
- [ ] 7-P1 plan, opus: Write the phase 7 plan (needs 7-S1, Flynn)
- [ ] 7-P2 plan, opus: Review, split, make steps (needs 7-P1)
- [ ] 7-SITE general, sonnet: Privacy policy rewrite on the studio site; publishing needs Flynn's yes (needs 7-S1, Flynn)
- [ ] 7-RL general, sonnet: Release 7: push, PR, merge into main once CI passes (needs the 7 finish step)
- [ ] 7-TF general, sonnet: TestFlight upload of the phase 7 build (needs 7-RL, Flynn)

## Phase 8: store and Gems

- [ ] 8-F1 general, haiku: Flynn signs Apple's Paid Apps Agreement and adds banking and tax (needs Flynn)
- [ ] 8-S1 plan, opus: Write the phase 8 spec for Flynn's review (needs 7-RL)
- [ ] 8-P1 plan, opus: Write the phase 8 plan (needs 8-S1, Flynn)
- [ ] 8-P2 plan, opus: Review, split, make steps (needs 8-P1)
- [ ] 8-SITE general, sonnet: Privacy policy update for purchases; publishing needs Flynn's yes (needs 8-S1, Flynn)
- [ ] 8-RL general, sonnet: Release 8: push, PR, merge into main once CI passes (needs the 8 finish step)
- [ ] 8-TF general, sonnet: TestFlight upload of the phase 8 build (needs 8-RL, 8-F1, Flynn)

## Final art and launch

- [ ] ART-LLC art, sonnet: Shipping art set made on an account the LLC holds (ChatGPT Business or the API) (needs ART-02b, Flynn)
- [ ] L-S1 plan, opus: Events and live ops spec, then its plan and steps (needs 8-RL)
- [ ] L-01 research, sonnet: Trademark and domain check for the final name, if NM-01b did not cover it (needs NM-01)
- [ ] L-02 general, sonnet: App Store listing: screenshots, description, keywords, age rating, App Privacy answers (needs 8-RL)
- [ ] L-03 general, sonnet: External TestFlight testers (Apple beta review); needs Flynn's yes (needs L-02, Flynn)
- [ ] L-04 general, sonnet: Soft launch checklist and review of results (2 to 6 weeks of calendar time) (needs L-03, Flynn)
- [ ] L-05 general, opus: Launch (needs L-04, Flynn)
