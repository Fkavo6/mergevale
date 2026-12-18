# 5B-08: The model: scenes as a cover, and three leftovers from 5A

Type: build
Phase: 5B
Session model: sonnet
Branch: phase-5b
Depends on: 5B-07
Gate: none
Task file: docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-08-the-model-scenes-as-a-cover.md

## Read

(The build procedure is read first, by its Type.)

- docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/00-contract.md
- docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-08-the-model-scenes-as-a-cover.md

## Files the task touches (from the plan)

- Create: `App/Model/ScenePlay.swift`
- Create (tests): `AppTests/GameModelSceneTests.swift`
- Modify: `App/Feel/ViewSounds.swift`, `App/Model/GameModel.swift`, `App/Views/BoardView.swift`, `App/Views/ContentView.swift`, `App/Views/RootView.swift`, `App/Views/StorageRow.swift`, `App/Views/TownGridView.swift`, `App/Views/TownToolRow.swift`, `App/Views/TownView.swift`
- Modify (tests): `AppTests/GameModelLevelMomentTests.swift`, `AppTests/ViewSoundsTests.swift`

## Done when

- Every test step in the task file passes with the counts it expects, and the full core suite still passes.
- The task's commit is on `phase-5b`.

## Notes

- Put the code in with `tools/session/plan_code.py`; Codex only when a block does not fit or a test fails.
