# 5A-15: Idle nudge

Type: build
Phase: 5A
Session model: sonnet
Branch: phase-5a
Depends on: 5A-14
Gate: none
Task file: docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/task-15-idle-nudge.md

## Read

- docs/sessions/procedures/build.md
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/00-contract.md
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/task-15-idle-nudge.md

## Files the task touches (from the plan)

- Modify: `App/Model/GameModel.swift` (insert after line 29, `isAskingAboutNotes`; first line of `tapCell` at 121 to 122, `pick` at 152 to 153, `drop` at 158 to 159, `newGame` at 163 to 164; insert before line 173, the doc comment of `setCovered`; `sendSelectedToTown` at 219 to 220; `tapEnergy` at 567 to 568) Line numbers here are from the start of 5A; after Tasks 2 to 4 they are about: tapCell 148, pick 189, drop 195, newGame 200, the setCovered doc comment 218, sendSelectedToTown 290, tapEnergy 701. Match by the quoted text.
- Create: `App/Feel/IdleNudge.swift` (holds `IdleNudge` and `IdleNudgeTimer`)
- Modify: `App/Views/BoardView.swift` (Task 11's version of the file, matched by text: insert after the `drag` state; insert after the end of the `GeometryReader`; insert after the cell's `.frame(width: side, height: side)`; replace the drag's `.onEnded` block)
- Test: `AppTests/GameModelTouchTests.swift` (new)
- Test: `AppTests/IdleNudgeTests.swift` (new)

## Done when

- Every test step in the task file passes with the counts it expects, and the full core suite still passes.
- The task's commit is on `phase-5a`.

## Notes

None.
