# 5B-P2: Review the 5B plan, split it and make its steps

Type: plan
Phase: 5B
Session model: opus
Branch: phase-5b
Depends on: 5B-P1
Gate: none

## Goal

The 5B plan is reviewed, split into one file per task, and every task has a step file and a ROADMAP line (5B-01 onward, with the finish task as phase end).

## Read

From the plan procedure, use the "Plan steps" items 5 to 8.

- the 5B plan file named in docs/sessions/logs/5B-P1.md

## Done when

- `tools/session/split_plan.py` reports that the parts rebuild the plan, and `tools/session/make_steps.py` wrote the steps.

## Notes

- The plan: `docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story.md`. Split it into exactly `docs/superpowers/plans/2026-12-18-phase-5b-orders-and-story/`: the task file paths in its commands are already written that way.
- The code blocks were compiled and tested (5B-P1). The review checks them with `python3 tools/session/plan_code.py <task file> --check` task by task in a throwaway clone (put each task in, then check the next), not by eye, and spends its reading on the spec, the decisions and the words.
- A changed block: change and test the code first, then the plan. The tested commits are in `build/5b-scratch` (branch `scratch`, one commit per task: T1 to T5 are tasks 1 to 5, T7 to T16 are tasks 6 to 15), the generator is `build/plan5b/mkplan.py` and `build/plan5b/verify.sh` compares the plan with those commits (all git-ignored, only on this Mac). After the split, edit the task files and later diffs by hand or regenerate and split again.
- Every step file's Notes: "Put the code in with `tools/session/plan_code.py`; Codex only when a block does not fit or a test fails."
