# Mergevale: rules for every Claude Code session

Mergevale is a SwiftUI merge game for iPhone (iOS 17+) by Dune Water Studio LLC. Game rules live in the pure Swift package `Packages/MergevaleCore` (no UI imports, also tested on Linux CI). The app is in `App/`, app tests in `AppTests/`, art sources in `Art/`. `project.yml` (XcodeGen) is the project source.

## One step per session

The work is split into small steps listed in `docs/sessions/ROADMAP.md`. Each session does exactly one step and then stops, so every step starts with a fresh context.

- Start: run the `next-step` skill (`/next-step`). It reads `docs/sessions/STATE.md` and the step file and tells you what to read.
- Read only what the step lists. Do not read `docs/HANDOFF.md`, whole plans, other task files or old logs unless the step says so. Plans are split: one file per task.
- Finish: run the `end-step` skill (`/end-step`). STATE changes outside a step (pause, resume, Flynn's answers) follow `docs/sessions/README.md`. It verifies, commits, writes the step log, updates STATE and ROADMAP, and reports. Then stop: never start the next step in the same session.
- If a step turns out too big, finish a clean slice, add the rest to ROADMAP as a new step, and end.
- Brain notes (Obsidian): in this repo, step sessions skip the start-of-session brain read from the global CLAUDE.md; STATE and the step file replace it. Spec, plan and phase-end steps still read the Mergevale brain note, and phase-end steps update the brain.

## Who does what (keep Claude usage low)

- Code is written by Codex (GPT) through the ai-bridge `code` tool, in the work folder named in STATE. This session reviews the diff, tests, fixes small things and commits.
- Haiku subagents: running and summarizing tests, mechanical edits, web and store searches.
- Sonnet subagents: comparing a diff with its task file, fixing compile errors Codex could not.
- Each step file names its session model (`Session model:`). Build, research and art steps run on Sonnet; spec, plan and phase-end steps run on Opus.
- Workflows: a few agents at most, on Haiku or Sonnet, unless the step says otherwise.
- Bulk text that does not need files or tools can go to the Claude Batch API (`ant` CLI, half price). Give Flynn the cost estimate and get his yes for each batch.

## Hard rules

- Autonomy (Flynn, 2026-12-13: "dont ask for permission to commit or merge to the repo. I want this project to be as autonomous as possible. and should have full control of the project and all files within it."): in this repo, commit, push, open PRs, merge into `main` (merge commit, only after the tests pass and CI is green), and edit or delete any file, branch or worktree of this project, without asking. This overrides the global rules on asking before commits and on Flynn merging his own PRs, for this repo only.
- Standing rule (Flynn, 2026-12-14): "continue with all recommended answers. stop as little as possible. do all tasks regarding the pinwick project automatically now and in the future." So every question that has a recommended option is answered with it: write `Flynn's answer (YYYY-MM-DD): the recommended option, <what it is> (standing rule)` under the step's Notes and keep going; report the choice instead of waiting. This covers TestFlight internal uploads, adding Flynn as an internal tester, App Store Connect changes for this app, the studio site pages for this game, and changes outside the repo that a step needs (ai-bridge settings, for example).
- Still stop for Flynn only for: spending money beyond his existing plans (ElevenLabs credits or a paid plan, Claude API batches over a few dollars, domains), a public release (submitting for App Store review, external testers, launch), a question with no recommended option, and anything the auto mode check blocks (do the rest, then list it for him).
- The iPhone 17 simulator whose id starts with 60D753E3 holds Flynn's own save: never boot it, install on it, erase it or name it in a command (not even to filter a list: to check the test simulator, use `xcrun simctl list devices | grep E4EC7AA6`). Tests and UI checks use E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED.
- Stage files by explicit path (`git add <paths>`). Never commit `Mergevale.xcodeproj`, `App/Info.plist` or anything in `build/`.
- The repo is public: no secrets, keys, private emails, AI art drafts or video frames in commits. API keys never go in this repo or in `~/.zshrc`.
- No em dashes or en dashes in code, comments, strings or docs. U.S. spelling.
- Commits end with the `Co-Authored-By` and `Claude-Session` lines the harness gives.
- Never copy a reference game's look, characters, items, names or premise. Check new names and premises on the web and in the stores before showing them, report what was searched, and never call anything "original".
- ElevenLabs and the Claude API spend money: check the balance or estimate the cost first, get Flynn's yes for each batch, never repeat a generation to retry.

## Commands

- Core tests: `cd Packages/MergevaleCore && swift test` (one class: `swift test --filter <Class>`)
- Regenerate the project after adding or removing files: `xcodegen generate -q`
- App tests: `xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test 2>&1 | tail -30` (one class: add `-only-testing:MergevaleTests/<Class>`)
- Release steps: `docs/RELEASING.md` (each upload needs Flynn's yes).

## Talking to Flynn

Lead with the answer, keep it short, plain language, define a tool or term the first time. Questions are numbered with the recommended option first; he answers like "1a 2b". Say what was verified and what was not.
