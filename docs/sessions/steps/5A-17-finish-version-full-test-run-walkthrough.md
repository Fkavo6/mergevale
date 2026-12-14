# 5A-17: Finish: version, full test run, walkthrough, docs and report

Type: phase-end
Phase: 5A
Session model: opus
Branch: phase-5a
Depends on: 5A-16
Gate: none
Task file: docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/task-17-finish-version-full-test-run-walkthrough.md

## Read

- docs/sessions/procedures/build.md (the finish task's code and doc changes go through Codex the same way)
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/99-after-the-tasks.md (carried to 5B, writers' notes)
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/00-contract.md
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/task-17-finish-version-full-test-run-walkthrough.md

## Files the task touches (from the plan)

- Modify: `project.yml` (line 15, `MARKETING_VERSION`), `docs/HANDOFF.md` (section 3, lines 32-40), `docs/RELEASING.md` (line 5 the Status paragraph, lines 102-103, a new tester list and run log entry at line 109 `## Run log`), `README.md` (lines 88 and 96, which name the old Start over question and the round arrow)
- Throwaway, never committed (all under the gitignored `build/`): `build/seedpkg/` (a copy of the core package with one extra test file that writes the walkthrough save), `build/5a-*.log`, `build/5a-shots/`, `build/5a-docs-edit.py`, `build/walkthrough-save.json`

## Done when

- Every test step in the task file passes with the counts it expects, and the full core suite still passes.
- The task's commit is on `phase-5a`.

## Notes

- This is the 5A phase end. Push, PR and merge are step 5A-RL (no yes needed once CI passes); the TestFlight upload is step 5A-TF and needs Flynn's yes. Where task 17's README, HANDOFF and report text says push and merge need his yes, write instead that 5A-RL pushes and merges after CI and only the TestFlight upload needs his yes. Do not stop to wait for Flynn's review: the report goes to him and the next step follows.
- If the walkthrough plus the review do not fit one session, end after the test runs and docs, and add `5A-17b review and report` to ROADMAP.
