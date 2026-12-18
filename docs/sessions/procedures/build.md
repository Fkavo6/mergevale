# Procedure: build step

A build step carries out one task file of a phase plan. Codex (GPT through the ai-bridge `code` tool) writes the code; this session checks the diff, has the tests run, fixes small things and commits. Session model: Sonnet.

## 1. Before anything

- The work folder and branch come from `docs/sessions/STATE.md` (`Work folder:`, `Branch:`). Run every command there. The plan's commands spell out `/Users/flynnkavanaugh/Documents/GitHub/mergevale`; if the work folder is different, use the work folder instead.
- The plan's "For agentic workers" banner (subagent driven development) does not apply: this procedure replaces it, one task per session.
- The step file's Notes override the task file where they differ (for example a step already done, such as creating the branch).
- Plans written before 2026-12-13 say no push, PR or merge without Flynn's yes; `CLAUDE.md`'s autonomy rule replaces that (push, PR and merge after CI need no yes). TestFlight still needs his yes.
- `git -C <work folder> status -sb` must show the step's branch and a clean tree (untracked files under `build/` are fine). Otherwise stop and report.
- Read the plan's `00-contract.md` (Before you start, Decisions, Shared names, Code style; skim the File map) and the step's task file. Open another task file only if the task text points to it.

## 2. Send the task to Codex

When the plan's `00-contract.md` says its code goes in with `tools/session/plan_code.py` (the 5B plan does), run that script instead of this section: the blocks are already compiled and tested, and retyping them only adds risk and usage. Send Codex a task only when a block no longer fits or a test fails.

Call `mcp__ai-bridge__code` with `engine: "openai"`, `project` = the work folder, `wait_seconds: 0`, default model and effort, and this text as `task`, with the paths and notes filled in. Only one editing job per folder at a time.

> You are implementing one task of a written plan in the Mergevale iPhone game repo (Swift, SwiftUI, XcodeGen).
> Read first: <path to 00-contract.md> and <path to the task file>.
> Step notes (these override the task file): <paste the step file's Notes, or "none">.
> Do the task's steps that change source or test files, in order, exactly as written. Each quoted block you replace (Find or Before) must match exactly once; if one does not, stop and report it instead of guessing. Append blocks go at the end of the named file.
> Skip: creating or switching branches, git add, git commit, xcodegen, xcodebuild, and steps that only run app tests (the reviewer runs those).
> Run the core test steps the task names (the filtered run, then the full `swift test`), with the module cache inside the project and SwiftPM's own sandbox off: `cd Packages/MergevaleCore && CLANG_MODULE_CACHE_PATH=$PWD/.build/clang-cache swift test --disable-sandbox --filter <Class>`. If the sandbox still blocks the build, say so and go on.
> Do not edit files the task does not list. No em dashes or en dashes anywhere. Do not run any simulator or xcodebuild command.
> Reply with: the steps you did, the files you changed, the test output (pass and fail counts), and anything that did not match the plan.

Collect the result with `mcp__ai-bridge__job_status`, about once a minute (a task usually takes 1 to 10 minutes; a small one took 30 seconds). The cache variable and `--disable-sandbox` are only for Codex's sandbox; your own test runs in section 4 do not need them.

Tested in 5A-00 (2026-12-14): Codex CAN run core `swift test` in this folder, but only with `--disable-sandbox`. Without it, SwiftPM's manifest step fails with `sandbox-exec: sandbox_apply: Operation not permitted` (Codex's sandbox forbids a nested sandbox; this was the real cause, not the clang cache). With `CLANG_MODULE_CACHE_PATH=$PWD/.build/clang-cache swift test --disable-sandbox --filter BoardTests` Codex reported 7 tests, 0 failures, and this session's own run matched (7). Codex still must not run `xcodebuild` or the simulator, so this session runs every app test. The job folder (`~/repositories/ai-bridge/output/jobs/<id>/`) has `changes.diff` and a `before/` copy of every changed file.

## 3. Check Codex's work

- Read `changes.diff`. Every Create and Modify in the task's Files list should be there, nothing outside the list should change, and the code should match the plan's blocks (small fixes Codex explains are fine).
- For a task file over about 300 lines, hand the comparison to a Sonnet agent: give it the task file path and the diff path, and ask it to "list every difference between the plan and the diff, most serious first: missing steps, edits outside the Files list, changed logic, changed test expectations. Do not fix anything."
- Undo a bad file by copying it back from the job's `before/` folder.

## 4. Test

Run the task's own test steps from the work folder, or have a Haiku agent run them and report only counts and failures:
1. `xcodegen generate -q` when the task adds or removes files.
2. Core: `cd Packages/MergevaleCore && swift test --filter <Class>`, then `swift test`.
3. App: `xcodebuild -project Mergevale.xcodeproj -scheme Mergevale -destination 'platform=iOS Simulator,id=E4EC7AA6-07A4-45F0-9871-D4B283B8C1ED' test -only-testing:MergevaleTests/<Class> 2>&1 | tail -30`, then the same without `-only-testing`.

The task file gives the expected counts. A different count is a finding, not a pass.

## 5. Fix

- Compile errors or test failures: send Codex one follow-up job with the exact error text and the task file path. At most two follow-ups.
- Still failing: a Sonnet agent fixes it, given the error, the task file and the diff. A one or two line fix you may make yourself.
- If the plan itself is wrong (a Find block that cannot match, a test that contradicts the spec), fix the task file too and say so in the log.
- Stop and ask Flynn if a fix would change a decision (the D list in `00-contract.md`) or the spec.

## 6. Commit

Use the task's own commit step (paths and message), staging by explicit path. Replace the task's hard-coded `Co-Authored-By` and `Claude-Session` lines with the ones this session's harness gives. Then run `/end-step`.
