# 5A-TF: TestFlight upload of 0.5.0 for internal testing

Type: general
Phase: 5A
Session model: sonnet
Branch: main
Depends on: 5A-RL
Gate: before: "Upload 0.5.0 (1) (phase 5A, feel and sound) to TestFlight for internal testing? (a) yes, archive `main` after 5A-RL merges and upload it (recommended: sound and haptics can only be checked on a real phone); (b) not yet." Ask it unless Flynn's answer is recorded under Notes.
Task file: none

## Goal

0.5.0 (1), archived from `main` after the 5A merge, is uploaded to App Store Connect for internal TestFlight testing, and the upload is in the run log of `docs/RELEASING.md`.

## Read

- docs/RELEASING.md (sections 1 to 4, and the 2026-12-13 run log entries for 0.4.0)

## Do

1. With Flynn's answer (a) recorded: on `main` with a clean tree, run the preflight (section 1) and check `project.yml` reads `MARKETING_VERSION` 0.5.0 and `CURRENT_PROJECT_VERSION` 1.
2. Archive (section 3), moving the 0.4.0 archive aside first, then upload (section 4) with `build/ExportOptions.plist`. Keep the log in `build/upload-0.5.0-1.log`.
3. Add a run log entry to `docs/RELEASING.md` (date, commit, result) and update its Status paragraph.

## Done when

- The upload log shows `Upload succeeded` and `** EXPORT SUCCEEDED **`, and the run log entry is committed.

## Notes

- Written by the 5A-17 session on 2026-12-14. Each upload needs Flynn's yes (CLAUDE.md); the 5A-17 report asked for it.
- After the upload, the phone checks that the 5A-17 walkthrough could not do: every sound by ear, the silent switch muting the game, haptics, the press shrink on buttons, a Shop buy, VoiceOver (hidden hints and Send to town not read, level card title first), the notes card on a first refusal, iOS 17 if a device has it.
- Flynn's answer (2026-12-14): 1a, yes, upload 0.5.0 (1) for internal testing after 5A-RL merges (the recommended option; his standing rule "continue with all recommended answers. stop as little as possible. do all tasks regarding the pinwick project automatically now and in the future.").
