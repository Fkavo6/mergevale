# 5A-08: Haptic and motion mapping

Type: build
Phase: 5A
Session model: sonnet
Branch: phase-5a
Depends on: 5A-07
Gate: none
Task file: docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/task-08-haptic-and-motion-mapping.md

## Read

- docs/sessions/procedures/build.md
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/00-contract.md
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/task-08-haptic-and-motion-mapping.md

## Files the task touches (from the plan)

- Create: `App/Feel/FeelHaptic.swift`
- Modify: `App/Feel/FeelMapping.swift` (Task 7's file: append `FeelMotion` at the end of the file)
- Test: `AppTests/FeelMappingTests.swift` (Task 7's file: add `import SwiftUI` at the top; append the classes `FeelHapticTests` and `FeelMotionTests` at the end of the file)

## Done when

- Every test step in the task file passes with the counts it expects, and the full core suite still passes.
- The task's commit is on `phase-5a`.

## Notes

None.
