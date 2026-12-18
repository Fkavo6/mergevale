# 5B-02: What the Goal card asks for

Type: build
Phase: 5B
Session model: sonnet
Branch: phase-5b
Depends on: 5B-01
Gate: none
Task file: docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-02-what-the-goal-card-asks-for.md

## Read

(The build procedure is read first, by its Type.)

- docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/00-contract.md
- docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-02-what-the-goal-card-asks-for.md

## Files the task touches (from the plan)

- Create (tests): `Packages/MergevaleCore/Tests/MergevaleCoreTests/GoalTests.swift`
- Modify: `Packages/MergevaleCore/Sources/MergevaleCore/Board.swift`, `Packages/MergevaleCore/Sources/MergevaleCore/Poster.swift`

## Done when

- Every test step in the task file passes with the counts it expects, and the full core suite still passes.
- The task's commit is on `phase-5b`.

## Notes

- Put the code in with `tools/session/plan_code.py`; Codex only when a block does not fit or a test fails.
