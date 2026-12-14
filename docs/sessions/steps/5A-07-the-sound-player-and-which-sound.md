# 5A-07: The sound player and which sound each event plays

Type: build
Phase: 5A
Session model: sonnet
Branch: phase-5a
Depends on: 5A-06
Gate: none
Task file: docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/task-07-the-sound-player-and-which-sound.md

## Read

- docs/sessions/procedures/build.md
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/00-contract.md
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/task-07-the-sound-player-and-which-sound.md

## Files the task touches (from the plan)

- Create: `App/Feel/FeelMapping.swift` (FeelSound here; Task 8 adds FeelMotion to this file)
- Create: `App/Feel/SoundPlayer.swift`
- Test: `AppTests/FeelMappingTests.swift` (Task 8 appends two more test classes to this file)
- Test: `AppTests/SystemSoundPlayerTests.swift`

## Done when

- Every test step in the task file passes with the counts it expects, and the full core suite still passes.
- The task's commit is on `phase-5a`.

## Notes

None.
