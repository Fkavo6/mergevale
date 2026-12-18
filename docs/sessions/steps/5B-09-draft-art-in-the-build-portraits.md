# 5B-09: Draft art in the build, portraits, and Len in the Shop

Type: build
Phase: 5B
Session model: sonnet
Branch: phase-5b
Depends on: 5B-08
Gate: none
Task file: docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-09-draft-art-in-the-build-portraits.md

## Read

(The build procedure is read first, by its Type.)

- docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/00-contract.md
- docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/task-09-draft-art-in-the-build-portraits.md

## Files the task touches (from the plan)

- Create: `App/Views/VillagerPortrait.swift`, `tools/art/draft_catalog.py`
- Create (tests): `AppTests/StoryArtTests.swift`
- Modify: `App/Model/ArtNames.swift`, `App/Model/GameModel.swift`, `App/Views/NoticeBanner.swift`, `App/Views/Palette.swift`, `App/Views/ShopSheet.swift`, `project.yml`

## Done when

- Every test step in the task file passes with the counts it expects, and the full core suite still passes.
- The task's commit is on `phase-5b`.

## Notes

- Put the code in with `tools/session/plan_code.py`; Codex only when a block does not fit or a test fails.
- Step 4b makes the draft art catalog with `build/venv/bin/python`. The catalog stays in `build/` and is never committed.
