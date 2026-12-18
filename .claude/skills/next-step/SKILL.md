---
name: next-step
description: Start the next Mergevale build step in this fresh session. Reads docs/sessions/STATE.md and the step file, checks the repo, then runs the step by its procedure. Use when Flynn types /next-step, says "next step", "go", or names a step id like "run 5A-03" at the start of a session.
---

# Next step

Do these in order. Read nothing else until the step tells you to.

1. Read `docs/sessions/STATE.md`.
   - If Flynn named a step id, that is the step. Otherwise the step is the `Next step:` line. If that says `none`, reply with the `## Waiting on Flynn` list and stop.
   - If `Paused: yes`: a step listed under `## Paused` as allowed while paused runs as normal. Any other step runs only if Flynn's message in this session says to resume. Do not edit STATE now (the tree must stay clean for the checks); `/end-step` sets `Paused: no` in its log and state commit. Otherwise reply with the paused state and the steps allowed while paused, and stop.
2. Find the step file: `docs/sessions/steps/<id>-*.md`.
   - If there is no file but `docs/sessions/ROADMAP.md` lists the step, write one from `docs/sessions/steps/_template.md` using the ROADMAP line, show it to Flynn in two or three lines, and continue.
   - Models rank haiku, then sonnet, then opus. If the step's `Session model:` ranks above this session's model, stop and give Flynn the command `tools/session/next.sh <id>`. If they are equal, continue. If this session ranks above it, say so in one line and continue.
3. Check the repo in the work folder from STATE: `git -C <work folder> status -sb` and `git -C <work folder> log --oneline -3`. The branch must match `Branch:`, the tree must be clean (untracked files under `build/` are fine), and the newest commit must include `docs/sessions/STATE.md` (check: `git -C <work folder> log -1 --format=%h` equals `git -C <work folder> log -1 --format=%h -- docs/sessions/STATE.md`), which shows the last session ended through `/end-step` or a state commit. On a mismatch, report it and stop.
4. Check that every step in `Depends on:` is ticked (`[x]`) in `docs/sessions/ROADMAP.md`. If not, say which and stop.
5. If the step has `Gate: before` and no `Flynn's answer (...)` line under its `## Notes`: if Flynn's message in this session already answers it, add that line to the step file (replacing the "(No answer recorded yet...)" line) and continue (the step's log and state commit includes the step file); otherwise, if the gate question has a recommended option and is not on the still-stop list in `CLAUDE.md`, record `Flynn's answer (YYYY-MM-DD): the recommended option, ... (standing rule)` under Notes and continue (Flynn's standing rule, 2026-12-14); only if it has no recommended option or is on that list, ask it (numbered, recommended option first) and stop without editing any file.
6. Read the procedure for the step's `Type:` in `docs/sessions/procedures/<type>.md`, then the files under the step's `## Read`. Nothing else. Paths are relative to the work folder.
7. Do the step. Delegate per `CLAUDE.md`: Codex writes code, Haiku runs tests and searches, Sonnet reviews diffs.
8. When the step is done, or blocked on Flynn, run the `end-step` skill. Never start another step in this session.
