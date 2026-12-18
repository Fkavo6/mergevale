# 5B-05: Chapter 1's words: check the new lines, then the text file and its loader

Type: build
Phase: 5B
Session model: sonnet
Branch: phase-5b
Depends on: 5B-04
Gate: none
Task file: docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-05-chapter-1-s-words-check-the.md

## Read

(The build procedure is read first, by its Type.)

- docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/00-contract.md
- docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-05-chapter-1-s-words-check-the.md

## Files the task touches (from the plan)

- Create: `App/Model/StoryText.swift`, `App/Resources/Story/chapter-1.json`, `docs/story/chapter-1-new-lines-check.md`
- Create (tests): `AppTests/StoryTextTests.swift`

## Done when

- Every test step in the task file passes with the counts it expects, and the full core suite still passes.
- The task's commit is on `phase-5b`.

## Notes

- Put the code in with `tools/session/plan_code.py`; Codex only when a block does not fit or a test fails.
- Step 1, the web and store check of the 39 new lines, comes before any code. If a line has to change, change it in this task file's JSON block. If Task 14's tests quote it (Step 1 says which lines), change it in `docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-14-tansy-s-tutorial-and-the-pointing.md` too, and commit both task files with the step.
