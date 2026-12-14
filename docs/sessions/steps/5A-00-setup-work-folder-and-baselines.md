# 5A-00: Set up the work folder, branch and test baselines

Type: general
Phase: 5A
Session model: sonnet
Branch: phase-5 (this step moves the work to phase-5a)
Depends on: S-00
Gate: before: Flynn's answer to "add ~/Documents/GitHub to ai-bridge's allowed code folders, then remove the side copy ~/repositories/mergevale-5a?" must be recorded under Notes. If it is not, ask it (recommended: yes) and end.

## Goal

Codex can edit the main checkout, the 5A work happens on `phase-5a` in `/Users/flynnkavanaugh/Documents/GitHub/mergevale`, the test counts before 5A are recorded, and we know whether Codex's sandbox can run `swift test`.

## Read

- docs/sessions/STATE.md

## Do

Items 1 and 2 were done on 2026-12-14 in the S-00 session, on Flynn's "1a": the draft is saved (`build/5a-00/task-01-codex-draft.patch`, 131 lines, checked against the side copy), `codeRoots` is now `["~/repositories", "~/Documents/GitHub"]` (old file copied to `build/5a-00/ai-bridge-config.before.json`), and the side copy is removed (`git worktree list` shows only the main checkout; branch `phase-5a` remains at 41e71e3). Start at item 3.

1. Save the old Codex draft: `mkdir -p build/5a-00 && git -C /Users/flynnkavanaugh/repositories/mergevale-5a diff > build/5a-00/task-01-codex-draft.patch` and check the file is not empty.
2. If Flynn said yes: in `~/repositories/ai-bridge/config.json` change only the `codeRoots` line from `"codeRoots": ["~/repositories"],` to `"codeRoots": ["~/repositories", "~/Documents/GitHub"],` (a one line edit; do not rewrite the file; `node -e "JSON.parse(require('fs').readFileSync(process.argv[1]))" ~/repositories/ai-bridge/config.json` must pass). Then remove the side copy: `git worktree remove --force /Users/flynnkavanaugh/repositories/mergevale-5a` (it holds only the draft saved in item 1) and `git worktree prune`.
   If Flynn said no: keep the side copy, set `Work folder: /Users/flynnkavanaugh/repositories/mergevale-5a` in STATE, merge `phase-5` into it (`git -C <side copy> stash`, `git -C <side copy> merge --ff-only phase-5`), and continue there.
3. Yes path only, after the side copy is removed: move the work to the 5A branch in the main checkout: `git switch phase-5a && git merge --ff-only phase-5` (phase-5a has no commits of its own, so this only fast forwards). Set `Branch: phase-5a` in STATE. (No path: the side copy is already on phase-5a.)
4. Baselines: run the core tests and the app tests (commands in CLAUDE.md; a Haiku agent may run them) and record the counts in STATE (`Tests last run:`). Expected about core 273 and app 279 (end of phase 4B).
5. Codex test trial: send a `code` job (engine openai, project = work folder) that changes no files and only runs `cd Packages/MergevaleCore && CLANG_MODULE_CACHE_PATH=$PWD/.build/clang-cache swift test --filter BoardTests`, asking for the pass and fail counts or the exact error. Write the result into `docs/sessions/procedures/build.md` section 2 (keep the env line if it worked; if it did not, say there that Codex skips tests and this session runs them).
6. Leave `Paused:` as it is unless Flynn said to resume in this session.

## Done when

- `git status -sb` shows `phase-5a`, clean; `git worktree list` shows the expected folders.
- Core and app baseline counts are in STATE.
- `build.md` says whether Codex can run `swift test`.

## Notes

- Flynn's answer (2026-12-13): "1a": yes, add `~/Documents/GitHub` to ai-bridge's allowed code folders, then remove the side copy `~/repositories/mergevale-5a` after saving its draft as a patch.
- Why: ai-bridge only lets Codex edit inside its allowed folders, and an allowed folder must be a parent of the project, so `~/Documents/GitHub/mergevale` itself does not work; `~/Documents/GitHub` does. Editing `handlers.mjs` was refused by the safety check on 2026-12-13; do not retry that.
