# 5A-14: Town tab badge

Type: build
Phase: 5A
Session model: sonnet
Branch: phase-5a
Depends on: 5A-13
Gate: none
Task file: docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/task-14-town-tab-badge.md

## Read

- docs/sessions/procedures/build.md
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/00-contract.md
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/task-14-town-tab-badge.md

## Files the task touches (from the plan)

- Modify: `App/Views/RootView.swift` (line 8 state; lines 11-16 the TabView; after the last line of the file, the new `RootTab` enum)
- Test: `AppTests/ViewTextTests.swift` (append inside the class, after its last test; Tasks 12 and 13 added tests there)
- Test: `AppTests/GameModelFeelTests.swift` (append inside the class, after its last test; the file is Task 2's)

## Done when

- Every test step in the task file passes with the counts it expects, and the full core suite still passes.
- The task's commit is on `phase-5a`.

## Notes

None.
