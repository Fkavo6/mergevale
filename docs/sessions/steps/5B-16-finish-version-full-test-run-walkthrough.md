# 5B-16: Finish: version, full test run, walkthrough, docs and report

Type: phase-end
Phase: 5B
Session model: opus
Branch: phase-5b
Depends on: 5B-15
Gate: none
Task file: docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-16-finish-version-full-test-run-walkthrough.md

## Read

(The phase end procedure is read first, by its Type.)

- docs/sessions/procedures/build.md (sections 1, 4, 5 and 6)
- docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/99-after-the-tasks.md (carried to 5C)
- docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/00-contract.md
- docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-16-finish-version-full-test-run-walkthrough.md

## Files the task touches (from the plan)

- Modify: `project.yml` (`MARKETING_VERSION`), `docs/HANDOFF.md` (section 3 and one line of section 4), `docs/RELEASING.md` (section 3, the tester list, the run log), `README.md` (a new last section)
- Throwaway, never committed (all under the git-ignored `build/`): `build/seed5b/`, `build/5b-seeds/`, `build/5b-uitests/`, `build/5b-walk.sh`, `build/5b-walk/`, `build/5b-walk-target.py`, `build/5b-docs-edit.py`, `build/5b-*.log`

## Done when

- Every test step in the task file passes with the counts it expects, and the full core suite still passes.
- The task's commit is on `phase-5b`.

## Notes

- Put the code in with `tools/session/plan_code.py`; Codex only when a block does not fit or a test fails.
- This is the 5B phase end: `docs/sessions/procedures/phase-end.md`. Push, PR and merge are step 5B-RL; the TestFlight upload is step 5B-TF. Do not stop to wait for Flynn's review: the report goes to him and the next step follows.
- If the walkthrough and the review do not fit one session, end after the test runs and the docs, and add `5B-16b` (review and report) to ROADMAP.
- Test cases the 5B-P2 review found missing; add them in Step 11 with the review's other fixes (the counts then go up by as many): `gardenerArrives` and `firstParkBed` due together play in that order; so do `townHallStarted` and `onlyTheBell`; Bryn's story order waits until the Flower basket has landed.
