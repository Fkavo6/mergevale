# 5A-13: Level card

Type: build
Phase: 5A
Session model: sonnet
Branch: phase-5a
Depends on: 5A-12
Gate: none
Task file: docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/task-13-level-card.md

## Read

- docs/sessions/procedures/build.md
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/00-contract.md
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/task-13-level-card.md

## Files the task touches (from the plan)

- Create: `App/Views/Confetti.swift`
- Create: `App/Views/LevelUpCard.swift` (holds `LevelUpCard` and `LevelMomentLayer`)
- Modify: `App/Views/RootView.swift` (lines 17 to 18, the `accessibilityHidden` line; insert after line 27, the notes card's `.animation` line)
- Test: `AppTests/ViewTextTests.swift` (insert after line 182, the end of `testTheRoadButtonReadsWhatItBuysAndForHowMuch`)
- Test: `AppTests/ConfettiBurstTests.swift` (new)

## Done when

- Every test step in the task file passes with the counts it expects, and the full core suite still passes.
- The task's commit is on `phase-5a`.

## Notes

None.
