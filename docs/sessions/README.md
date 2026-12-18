# How the build runs: one step per session

Every piece of work to launch is a small step in `ROADMAP.md`. Each step runs in its own fresh Claude Code session, so no session carries a long, stale history, and each session reads only the few files its step needs.

## For Flynn: running the next step

1. In Terminal: `cd ~/Documents/GitHub/mergevale && tools/session/next.sh`
   It reads `STATE.md`, prints the step and its model, and opens Claude Code on that model with the step started. To run a particular step: `tools/session/next.sh ST-01`. To pick the model yourself: `tools/session/next.sh ST-01 opus`.
2. The session checks the repo, does the step, verifies it, commits on the branch, writes a log, updates `STATE.md` and `ROADMAP.md`, and stops with a short report.
3. Answer its questions if it asks any, then close it (`/exit`) and run `next.sh` again for the next step.

Hands off: `tools/session/autopilot.sh` runs the steps one after another, each in its own fresh unattended session (`claude -p` on the step's model, auto permission mode), saves each report in `build/sessions/`, and stops when the next thing needs Flynn, a step does not finish cleanly, or Claude Code is no longer signed in with the claude.ai plan. `touch build/sessions/STOP` stops it before the next step. A Claude Code session can also run it in the background and relay the reports.

Already inside Claude Code? `/clear` then `/next-step` does the same in the current session window, but keeps the model you are on.

Pause or resume: tell any session "pause the build" or "resume the build"; it records `Paused:` in `STATE.md` (in its step's last commit, or in a `State:` commit if no step ran). While paused, only the steps listed there run.

Answers: when a step waits on you, `STATE.md` lists it under Waiting on Flynn. Answer in any session ("NM-01: a"); the session writes your answer into the step file and STATE, so the step can run.

For sessions: When Flynn answers the gate of the step this session is running, the answer goes into that step file and rides in the step's log and state commit. Any other change to STATE outside a step (pause, resume, or an answer for a different step, which is also written into that step file) is committed on its own: `git add` STATE (and the step file), message `State: <what changed>`, with the trailers. Then the session stops or runs `/next-step`.

## Files

- `STATE.md`: where things stand: next step, branch, work folder, test counts, what waits on Flynn, open issues. Read first by every session.
- `ROADMAP.md`: every step to launch, in order, with its type, session model and what it needs.
- `steps/`: one file per step: what to read, what to do, when it is done. `_template.md` is the blank.
- `procedures/`: how each kind of step runs: `build`, `plan` (specs and plans), `research`, `art`, `phase-end`, `general`.
- `logs/`: one short log per finished step (what changed, how it was checked, what was not).
- `../../CLAUDE.md`: the rules Claude Code loads in every session in this repo.
- `../../.claude/skills/next-step` and `end-step`: the start and finish routines.
- `../../tools/session/`: `next.sh` (the launcher), `split_plan.py` (splits a plan into one file per task and checks nothing was lost), `make_steps.py` (writes a build step per task file).

## Who does the work

Sessions run without asking inside this repo: they commit, push, open PRs and merge into `main` once CI passes (Flynn, 2026-12-13). Since 2026-12-14 they also take every recommended option, TestFlight internal uploads, internal testers and the game's site pages included; they stop only for money beyond his plans, a public release, or a question with no recommended option (`CLAUDE.md`).

Codex (GPT, through ai-bridge) writes the code, cheap Claude agents (Haiku, Sonnet) run tests and checks, and the session model (Sonnet for build steps, Opus for specs, plans and phase ends) reviews and commits. Bulk text can go to the Claude Batch API at half price, with a cost estimate and Flynn's yes first.

## Plans are split

A plan is written whole, reviewed, then split into `00-contract.md` (decisions, shared names, code style), one `task-NN-*.md` per task, and `99-after-the-tasks.md`. The original path becomes an index. Joining the parts in order gives back the reviewed plan byte for byte (`split_plan.py` checks this).
