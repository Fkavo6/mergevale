# 5A-02: Feel log and board events

Type: build
Phase: 5A
Session model: sonnet
Branch: phase-5a
Depends on: 5A-01
Gate: none
Task file: docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/task-02-feel-log-and-board-events.md

## Read

- docs/sessions/procedures/build.md
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/00-contract.md
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/task-02-feel-log-and-board-events.md

## Files the task touches (from the plan)

- Create: `App/Feel/FeelEvent.swift`
- Modify: `App/Model/GameModel.swift`: lines 32 to 34 (`collectFlash`, `flashCount`), 121 to 149 (`tapCell`), 158 to 161 (`drop`), 163 to 171 (`newGame`), 226 to 228 (`sendSelectedToTown`, the `.sent` case), 242 to 247 (`landWaitingGenerators`), and 824 to 849 (the end of `show` and `report`)
- Test (create): `AppTests/GameModelFeelTests.swift`

## Done when

- Every test step in the task file passes with the counts it expects, and the full core suite still passes.
- The task's commit is on `phase-5a`.

## Notes

None.
