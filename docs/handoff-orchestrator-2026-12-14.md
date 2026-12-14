# Printwick (repo: mergevale): handoff for the orchestrating session

Written 2026-12-14 at the end of the session that built the one step per session system and ran phase 5A. Read this whole file, then `CLAUDE.md`, `docs/sessions/README.md` and `docs/sessions/STATE.md`. Nothing else is needed to start.

## 1. Flynn's standing instructions (verbatim, 2026-12-14)

"continue with all recommended answers. stop as little as possible. do all tasks regarding the pinwick project automatically now and in the future."

("pinwick" means Printwick, the game's new name.) Earlier, 2026-12-13: "dont ask for permission to commit or merge to the repo. I want this project to be as autonomous as possible. and should have full control of the project and all files within it."

What this means in practice (also written into `CLAUDE.md`):
- Every question with a recommended option is answered with that option. Record it in the step file it belongs to (`Flynn's answer (YYYY-MM-DD): the recommended option, ... (standing rule)`), keep going, and tell Flynn the choice afterward.
- Commit, push, open PRs, merge into `main` after CI is green, delete project branches and files, upload to TestFlight for internal testing, add Flynn as an internal tester, change App Store Connect settings for this app and the game's studio site pages: all without asking.
- Still stop for Flynn only for: spending money beyond his existing plans (ElevenLabs credits or a paid plan, Claude API batches over a few dollars, domains), a public release (submitting for App Store review, external testers, launch), a question with no recommended option, and anything the auto mode check blocks (do the rest, then list it for him).
- Talk to Flynn briefly: lead with the answer, plain language, numbered options with the recommended one first, say what was verified and what was not. No em or en dashes anywhere.

## 2. Your job: orchestrate, do not build

You are the overview session. You do not write game code or run steps yourself (except the one case in section 5). You run the autopilot, read each step's report, fix the session system when it breaks, apply the standing rule to any new question, and relaunch, until nothing is left that you may do. Keep your own context small: read logs with `tail`, not whole files.

The loop:
1. Preflight, all read only:
   - `cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && git status -sb && git log --oneline -3`: the tree is clean and on the `Branch:` in STATE.
   - `claude auth status`: `"authMethod": "claude.ai"`. If it says anything else, stop and tell Flynn to run `/login` in Claude Code, so nothing is billed to his Console account. His Claude Code sign-in can end any time before 2026-12-17.
   - `DRY_RUN=1 tools/session/next.sh`: prints the next step and its model.
2. Start the autopilot in the background (Bash with `run_in_background: true`): `cd /Users/flynnkavanaugh/Documents/GitHub/mergevale && tools/session/autopilot.sh 30`. It runs one step at a time, each in a fresh unattended `claude -p` session on the step's model (auto permission mode, no prompts), saves each session's output in `build/sessions/<time>-<step>.log`, prints the last 40 lines of each report, and exits when: no step is ready, a step fails or makes no state commit, Claude Code is not on the claude.ai plan, the count is reached, or `build/sessions/STOP` exists. Do not poll it; you are notified when it exits.
3. When it exits, read the tail of its output and the newest log or two in `build/sessions/`. Then:
   - If it stopped because a step broke: find the cause (log, `git log`, `git status`), fix the session system or the step file, commit as `State: <what>` (the newest commit must always include `docs/sessions/STATE.md`, or the next session's repo check stops), and relaunch.
   - If it stopped on a usage limit ("You've hit your 5-hour limit, resets ..."): tell Flynn the reset time in one line. When he says continue (or you are woken after the reset), relaunch.
   - If `Next step: none`: read `## Waiting on Flynn` in STATE. Apply the standing rule to any question with a recommended option (write the answer into that step file, remove it from the waiting list, commit as `State: ...`) and relaunch. Report to Flynn only what truly needs him (section 1 list).
4. After each autopilot run, send Flynn one short report: steps done (ids), test counts from STATE, anything merged or uploaded, choices you made for him, and what is next. Then continue without waiting for a reply.

## 3. How the session system works (details in `docs/sessions/README.md`)

- `docs/sessions/STATE.md`: next step, work folder, branch, last commits, test counts, waiting list, open issues, decisions. Every session reads it first; `/end-step` rewrites it.
- `docs/sessions/ROADMAP.md`: every step to launch, in order, with type, model and needs. Order rule: the first open line whose needs are ticked and that is not waiting on Flynn. `[x]` done, `[-]` skipped.
- `docs/sessions/steps/<id>-*.md`: one file per step (Read list, Do, Done when, Notes with Flynn's answers). A missing one is written from `_template.md` by the session that reaches it. Build steps point at one task file of a split plan.
- `docs/sessions/procedures/`: build, plan, research, art, phase-end, general.
- `.claude/skills/next-step` and `end-step`: the start and finish routines every step session runs.
- `tools/session/next.sh` (one interactive step), `tools/session/autopilot.sh` (many unattended steps), `split_plan.py` and `make_steps.py` (used by plan steps to split a plan and write its build steps).
- Who does the work inside a step: Codex (GPT, through the ai-bridge `code` tool) writes code in this checkout; Haiku and Sonnet agents run tests and compare diffs; the step's session model reviews and commits. Opus only for spec, plan and phase-end steps.

## 4. Where things stand (2026-12-14)

- Repo: `/Users/flynnkavanaugh/Documents/GitHub/mergevale` (public on GitHub as Fkavo6's mergevale; still named Mergevale in code until NM-02 renames it). Branch `phase-5a`, 72 commits ahead of `origin/main` (40dd607, phase 4B), not pushed yet. No open PRs.
- Phase 5A (feel and sound) is built and checked: motion, sounds, haptics, level card, Town tab badge, idle wiggle, Settings sheet; version 0.5.0 (1). Tests: core 282, app 469, 0 failures. The 5A-17 simulator walkthrough passed; sounds by ear, haptics, the silent switch, VoiceOver and iOS 17 still need a real phone. Eight minor review items are listed in `docs/sessions/logs/5A-17.md` for the 5B plan.
- Done steps: S-00, API-00 (Claude API signed in; test call worked), 5A-00 to 5A-17, ST-01 (cast checked: `docs/story/chapter-1-cast-poster.md`), NM-01 (Printwick), NM-01b (no blocker seen: `docs/story/name-check-printwick.md`).
- Next step: 5A-RL (Sonnet): push `phase-5a`, open the PR, wait for CI, merge with a merge commit, delete the branch. The first try stopped on the usage limit before doing anything. No step file yet; the session writes it.
- Answers recorded by the standing rule (2026-12-14), so these run without Flynn:
  - 5A-TF: 1a, upload 0.5.0 (1) to TestFlight for internal testing after the merge (`docs/RELEASING.md`).
  - ST-02: 1a 2a 3a (Tansy hired the player directly; a household child later, an adult handles orders; the six characters approved, with Bryn Marlow replacing the clashing gardener name).
  - NM-01c: 1a 2a (a Claude session searches the live USPTO and TMview registers in Chrome; the domain is decided at NM-02, nothing bought).
- Expected order after 5A-RL: 5A-TF, ST-02, NM-01c, NM-02 (rename), API-01 (Batch API helper), SPEC-5B (Opus), ART-01 (character art drafts on Flynn's ChatGPT plan through ai-bridge), MUS-01, 5B-P1 and 5B-P2 (Opus: write, review and split the 5B plan; they create the 5B build steps), then the 5B build steps, 5B-RL, 5B-TF, and on through ROADMAP to phases 5C, 6, 7, 8 and launch.

## 5. Known issues and special cases

- NM-01c needs the Claude in Chrome tools, which an unattended `claude -p` session may not have. If the autopilot stops on it or it ends blocked, do NM-01c yourself in this session with Claude in Chrome (Flynn's logged-in Chrome; load the tools in one ToolSearch call), following its step file, then run `/end-step` for it and relaunch the autopilot.
- MUS-01 (ElevenLabs music loop) spends money and may need a paid ElevenLabs plan: on the still-stop list. Check the balance, give Flynn the cost and the license limits (allowed only while the game earns under $500,000 lifetime and the studio under $1,000,000 a year; a plan held by the LLC may need the Scale tier), and wait for his yes. Mark it skipped or move it later if it would block other work.
- Claude API (`ant`): signed in to Flynn's Console account, workspace "Mergevale". The OAuth token expired 2026-12-14 08:08 -05:00; whether it renews itself is unverified. If an `ant` call fails with an auth error, Flynn runs `ant auth login` in Terminal (tell him; never take a key in chat). Batches over a few dollars need his yes.
- Codex runs core tests only with `--disable-sandbox` (in `procedures/build.md`); it never runs `xcodebuild`, so step sessions run the app tests.
- ai-bridge: `codeRoots` now includes `~/Documents/GitHub` (old file in `build/5a-00/ai-bridge-config.before.json`). Open: Flynn chose "4a" (patch the bug where two Gemini image jobs running at once save each other's images, in `~/repositories/ai-bridge/handlers.mjs`: keep only the file Gemini names in its reply). The auto mode check refused that edit on 2026-12-13. Under the standing rule you may try it once, citing Flynn's "4a"; if refused again, leave it, run Gemini image jobs one at a time, and list it for Flynn.
- Art: drafts on Flynn's personal ChatGPT plan; the shipping set is made later on an account the LLC holds (step ART-LLC). Drafts never go into the public repo (keep them in `build/`).
- The repo is public: no secrets, keys, private emails, AI art drafts or video frames in commits. Never commit `Mergevale.xcodeproj`, `App/Info.plist` or `build/`. Stage by explicit path.
- Simulator 60D753E3 holds Flynn's own save: never boot, install on, erase or name it in any command. Tests use E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED.
- Never copy a reference game's look, characters, items, names or premise; check new names and premises on the web and in the stores, and never call anything "original".

## 6. Memory and notes

- Claude's project memory (`~/.claude/projects/-Users-flynnkavanaugh-Documents-GitHub-mergevale/memory/`) holds: repo full autonomy, go with recommended, fresh session per step, save usage routing, story originality check, and others.
- Obsidian brain: `~/Library/Mobile Documents/com~apple~CloudDocs/Claude-Obsidian-Brain/70-Projects/Business-and-Life/Mergevale.md`. Update it at phase ends with a Haiku agent (the `brain-update` skill); review its diff.
- Older background: `docs/HANDOFF.md` (only for spec, plan and phase-end work).

## 7. First thing to do

Run the preflight in section 2, then start `tools/session/autopilot.sh 30` in the background and tell Flynn in one line that the build is running again, starting with 5A-RL.
