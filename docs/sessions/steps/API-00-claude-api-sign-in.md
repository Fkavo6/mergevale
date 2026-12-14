# API-00: Sign in to the Claude API (Flynn does this)

Type: general
Phase: setup
Session model: haiku
Branch: the branch in STATE (docs only)
Depends on: none
Gate: none

## Goal

The `ant` command line tool (installed 2026-12-13, version 2.19.0) is signed in to Flynn's Claude Console account, the account has credits, and a one line test call works. This lets later steps send Batch API jobs.

## Read


## Do

Coach Flynn one item per turn (he runs these in the Terminal app on the Mac, not in Claude Code, because the sign in waits for typed input):
1. `ant auth login`. A browser tab opens on platform.claude.com; he signs in or makes a Console account (it is separate from his claude.ai login) and approves. He replies "done" and pastes nothing else.
2. Credits: he buys a small amount on the Console Billing page (minimum $5; leave auto reload off so spending stops at what he loaded), or, if his claude.ai plan is Max, Ultra or Team, claims the plan's monthly API credits (claude.ai, Settings, Billing; a plan links to one Console organization only).
3. You check: `ant auth status` (look for an `(active)` row under Credentials) and `ant models list` (free). Then one tiny paid test: `ant messages create --model claude-haiku-5-5 --max-tokens 16 --message '{role: user, content: "Say hi"}'`.

## Done when

- `ant auth status` shows an active sign in, and the test call answers.

## Notes

- Flynn's answer (2026-12-14): "i signed into the api". Checked the same day: `ant auth status` shows an active OAuth profile in his individual Console organization, workspace "Mergevale", no `ANTHROPIC_API_KEY` set. Item 1 is done; credits (item 2) are not confirmed yet. Run item 3 anyway: the one tiny test call is part of the setup Flynn chose ("2b") and costs a fraction of a cent; a call refused for lack of credits costs nothing. If it is refused, record under Waiting on Flynn that he needs to add or claim credits, and end the step blocked.
- Result (2026-12-14, autopilot session): the test call answered (`msg_011Ci14gAXDBVh2kZAcXQG61`, claude-haiku-5-5, 12 input and 14 output tokens). That is the credits check: the call was not refused, so credits are in place.
- Warn Flynn before item 1: if Claude Code ever says its own login is expiring or has ended, run `/login` in Claude Code first. Otherwise Claude Code can switch to this Console sign in without asking and bill the conversation to the Console account.
- Never put an API key in this repo or in `~/.zshrc`; the sign in needs no key.
