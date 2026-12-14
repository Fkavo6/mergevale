# Procedure: spec or plan step

Turns an approved spec into a plan whose tasks each fit one session, or writes or updates a spec. Session model: Opus. Reading is done by cheap agents.

## Spec steps

1. Read the brain note `~/Library/Mobile Documents/com~apple~CloudDocs/Claude-Obsidian-Brain/70-Projects/Business-and-Life/Mergevale.md` (recent entries) and `10-Profile/Corrections Log.md`, then the inputs the step lists.
2. Use `superpowers:brainstorming` for a new spec; for an update, edit the spec in place and add a dated line to its Status.
3. Open choices go to Flynn as numbered questions, recommended option first. The step ends there (`/end-step` as blocked); the next session records his answers.
4. Commit the spec, then `/end-step`.

## Plan steps

1. Read the spec sections the step names, the brain note (as above), and the "carried to the next plan" notes the step lists.
2. If the spec leaves a choice open, ask Flynn and end the step as blocked.
3. Map the code with 2 to 4 Explore agents (`model: "haiku"` or `"sonnet"`), one per area the spec touches, each returning file paths, type and function names and line ranges.
4. Write the plan with the `superpowers:writing-plans` skill to `docs/superpowers/plans/YYYY-MM-DD-<phase>-<name>.md`. Size each task for one session: about 1,000 lines of plan text at most, so split anything bigger.
5. Review: one Sonnet agent reads the plan against the spec and lists blockers (quoted code that will not match, names that differ between tasks, missing tests). Fix them.
6. Split it: `python3 tools/session/split_plan.py <plan.md> <plan folder>` (it checks that the parts rebuild the original), then replace the big file with a short index, shaped like `docs/superpowers/plans/2026-12-13-phase-5a-feel-and-sound.md`.
7. Make the step files: `python3 tools/session/make_steps.py --phase <id> --plan-dir <plan folder> --branch <branch> --after <step id before the first task>`. Read what it wrote, set the finish task to `Type: phase-end` and `Session model: opus`, add notes where a task needs them, and paste the ROADMAP lines it prints into `docs/sessions/ROADMAP.md`.
8. Commit the plan, its folder and the step files, then `/end-step`.
