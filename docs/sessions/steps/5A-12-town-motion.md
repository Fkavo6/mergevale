# 5A-12: Town motion (coins fly to a rolling count, buildings settle with a dust puff, the energy count pulses)

Type: build
Phase: 5A
Session model: sonnet
Branch: phase-5a
Depends on: 5A-11
Gate: none
Task file: docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/task-12-town-motion.md

## Read

- docs/sessions/procedures/build.md
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/00-contract.md
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/task-12-town-motion.md

## Files the task touches (from the plan)

- Create: `App/Views/DustPuff.swift`
- Modify: `App/Views/TownView.swift` (lines 11-12 state; 17 grid call; 28-37 body modifiers; 50-51 coin count; 133-135 new Feel section after `tile(at:gridFrame:tileSide:)`, plus two private types at the end of the file)
- Modify: `App/Views/TownGridView.swift` (lines 6-8 properties; 81-94 the build state switch; 101-102 settle and puff after the frame)
- Modify: `App/Views/CoinCount.swift` (whole file, 27 lines)
- Modify: `App/Views/EnergyCount.swift` (lines 4-5 doc comment; 6-25 state, pulse and helper)
- Test: `AppTests/ViewTextTests.swift` (append inside the class, after line 210)

## Done when

- Every test step in the task file passes with the counts it expects, and the full core suite still passes.
- The task's commit is on `phase-5a`.

## Notes

None.
