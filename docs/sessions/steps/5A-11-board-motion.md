# 5A-11: Board motion

Type: build
Phase: 5A
Session model: sonnet
Branch: phase-5a
Depends on: 5A-10
Gate: none
Task file: docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/task-11-board-motion.md

## Read

- docs/sessions/procedures/build.md
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/00-contract.md
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/task-11-board-motion.md

## Files the task touches (from the plan)

- Create: `App/Feel/BoardMotion.swift` (`CellMotion`, `PiecePose`, `View.piecePose(_:)`, `BoardGhost`, `BoardMotionPlan`, `BoardMotion`)
- Create: `App/Views/Sparkle.swift`
- Create: `App/Views/BoardGhostView.swift`
- Modify: `App/Views/CellView.swift` (lines 8 to 12 the stored properties; lines 62 to 64 the end of `picture`, which also stops taking taps; lines 76 to 77 the end of `badge`)
- Modify: `App/Views/BoardView.swift` (the whole file, as Task 10 left it)
- Test: `AppTests/BoardMotionTests.swift` (new)

## Done when

- Every test step in the task file passes with the counts it expects, and the full core suite still passes.
- The task's commit is on `phase-5a`.

## Notes

None.
