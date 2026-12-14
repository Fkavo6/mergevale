# 5A-01: Branch and core pair finder

Type: build
Phase: 5A
Session model: sonnet
Branch: phase-5a
Depends on: 5A-00
Gate: none
Task file: docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/task-01-branch-and-core-pair-finder.md

## Read

- docs/sessions/procedures/build.md
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/00-contract.md
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/task-01-branch-and-core-pair-finder.md

## Files the task touches (from the plan)

- Modify: `Packages/MergevaleCore/Sources/MergevaleCore/Board.swift` (append after line 150, the closing brace of `struct Board` and the end of the file)
- Test: `Packages/MergevaleCore/Tests/MergevaleCoreTests/BoardTests.swift` (lines 60 to 68: the last test and the class's closing brace)

## Done when

- Every test step in the task file passes with the counts it expects, and the full core suite still passes.
- The task's commit is on `phase-5a`.

## Notes

- Skip Step 0 (Flynn answered spec section 2.1 on 2026-12-13, "3a": all six as recommended) and Step 1 (branch `phase-5a` already exists; 5A-00 checks it out in the work folder).
- An earlier Codex draft of this task (job 20261214040939-94c588, never tested) is saved by 5A-00 as `build/5a-00/task-01-codex-draft.patch`. Do not apply it; send the task to Codex fresh and use the patch only to compare if something looks off.
