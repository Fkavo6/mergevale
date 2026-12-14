# 5A-03: Town feel events and holding them under a cover

Type: build
Phase: 5A
Session model: sonnet
Branch: phase-5a
Depends on: 5A-02
Gate: none
Task file: docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/task-03-town-feel-events-and-holding-them.md

## Read

- docs/sessions/procedures/build.md
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/00-contract.md
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/task-03-town-feel-events-and-holding-them.md

## Files the task touches (from the plan)

- Modify: `App/Feel/FeelEvent.swift` (the `generatorLanded` case and its doc comment, lines 37 to 38)
- Modify: `App/Model/GameModel.swift` (after Task 2: lines 32 to 33 `collectFlash`; 76 to 78 `noticeIDAtCover`; 192 to 195 end of `newGame`; 205 to 214 `updateCover`; 308 to 310 `newsText`; 540 to 549 `catchUp(at:)`; 730 to 733 `collect(_:now:)`; 777 to 779 `putProducer` `.decorPlaced`; 796 to 797 `putPart` first cottage; 841 to 844 `collectGift(now:)`; 871 to 881 `emit(_:)`)
- Test: `AppTests/GameModelFeelTests.swift` (append inside the class: replace the last three lines of the file, the end of testNewGameClearsTheLogAndTheSentCountButNeverReusesAnId and the class's closing brace)

## Done when

- Every test step in the task file passes with the counts it expects, and the full core suite still passes.
- The task's commit is on `phase-5a`.

## Notes

None.
