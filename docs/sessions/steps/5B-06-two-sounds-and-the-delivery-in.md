# 5B-06: Two sounds and the delivery in the feel log

Type: build
Phase: 5B
Session model: sonnet
Branch: phase-5b
Depends on: 5B-05
Gate: none
Task file: docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-06-two-sounds-and-the-delivery-in.md

## Read

(The build procedure is read first, by its Type.)

- docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/00-contract.md
- docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-06-two-sounds-and-the-delivery-in.md

## Files the task touches (from the plan)

- Create: `App/Resources/Sounds/bell.caf`, `App/Resources/Sounds/order-delivered.caf`
- Modify: `App/Feel/BoardMotion.swift`, `App/Feel/FeelEvent.swift`, `App/Feel/FeelHaptic.swift`, `App/Feel/FeelMapping.swift`, `App/Feel/SoundName.swift`, `App/Resources/Sounds/SOURCES.md`
- Modify (tests): `AppTests/BundledSoundsTests.swift`, `AppTests/FeelMappingTests.swift`

## Done when

- Every test step in the task file passes with the counts it expects, and the full core suite still passes.
- The task's commit is on `phase-5b`.

## Notes

- Put the code in with `tools/session/plan_code.py`; Codex only when a block does not fit or a test fails.
- Step 1 makes the two `.caf` files with a command; `plan_code.py` does not. It needs `build/kenney-5a/` (there on 2026-12-18) and ffmpeg.
