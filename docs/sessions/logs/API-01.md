# API-01: Batch API helper script (2026-12-18)

Result: done. `tools/batch/batch.py` estimates, sends and fetches Message Batches API jobs, and passed a live two request test.

Changed (commit b762da0):
- `tools/batch/batch.py`: `estimate`, `submit` (needs `--yes`), `fetch`.
- `tools/batch/README.md`, `tools/batch/test_batch.py` (14 offline tests), `tools/batch/example-requests.jsonl` (the two request test file).
- `docs/sessions/steps/API-01-batch-helper.md`: notes (answer, price check, result, what was added, what was not verified).
- Python environment at `build/venv` (ignored, not committed): `anthropic` 2.22.0.

Verified:
- Live: `estimate` on the example file (68 input tokens, ceiling $0.000516). `submit` without `--yes` sent nothing (exit 2). `submit --yes` sent batch `msgbatch_01FP2MQG5Hes2TSXskvJvPYB` (2 requests, `claude-haiku-5-5`). `fetch` waited about two minutes and wrote `hello-1` and `hello-2`, both succeeded. Actual cost $0.000019.
- Live: a second `submit` of the same file was refused by the duplicate guard (no second batch); `fetch` refused to overwrite its out file without `--force`; an unknown model id gave a clear 404 message.
- `build/venv/bin/python -m unittest discover -s tools/batch`: 14 tests, 0 failures. They include the `submit` money guards (no `--yes`, ceiling over `--max-usd`, model with no price, repeat of a sent file) against a stub client that cannot reach the network.
- Batch prices re-read on platform.claude.com/docs/en/about-claude/pricing (2026-12-18); they match the step notes. New there: Haiku 5.5 costs $0.25 in and $1.25 out per million for a prompt over 100,000 tokens (the script applies it).
- No em dashes or en dashes in the new files.

Not verified:
- A cached system text of 1,024 tokens or more (the test system text was short, so nothing was cached). Batch cache hits are best effort; one more paid test would not settle it.
- A large batch; `fetch --no-wait` on a running batch; the errored, canceled and expired branches of `fetch`.
- Core and app tests were not run (no Swift changed).

Problems and plan fixes:
- The step said Flynn's yes comes before the two request test. Taken under the standing rule: the ceiling was $0.000516, far under the few dollars it stops at (recorded in the step file).
- Code was written in this session (Sonnet), not by Codex: one small Python file, tested here.
- Added small guards beyond the step text (`--max-usd` default 3.00, duplicate file refusal, ledger in `build/batch/submitted.jsonl`, `--force` on fetch); all are in the README.

Follow-ups:
- None. Next by the order rule: ART-01 (NM-01c stays waiting on a Chrome session; see STATE).
