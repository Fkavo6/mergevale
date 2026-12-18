# 5B-13: The delivery motion

Type: build
Phase: 5B
Session model: sonnet
Branch: phase-5b
Depends on: 5B-12
Gate: none
Task file: docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-13-the-delivery-motion.md

## Read

(The build procedure is read first, by its Type.)

- docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/00-contract.md
- docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-13-the-delivery-motion.md

## Files the task touches (from the plan)

- Create: `App/Feel/CoinFlight.swift`, `App/Feel/DeliveryMotion.swift`, `App/Views/Spot.swift`
- Create (tests): `AppTests/DeliveryMotionTests.swift`
- Modify: `App/Views/BoardView.swift`, `App/Views/ContentView.swift`, `App/Views/OrderRow.swift`, `App/Views/TownView.swift`

## Done when

- Every test step in the task file passes with the counts it expects, and the full core suite still passes.
- The task's commit is on `phase-5b`.

## Notes

- Put the code in with `tools/session/plan_code.py`; Codex only when a block does not fit or a test fails.
