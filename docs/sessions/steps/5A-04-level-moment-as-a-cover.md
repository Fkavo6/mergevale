# 5A-04: Level moment as a cover

Type: build
Phase: 5A
Session model: sonnet
Branch: phase-5a
Depends on: 5A-03
Gate: none
Task file: docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/task-04-level-moment-as-a-cover.md

## Read

- docs/sessions/procedures/build.md
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/00-contract.md
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/task-04-level-moment-as-a-cover.md

## Files the task touches (from the plan)

- Create: `App/Feel/LevelMoment.swift`
- Modify: `App/Model/GameModel.swift` (after Task 3: lines 28 to 29 `isAskingAboutNotes`; 66 to 69 the `isCovered` doc comment; 198 to 202 end of `newGame`; 212 to 216 top of `updateCover`; 309 to 317 `milestoneText`; 335 to 338 `feelEvents(_: MilestoneNews)`; 557 to 558 the `catchUp()` doc comment; 574 to 579 end of `catchUp(at:)`; 808 to 811 `putProducer` `.decorPlaced`; 828 to 830 `putPart` first cottage; 905 to 910 `show`)
- Modify: `AppTests/GameModelBakeryTests.swift` (lines 422 to 428), `AppTests/GameModelEnergyTests.swift` (lines 139 to 141), `AppTests/GameModelBuildTests.swift` (lines 208 to 209, 220 to 221, 363 to 367, 449 to 451, 541 to 545, 569 to 570), `AppTests/GameModelGardenTests.swift` (lines 112 to 113, 172 to 174): the 10 assertions of decision D4
- Modify: `AppTests/GameModelNotesTests.swift` (insert before line 257, `testTheCardAsksInTheSpecsWords`)
- Test: `AppTests/GameModelLevelMomentTests.swift` (new)

## Done when

- Every test step in the task file passes with the counts it expects, and the full core suite still passes.
- The task's commit is on `phase-5a`.

## Notes

None.
