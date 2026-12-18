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
- Flynn's answer (2026-12-18): yes to the two request test, the recommended option (standing rule). `estimate` put the ceiling at $0.000516 (about five hundredths of a cent), far under the few dollars the standing rule stops at.
- Prices re-checked 2026-12-18 on platform.claude.com/docs/en/about-claude/pricing: same batch prices as above. New detail: Haiku 5.5 batch prices are $0.25 in, $1.25 out for a request whose prompt is over 100,000 tokens (the script applies it). Cache reads cost 0.05x the input price on Opus 5.5 and Sonnet 5.5, 0.1x on most others, 0.025x on Fable 5.1 and 5.2; a 5 minute cache write is 1.25x.
- Result (2026-12-18, autopilot session): `submit` sent batch `msgbatch_01FP2MQG5Hes2TSXskvJvPYB` (2 requests, `claude-haiku-5-5`, `tools/batch/example-requests.jsonl`); `fetch` waited about two minutes and wrote both ids, `hello-1` and `hello-2`, both succeeded. Actual cost $0.000019. A second `submit` of the same file was refused by the duplicate guard; `submit` without `--yes` sent nothing (exit 2); an unknown model id on `estimate` printed a clear 404 message. Fourteen offline unit tests pass (`tools/batch/test_batch.py`), including the money guards in `submit` (no `--yes`, ceiling over `--max-usd`, a model with no price, a repeat of a sent file) run against a stub client that never reaches the network.
- Added beyond the step text (small guards that follow CLAUDE.md): `submit` refuses a cost ceiling over `--max-usd` (default 3.00), refuses a file it already sent unless `--again`, and records each batch id in `build/batch/submitted.jsonl`; `fetch` refuses to overwrite an out file without `--force`; a shared system text is cached only when two or more requests use it.
- Not verified: a batch with a cached system text of 1,024 tokens or more (the two request test used a short system text, so no cache write or read happened; batch cache hits are best effort, so a second paid test would not settle it); a large batch; `fetch --no-wait` on a batch that is still running; the `errored`, `canceled` and `expired` result branches of `fetch` (only `succeeded` ran). Code written directly in this session (Sonnet), not by Codex: it is one small Python file with no Swift, and the live test and unit tests ran here.
