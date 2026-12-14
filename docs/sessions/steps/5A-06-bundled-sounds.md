# 5A-06: Bundled sounds

Type: build
Phase: 5A
Session model: sonnet
Branch: phase-5a
Depends on: 5A-05
Gate: none
Task file: docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/task-06-bundled-sounds.md

## Read

- docs/sessions/procedures/build.md
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/00-contract.md
- docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound/task-06-bundled-sounds.md

## Files the task touches (from the plan)

- Create: `App/Feel/SoundName.swift`
- Create: `App/Resources/Sounds/` with 14 sound files: `generator-tap.caf`, `merge-2.caf`, `merge-3.caf`, `merge-4.caf`, `merge-5.caf`, `merge-6.caf`, `refused.caf`, `send-to-town.caf`, `coins.caf`, `building-finished.caf`, `new-level.caf`, `button.caf`, `sheet-open.caf`, `sheet-close.caf`
- Create: in the same folder, the four renamed license files from D16 (`Kenney-InterfaceSounds-License.txt`, `Kenney-UIAudio-License.txt`, `Kenney-ImpactSounds-License.txt`, `Kenney-MusicJingles-License.txt`) and `SOURCES.md`
- Modify: `project.yml:26-29` (the App source `excludes` list)
- Modify: `App/Resources/PrivacyInfo.xcprivacy:7-8` (the last two lines of the comment at lines 3-8; nothing else)
- Test: `AppTests/BundledSoundsTests.swift`

## Done when

- Every test step in the task file passes with the counts it expects, and the full core suite still passes.
- The task's commit is on `phase-5a`.

## Notes

- The four Kenney zips are already in the main checkout's `build/kenney-5a/` (gitignored), so Step 5 can skip the download. Tell Codex where they are; it may have no network.
- The conversion needs `ffmpeg` and `afconvert` (macOS). If Codex's sandbox cannot run them, run the conversion commands yourself from the task file and let Codex do the Swift, test and project.yml edits.
