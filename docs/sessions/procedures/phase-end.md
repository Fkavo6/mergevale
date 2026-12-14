# Procedure: phase end (finish, review, report, release)

Session model: Opus.

1. Run the plan's finish task (the step's task file): version, every test, the simulator walkthrough on E4EC7AA6 at three text sizes, docs.
2. Whole-branch review: one Sonnet agent (or the `superpowers:requesting-code-review` skill) reads `git diff <base branch>...HEAD` against the spec. Fix what it finds or list it.
3. Phase report to Flynn: what changed, how it was checked (test counts), what was not tested, what is next, and 2 to 4 options with the recommended one first.
4. Brain update with the `brain-update` skill (a Haiku agent appends; you review its diff).
5. Update `docs/HANDOFF.md` section 3 (current state) and copy it to `~/Desktop/Handoff/` (the `handoff` skill).
6. Release, each part only after Flynn's yes for that action: push the branch, open the PR (`ship-pr` skill), merge with a merge commit, TestFlight upload per `docs/RELEASING.md`. These usually become their own release step (`<phase>-RL`).
7. `/end-step`.
