# 5B-10: The scene view, and the story switched on

Type: build
Phase: 5B
Session model: sonnet
Branch: phase-5b
Depends on: 5B-09
Gate: none
Task file: docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-10-the-scene-view-and-the-story.md

## Read

(The build procedure is read first, by its Type.)

- docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/00-contract.md
- docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-10-the-scene-view-and-the-story.md

## Files the task touches (from the plan)

- Create: `App/Feel/SceneMotion.swift`, `App/Views/SceneView.swift`
- Create (tests): `AppTests/ScenePlayTests.swift`
- Modify: `App/Model/ScenePlay.swift`, `App/Views/RootView.swift`

## Done when

- Every test step in the task file passes with the counts it expects, and the full core suite still passes.
- The task's commit is on `phase-5b`.

## Notes

- Put the code in with `tools/session/plan_code.py`; Codex only when a block does not fit or a test fails.
- From this task on the game plays its story. Step 4b's screenshot is the first look at it in the repo's own build: open it.
