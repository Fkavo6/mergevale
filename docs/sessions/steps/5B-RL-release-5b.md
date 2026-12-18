# 5B-RL: Release 5B: push, PR, merge into main once CI passes

Type: general
Phase: 5B
Session model: sonnet
Branch: phase-5b (the step starts on it and ends on main)
Depends on: 5B-16
Gate: none
Task file: none

## Goal

Phase 5B (orders, story and tutorial, 0.6.0 (1)) is on `main` through a pull request merged with a merge commit after CI passed, the `phase-5b` branch is gone, and the session files say the work now continues on `main`.

## Read

- docs/sessions/logs/5B-16.md (for the PR text)

## Do

1. Follow "Release steps" in `docs/sessions/procedures/general.md` with branch `phase-5b`. PR title: `Phase 5B: orders, story and tutorial`. Merge commit subject: `Merge phase 5B: orders, story and tutorial (#<PR number>)`.
2. Before the push, scan the commits not on GitHub yet for keys, private emails, AI art drafts and files under `build/` (the repo is public). The only new binaries should be `bell.caf` and `order-delivered.caf`.
3. Do not upload anything: that is 5B-TF.

## Done when

- The PR shows as merged, its merge commit has two parents, and the `core-tests` run on the PR's last commit was green before the merge.
- `phase-5b` is gone here and on GitHub.
- The log and state commit is the newest commit on `main`, STATE says `Branch: main`, the tree is clean, and `main` equals `origin/main`.

## Notes

- Written by 5B-16 on 2026-12-18. The tests last ran there (core 330, app 552, 0 failures) at dfbc300, so the app tests need no second run if `git diff --stat dfbc300..HEAD -- App AppTests Packages project.yml` is empty.
