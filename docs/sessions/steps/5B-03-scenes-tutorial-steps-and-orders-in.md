# 5B-03: Scenes, tutorial steps and orders in the save (version 7)

Type: build
Phase: 5B
Session model: sonnet
Branch: phase-5b
Depends on: 5B-02
Gate: none
Task file: docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-03-scenes-tutorial-steps-and-orders-in.md

## Read

(The build procedure is read first, by its Type.)

- docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/00-contract.md
- docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-03-scenes-tutorial-steps-and-orders-in.md

## Files the task touches (from the plan)

- Create: `Packages/MergevaleCore/Sources/MergevaleCore/Orders.swift`
- Create (tests): `Packages/MergevaleCore/Tests/MergevaleCoreTests/StoryTests.swift`
- Modify: `Packages/MergevaleCore/Sources/MergevaleCore/GameState.swift`, `Packages/MergevaleCore/Sources/MergevaleCore/Story.swift`
- Modify (tests): `AppTests/GameModelBuildTests.swift`, `Packages/MergevaleCore/Tests/MergevaleCoreTests/GameStateTownTests.swift`, `Packages/MergevaleCore/Tests/MergevaleCoreTests/SaveUpgradeTests.swift`

## Done when

- Every test step in the task file passes with the counts it expects, and the full core suite still passes.
- The task's commit is on `phase-5b`.

## Notes

- Put the code in with `tools/session/plan_code.py`; Codex only when a block does not fit or a test fails.
