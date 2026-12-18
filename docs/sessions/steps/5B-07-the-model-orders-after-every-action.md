# 5B-07: The model: orders after every action, handing over, villagers' lines

Type: build
Phase: 5B
Session model: sonnet
Branch: phase-5b
Depends on: 5B-06
Gate: none
Task file: docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-07-the-model-orders-after-every-action.md

## Read

(The build procedure is read first, by its Type.)

- docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/00-contract.md
- docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-07-the-model-orders-after-every-action.md

## Files the task touches (from the plan)

- Create (tests): `AppTests/GameModelOrderTests.swift`
- Modify: `App/Model/GameModel.swift`, `App/Model/Notice.swift`, `App/Views/NoticeBanner.swift`, `App/Views/RootView.swift`

## Done when

- Every test step in the task file passes with the counts it expects, and the full core suite still passes.
- The task's commit is on `phase-5b`.

## Notes

- Put the code in with `tools/session/plan_code.py`; Codex only when a block does not fit or a test fails.
