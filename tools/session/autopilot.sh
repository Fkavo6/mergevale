#!/bin/zsh
# Run Mergevale steps one after another, each in its own fresh, unattended Claude Code session.
#
# Usage, from Terminal in the repo (or from a Claude Code session in the background):
#   tools/session/autopilot.sh            up to 30 steps
#   tools/session/autopilot.sh 1          just the next step
#   touch build/sessions/STOP             stop before the next step starts
#
# It stops when: no step is ready (each waits on Flynn or on another step), a step
# does not finish cleanly, Claude Code is no longer signed in with the claude.ai plan,
# the step count is reached, or build/sessions/STOP exists. Each session's final
# report is saved in build/sessions/ and printed at the end of each step.
set -u
repo="${0:A:h:h:h}"
max="${1:-30}"
logdir="$repo/build/sessions"
mkdir -p "$logdir"

# Let a fresh session start even when this script runs inside another Claude Code session.
for v in ${(k)parameters[(I)CLAUDE*]}; do unset "$v"; done

state_file() {
  local s="$repo/docs/sessions/STATE.md" w
  w=$(sed -n 's/^Work folder: *//p' "$s" | head -n 1)
  if [[ -n "$w" && "$w" != "$repo" && -f "$w/docs/sessions/STATE.md" ]]; then s="$w/docs/sessions/STATE.md"; fi
  print -r -- "$s"
}
field() { sed -n "s/^$1: *//p" "$(state_file)" | head -n 1; }

prompt='Run the next-step skill. You are running unattended (tools/session/autopilot.sh): Flynn is not watching this session, so never wait for an answer. Where a step needs him, record what he must decide under Waiting on Flynn in STATE, put the question in your report, and finish with the end-step skill. Do not start a second step.'

for (( i = 1; i <= max; i++ )); do
  if [[ -f "$logdir/STOP" ]]; then
    rm -f "$logdir/STOP"; print "Autopilot: STOP file found; stopped before step $i."; exit 0
  fi
  if ! claude auth status 2>/dev/null | grep -q '"authMethod": "claude.ai"'; then
    print "Autopilot: Claude Code is not signed in with the claude.ai plan; stopped so nothing is billed to the Console. Run /login in Claude Code."; exit 2
  fi

  step=$(field 'Next step')
  if [[ -z "$step" || "$step" == none* ]]; then
    print "Autopilot: no step is ready."
    sed -n '/^## Waiting on Flynn/,/^## /p' "$(state_file)" | sed '$d'
    exit 0
  fi
  work=$(field 'Work folder'); work="${work:-$repo}"
  files=( "$repo"/docs/sessions/steps/${step}-*.md(N) )
  model=""
  (( ${#files} )) && model=$(sed -n 's/^Session model: *//p' "$files[1]" | head -n 1)
  # No step file yet: take the model from the ROADMAP line ("- [ ] <id> <type>, <model>: ...").
  [[ -z "$model" ]] && model=$(sed -n "s/^- \[ \] $step [a-z-]*, \([a-z]*\):.*/\1/p" "$repo/docs/sessions/ROADMAP.md" | head -n 1)
  model="${model:-opus}"
  before=$(git -C "$work" rev-parse HEAD)
  log="$logdir/$(date +%Y%m%d-%H%M%S)-$step.log"

  print "Autopilot [$i/$max]: $step on $model, log $log"
  ( cd "$work" && claude -p --model "$model" --permission-mode auto --permission-prompts none \
      -n "mergevale $step" "$prompt" ) > "$log" 2>&1
  rc=$?

  print -r -- "==== $step report (last 40 lines) ===="
  tail -n 40 "$log"
  print -r -- "===="

  after=$(git -C "$work" rev-parse HEAD)
  state_commit=$(git -C "$work" log -1 --format=%H -- docs/sessions/STATE.md)
  next=$(field 'Next step')
  if (( rc != 0 )); then print "Autopilot: the $step session exited with code $rc; stopped."; exit 3; fi
  if [[ "$before" == "$after" ]]; then print "Autopilot: $step made no commit; stopped."; exit 4; fi
  if [[ "$after" != "$state_commit" ]]; then print "Autopilot: $step did not end with a state commit; stopped."; exit 5; fi
  if [[ -n "$(git -C "$work" status --porcelain --untracked-files=no)" ]]; then print "Autopilot: $step left uncommitted changes; stopped."; exit 6; fi
  if [[ "$next" == "$step" ]]; then print "Autopilot: $step is not finished (still the next step); stopped."; exit 7; fi
done
print "Autopilot: ran $max step(s); next is $(field 'Next step')."
