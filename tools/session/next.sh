#!/bin/zsh
# Start a fresh Claude Code session for one Mergevale build step.
# Usage, from Terminal:
#   tools/session/next.sh              the "Next step:" in docs/sessions/STATE.md
#   tools/session/next.sh 5A-03        a named step
#   tools/session/next.sh 5A-03 opus   a named step on a chosen model
set -eu
repo="${0:A:h:h:h}"
state="$repo/docs/sessions/STATE.md"
[[ -f "$state" ]] || { print -u2 "No $state"; exit 1; }

# If the work happens in another checkout of this repo, start the session there.
work=$(sed -n 's/^Work folder: *//p' "$state" | head -n 1)
if [[ -n "$work" && "$work" != "$repo" && -f "$work/docs/sessions/STATE.md" ]]; then
  repo="$work"
  state="$work/docs/sessions/STATE.md"
fi

step="${1:-$(sed -n 's/^Next step: *//p' "$state" | head -n 1)}"
[[ -n "$step" ]] || { print -u2 "No step given and no 'Next step:' line in $state"; exit 1; }
if [[ "$step" == none* ]]; then
  print "No step is ready: each open step waits on Flynn or on another step."
  sed -n '/^## Waiting on Flynn/,/^## /p' "$state" | sed '$d'
  exit 0
fi
files=( "$repo"/docs/sessions/steps/${step}-*.md(N) )

model="${2:-}"
if [[ -z "$model" && ${#files} -ge 1 ]]; then
  model=$(sed -n 's/^Session model: *//p' "$files[1]" | head -n 1)
fi
# No step file yet: take the model from the ROADMAP line ("- [ ] <id> <type>, <model>: ...").
[[ -z "$model" ]] && model=$(sed -n "s/^- \[ \] $step [a-z-]*, \([a-z]*\):.*/\1/p" "$repo/docs/sessions/ROADMAP.md" | head -n 1)
model="${model:-opus}"

if [[ ${#files} -ge 1 ]]; then
  title=$(sed -n '1s/^# *//p' "$files[1]")
else
  title="$step (no step file yet; the session will write one from ROADMAP)"
fi
print "Step:  $title"
print "Model: $model"
if [[ "$(sed -n 's/^Paused: *//p' "$state" | head -n 1)" == yes ]]; then
  print "Note:  the build is paused; the session runs only steps allowed while paused, unless you tell it to resume."
fi

cd "$repo"
if [[ -n "${1:-}" ]]; then
  prompt="Run the next-step skill for step $step."
else
  prompt="Run the next-step skill."
fi
# DRY_RUN=1 tools/session/next.sh prints the command instead of starting Claude Code.
if [[ -n "${DRY_RUN:-}" ]]; then
  print -r -- "would run in $repo: claude --model $model -n \"mergevale $step\" \"$prompt\""
  exit 0
fi
exec claude --model "$model" -n "mergevale $step" "$prompt"
