# API-01: Batch API helper script

Type: general
Phase: setup
Session model: sonnet
Branch: the branch in STATE
Depends on: API-00
Gate: none

## Goal

`tools/batch/batch.py` sends a file of prompts to the Claude Message Batches API (half price, results within 24 hours), checks progress, and saves the answers by id. It estimates the cost before sending and refuses to send without `--yes`.

## Read

- docs/sessions/procedures/general.md
- The `claude-api` skill, then its `python/claude-api/README.md` and `python/claude-api/batches.md` (do not write SDK calls from memory)

## Do

1. Python environment in the ignored `build/` folder: `python3 -m venv build/venv && build/venv/bin/pip install anthropic`. The SDK reads the `ant auth login` sign in by itself; no key anywhere.
2. Write `tools/batch/batch.py` with three commands: `estimate <requests.jsonl>` (token counting, prints the cost at batch prices), `submit <requests.jsonl> --yes` (prints the batch id), `fetch <batch id> <out.jsonl>` (waits for the end, writes results keyed by `custom_id`, never by position). Input lines: `{"custom_id": ..., "model": ..., "system": ..., "prompt": ..., "max_tokens": ...}`. Use prompt caching on a shared system text. Default model `claude-sonnet-5-5` unless a step names another.
3. Test with a two request file on `claude-haiku-5-5` after Flynn's yes for that tiny cost.
4. Write a short `tools/batch/README.md`.

## Done when

- `estimate`, `submit` and `fetch` work on the two request test, and the results file has both ids.

## Notes

- Prices checked 2026-12-13 on platform.claude.com pricing: batch per million tokens, Opus 5.5 $2 in, $10 out; Sonnet 5.5 $1, $5; Haiku 5.5 $0.05, $0.25. Cache reads stack with the batch discount.
