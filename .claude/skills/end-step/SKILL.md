---
name: end-step
description: Finish the current Mergevale build step - verify, commit, write the step log, update ROADMAP and STATE, report to Flynn, and stop. Use when a step's work is done or blocked, or when Flynn types /end-step.
---

# End step

1. Verify: run every check under the step file's `## Done when`. Record exact counts (core tests, app tests) and anything skipped. A check that fails means the step is not done: either fix it now or end the step as blocked.
2. Commit the step's own work on the step's branch, by explicit paths, with the message the task gives (or `<step id>: <what changed>`), and this session's trailers.
3. Write `docs/sessions/logs/<step id>.md`:
   - Result: done, partly done (what is left), or blocked (on what).
   - Changed: files and commits (short hashes).
   - Verified: commands run and counts.
   - Not verified: what could not be checked and why.
   - Problems and plan fixes: anything that did not match the plan, and how it was handled.
   - Follow-ups: new steps added to ROADMAP, questions for Flynn.
   Keep it under about 40 lines.
4. Update `docs/sessions/ROADMAP.md`: tick the step `[x]` with the date, or leave it open with "(partly done, see log)". Add any new steps in the right place.
5. Update `docs/sessions/STATE.md`: `Next step:` (the ROADMAP order rule; `none` if no step qualifies), `Last step done:` (only when the step was ticked done; a partly done or blocked step leaves it as it was and stays the `Next step:` unless it now waits on Flynn), `Last work commit:` (the step's own commit, short hash), `Tests last run:`, the `Waiting on Flynn` and `Open issues` lists, and `Paused:` if Flynn said to pause or resume in this session. Before listing a question for Flynn, apply his standing rule in `CLAUDE.md`: if it has a recommended option and is not on the still-stop list, record that option as his answer in the step file it belongs to and do not list it as waiting. A step is waiting on Flynn when its ROADMAP needs include "Flynn" and his answer or yes is not yet recorded under `## Notes` in its step file (as `Flynn's answer (YYYY-MM-DD): ...`). Waiting steps are listed by id under `## Waiting on Flynn` in STATE, each with what he must do; the list may also hold items that are not steps, such as resuming the build. Remove open issues the step resolved. Keep it under about 60 lines; move history to the log, not STATE.
6. Commit the log, ROADMAP and STATE together, as the last commit of the step: `git add docs/sessions/logs/<id>.md docs/sessions/ROADMAP.md docs/sessions/STATE.md` (plus any step file you edited) and `git commit -m "<step id>: log and state"` with the trailers. The next session checks that the newest commit includes STATE. If the branch is `main`, push it now (`git push origin main`), so GitHub never falls behind.
7. If this was a phase's last step, also follow `docs/sessions/procedures/phase-end.md` items 4 and 5 (brain update, handoff) if they were not done yet.
8. Report to Flynn, short:
   - First line: the verdict (step id done, partly done or blocked) and one reason.
   - What changed, how it was verified (counts), what was not verified.
   - Next step: its id, title and session model, and the command to start it in a fresh session: `tools/session/next.sh` (run from the repo folder in Terminal).
   - Numbered questions, recommended option first, if any.
9. Stop. Do not start the next step in this session.
