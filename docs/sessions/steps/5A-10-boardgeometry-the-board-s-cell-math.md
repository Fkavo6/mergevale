# 5A-10: BoardGeometry, the board's cell math in one testable place

Type: build
Phase: 5A
Session model: sonnet
Branch: phase-5a
Depends on: 5A-09
Gate: none
Task file: docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/task-10-boardgeometry-the-board-s-cell-math.md

## Read

- docs/sessions/procedures/build.md
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/00-contract.md
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/task-10-boardgeometry-the-board-s-cell-math.md

## Files the task touches (from the plan)

- Create: `App/Views/BoardGeometry.swift`
- Modify: `App/Views/BoardView.swift` (line 17 `gap`; line 25 the side; line 79 the drop cell; lines 91 to 124 the position and the private math)
- Test: `AppTests/BoardGeometryTests.swift` (new)

## Done when

- Every test step in the task file passes with the counts it expects, and the full core suite still passes.
- The task's commit is on `phase-5a`.

## Notes

None.
