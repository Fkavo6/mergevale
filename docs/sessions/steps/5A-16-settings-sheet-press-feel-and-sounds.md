# 5A-16: Settings sheet, press feel and sounds on buttons

Type: build
Phase: 5A
Session model: sonnet
Branch: phase-5a
Depends on: 5A-15
Gate: none
Task file: docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/task-16-settings-sheet-press-feel-and-sounds.md

## Read

- docs/sessions/procedures/build.md
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/00-contract.md
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/task-16-settings-sheet-press-feel-and-sounds.md

## Files the task touches (from the plan)

- Create: `App/Feel/ViewSounds.swift`, `App/Feel/PressFeel.swift`, `App/Views/SettingsSheet.swift`
- Modify (line numbers are from today's files; Tasks 2 to 15 move some of them, so match the quoted text):
  - `App/Model/Notifications.swift`: 12-13 and 19-21 (the `NoteCenter` protocol), 62-70 (the end of `SystemNoteCenter`)
  - `App/Model/GameModel.swift`: insert before 604 (the doc comment of `plannedNotes()`)
  - `App/Views/ContentView.swift`: 3-5, 9-13, 26-41, 48-57
  - `App/Views/RootView.swift`: 12, 14, 23, 37-38, 49-54, 68 (Tasks 9, 13 and 14 edit this file before Task 16)
  - `App/Views/TownView.swift`: 6-8, 23, 32, 35-36, 58-61 (Task 12 edits this file before Task 16)
  - `App/Views/ShopSheet.swift`: 6-7, 136-145, 155-157
  - `App/Views/TownToolRow.swift`: 6-8, 34-35, 134-135
  - `App/Views/NotesAskCard.swift`: 6-7, 50-51, 63-66, 73-76
  - `App/Views/BoardHintPanel.swift`: 54-55
  - `App/Views/LevelUpCard.swift`: the Continue button's `.buttonStyle(.plain)` (Task 13's file)
  - `App/Views/Palette.swift`: 12
- Test:
  - Create `AppTests/ViewSoundsTests.swift`
  - Modify `AppTests/GameModelNotesTests.swift`: 1-3, 23-25, insert before 257
  - Modify `AppTests/ViewTextTests.swift`: insert before 184 (`// MARK: Drop point`)

## Done when

- Every test step in the task file passes with the counts it expects, and the full core suite still passes.
- The task's commit is on `phase-5a`.

## Notes

None.
