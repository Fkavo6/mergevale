"""Split a writing-plans plan into 00-contract.md, task-NN-<slug>.md files and 99-after-the-tasks.md.

Usage: python3 split_plan.py <plan.md> <out_dir>
Splits at lines that start with '### Task N:' and at the first '## ' heading after the last task.
Checks that the parts joined back together equal the original byte for byte.
"""
import re, sys, pathlib

src = pathlib.Path(sys.argv[1]); out = pathlib.Path(sys.argv[2])
text = src.read_text()
lines = text.splitlines(keepends=True)
task_re = re.compile(r'^### Task (\d+): (.+?)\s*$')
starts = [(i, int(m.group(1)), m.group(2)) for i, l in enumerate(lines) if (m := task_re.match(l))]
assert starts, 'no tasks found'
assert [n for _, n, _ in starts] == list(range(1, len(starts) + 1)), 'task numbers not 1..N in order'
# The tail starts at the first level 2 heading after the last task start that is not inside the last task's own body.
# Task 6 contains '## The files' sections, so only look after the LAST task.
last = starts[-1][0]
tail = next((i for i in range(last + 1, len(lines)) if lines[i].startswith('## Carried') or lines[i].startswith('## Appendix')), len(lines))

def slug(t):
    t = re.sub(r'\(.*?\)', '', t).lower()
    t = re.sub(r'[^a-z0-9]+', '-', t).strip('-')
    return '-'.join(t.split('-')[:6])

out.mkdir(parents=True, exist_ok=True)
parts = [('00-contract.md', 0, starts[0][0])]
for k, (i, n, title) in enumerate(starts):
    end = starts[k + 1][0] if k + 1 < len(starts) else tail
    parts.append((f'task-{n:02d}-{slug(title)}.md', i, end))
parts.append(('99-after-the-tasks.md', tail, len(lines)))
joined = ''
for name, a, b in parts:
    chunk = ''.join(lines[a:b]); joined += chunk
    (out / name).write_text(chunk)
    print(f'{name}\t{b - a} lines\t{len(chunk)} chars')
assert joined == text, 'parts do not rebuild the original'
print('OK: parts rebuild the original exactly')
