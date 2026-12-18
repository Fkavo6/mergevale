# 5B-12: The Goal card and the order cards above the board

Type: build
Phase: 5B
Session model: sonnet
Branch: phase-5b
Depends on: 5B-11
Gate: none
Task file: docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-12-the-goal-card-and-the-order.md

## Read

(The build procedure is read first, by its Type.)

- docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/00-contract.md
- docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-12-the-goal-card-and-the-order.md

## Files the task touches (from the plan)

- Create: `App/Model/GoalText.swift`, `App/Views/GoalCard.swift`, `App/Views/OrderCard.swift`, `App/Views/OrderRow.swift`
- Create (tests): `AppTests/GoalTextTests.swift`, `AppTests/OrderRowTests.swift`
- Modify: `App/Model/GameModel.swift`, `App/Views/BoardView.swift`, `App/Views/CellView.swift`, `App/Views/ContentView.swift`
- Delete: `App/Views/BoardHintPanel.swift`
- Delete (tests): `AppTests/BoardHintPanelTests.swift`

## Done when

- Every test step in the task file passes with the counts it expects, and the full core suite still passes.
- The task's commit is on `phase-5b`.

## Notes

- Put the code in with `tools/session/plan_code.py`; Codex only when a block does not fit or a test fails.
- Step 0 deletes the hint panel and its tests with `git rm`. `plan_code.py` never deletes, so do it first, or the app count comes out 2 too high.
