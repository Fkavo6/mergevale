"""Put the code blocks of a plan's task file into the repo, exactly as the plan has them.

Usage (from the repo folder):
  python3 tools/session/plan_code.py <task file> --tests    only the test files
  python3 tools/session/plan_code.py <task file> --code     everything that is not a test file
  python3 tools/session/plan_code.py <task file> --check    say what would change, change nothing

It reads two kinds of blocks, each under a line of its own:
  **Create `path`:**   a fenced block with the whole file
  **Edit `path`:**     a fenced diff block, applied with `git apply` (no fuzz: it fits exactly or the run stops)
Nothing is written unless every block fits. A file to create that is already there with other content stops the run.
"""
import argparse
import pathlib
import re
import subprocess
import sys
import tempfile

BLOCK = re.compile(r"^\*\*(Create|Edit) `([^`\n]+)`:\*\*\n\n```\w*\n(.*?)^```$", re.M | re.S)


def is_test(path):
    return path.startswith("AppTests/") or "/Tests/" in path


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("task")
    which = ap.add_mutually_exclusive_group(required=True)
    for name in ("--tests", "--code", "--check"):
        which.add_argument(name, action="store_true")
    a = ap.parse_args()
    repo = pathlib.Path(subprocess.check_output(["git", "rev-parse", "--show-toplevel"], text=True).strip())
    blocks = BLOCK.findall(pathlib.Path(a.task).read_text())
    if not blocks:
        sys.exit(f"no code blocks in {a.task}")
    if not a.check:
        blocks = [b for b in blocks if is_test(b[1]) == a.tests]
    creates, diffs, problems = [], [], []
    for kind, path, body in blocks:
        target = (repo / path).resolve()
        if repo.resolve() not in target.parents:
            problems.append(f"{path}: outside the repo")
        elif kind == "Edit":
            diffs.append((path, body))
        elif target.exists() and target.read_text() != body:
            problems.append(f"{path}: already there with other content")
        else:
            creates.append((path, target, body))
    with tempfile.NamedTemporaryFile("w", suffix=".patch") as patch:
        patch.write("".join(body for _, body in diffs))
        patch.flush()
        if diffs:
            fits = subprocess.run(["git", "apply", "--check", patch.name], cwd=repo, capture_output=True, text=True)
            if fits.returncode:
                problems.append(fits.stderr.strip())
        if problems:
            sys.exit("nothing changed:\n" + "\n".join(problems))
        if not a.check:
            for _, target, body in creates:
                target.parent.mkdir(parents=True, exist_ok=True)
                target.write_text(body)
            if diffs:
                subprocess.run(["git", "apply", patch.name], cwd=repo, check=True)
    for path, *_ in creates:
        print("create", path)
    for path, _ in diffs:
        print("edit  ", path)


if __name__ == "__main__":
    main()
