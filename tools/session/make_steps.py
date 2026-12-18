"""Write one build step file per task file of a split plan, and print the ROADMAP lines.

Usage (from the repo folder):
  python3 tools/session/make_steps.py --phase 5B --plan-dir docs/superpowers/plans/<plan folder> \
      --branch phase-5b --after 5B-P2 [--model sonnet] [--force]

For each task-NN-<slug>.md in the plan folder it writes docs/sessions/steps/<phase>-NN-<slug>.md,
skipping files that already exist unless --force is given. Each step depends on the one before;
the first depends on --after. Edit the finish task by hand afterward (Type: phase-end, Session model: opus).
"""
import argparse
import pathlib
import re

ap = argparse.ArgumentParser()
ap.add_argument('--phase', required=True)
ap.add_argument('--plan-dir', required=True)
ap.add_argument('--branch', required=True)
ap.add_argument('--after', required=True, help='step id the first task depends on')
ap.add_argument('--model', default='sonnet')
ap.add_argument('--force', action='store_true')
a = ap.parse_args()

repo = pathlib.Path(__file__).resolve().parents[2]
plan = (repo / a.plan_dir).resolve()
steps_dir = repo / 'docs' / 'sessions' / 'steps'
tasks = sorted(plan.glob('task-*.md'))
assert tasks, f'no task files in {plan}'
contract = plan / '00-contract.md'
assert contract.exists(), f'missing {contract}'


def rel(p):
    return p.relative_to(repo).as_posix()


prev = a.after
roadmap = []
for t in tasks:
    m = re.match(r'task-(\d+)-(.+)\.md$', t.name)
    n, slug = m.group(1), m.group(2)
    text = t.read_text()
    title = re.match(r'^### Task \d+: (.+)$', text.splitlines()[0]).group(1).strip()
    files = re.search(r'\*\*Files:\*\*\n(.*?)\n\n', text, re.S)
    files_block = files.group(1).strip() if files else '(see the task file)'
    sid = f'{a.phase}-{n}'
    out = steps_dir / f'{sid}-{slug}.md'
    body = f"""# {sid}: {title}

Type: build
Phase: {a.phase}
Session model: {a.model}
Branch: {a.branch}
Depends on: {prev}
Gate: none
Task file: {rel(t)}

## Read

(The build procedure is read first, by its Type.)

- {rel(contract)}
- {rel(t)}

## Files the task touches (from the plan)

{files_block}

## Done when

- Every test step in the task file passes with the counts it expects, and the full core suite still passes.
- The task's commit is on `{a.branch}`.

## Notes

None.
"""
    if out.exists() and not a.force:
        print(f'skip (exists): {rel(out)}')
    else:
        out.write_text(body)
        print(f'wrote: {rel(out)}')
    roadmap.append(f'- [ ] {sid} build, {a.model}: {title} (needs {prev})')
    prev = sid

print('\nROADMAP lines:\n' + '\n'.join(roadmap))
