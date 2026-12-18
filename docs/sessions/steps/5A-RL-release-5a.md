# 5A-RL: Release 5A: push, PR, merge into main once CI passes

Type: general
Phase: 5A
Session model: sonnet
Branch: phase-5a (the step starts on it and ends on main)
Depends on: 5A-17
Gate: none
Task file: none

## Goal

Phase 5A (feel and sound, 0.5.0 (1)) is on `main` through a pull request merged with a merge commit after CI passed, the `phase-5a` branch is gone, and the session files say the work now continues on `main`.

## Read

- docs/sessions/logs/5A-17.md (for the PR text)

## Do

1. Follow "Release steps" in `docs/sessions/procedures/general.md` with branch `phase-5a`. PR title: `Phase 5A: feel and sound`. Merge commit subject: `Merge phase 5A: feel and sound (#<PR number>)`.
2. Do not upload anything: that is 5A-TF.

## Done when

- The PR shows as merged, its merge commit has two parents, and the `core-tests` run on the PR's last commit was green before the merge.
- `phase-5a` is gone here and on GitHub.
- The log and state commit is the newest commit on `main`, STATE says `Branch: main`, the tree is clean, and `main` equals `origin/main`.

## Notes

- Written by the overview session on 2026-12-18. The first try (2026-12-14) stopped on the usage limit before it did anything.
- That session also scanned the 73 commits then waiting to be pushed: no keys, no private emails, no files under `build/`, no Xcode project or Info.plist; the only binaries are the 14 CC0 sounds. Scan only what was added after f90ff9b.
- The tests last ran in 5A-17 (core 282, app 469, 0 failures) and no code changed since 7a4d02f, so the app tests need no second run if `git diff --stat 7a4d02f..HEAD -- App AppTests Packages project.yml` is empty.
