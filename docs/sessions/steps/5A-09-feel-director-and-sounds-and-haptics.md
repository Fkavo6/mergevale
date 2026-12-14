# 5A-09: Feel director, and sounds and haptics from RootView

Type: build
Phase: 5A
Session model: sonnet
Branch: phase-5a
Depends on: 5A-08
Gate: none
Task file: docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/task-09-feel-director-and-sounds-and-haptics.md

## Read

- docs/sessions/procedures/build.md
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/00-contract.md
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/task-09-feel-director-and-sounds-and-haptics.md

## Files the task touches (from the plan)

- Create: `App/Feel/FeelDirector.swift`
- Modify: `App/MergevaleApp.swift` (lines 5 to 24: stored properties, `init`, `body`)
- Modify: `App/Views/RootView.swift` (lines 5 to 8 stored properties; lines 30 to 34 the notice announcement, new modifiers after it; lines 68 to 69 the `readWebTime` doc comment, new helper before it; line 75 end of file, new struct after it. Line numbers are from the file before this task's first edit; find each snippet by its text.)
- Test: `AppTests/FeelDirectorTests.swift` (new)

## Done when

- Every test step in the task file passes with the counts it expects, and the full core suite still passes.
- The task's commit is on `phase-5a`.

## Notes

None.
