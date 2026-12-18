# Batch helper

`batch.py` sends a file of prompts to the Claude Message Batches API. A batch costs half the normal price and finishes within 24 hours (usually under an hour). Use it for bulk text that needs no files or tools (story lines, name lists, descriptions).

## Setup (once)

```
python3 -m venv build/venv && build/venv/bin/pip install anthropic
ant auth login
```

`ant auth login` signs in to Flynn's Claude Console account; the SDK reads that sign in, so no key goes anywhere. If a call says "not signed in", run `ant auth login` again in Terminal. Run everything below from the repo root.

## Input: one JSON object per line

```
{"custom_id": "line-001", "model": "claude-sonnet-5-5", "system": "...", "prompt": "...", "max_tokens": 1024, "effort": "low"}
```

- `custom_id` and `prompt` are required. `custom_id` is 1 to 64 letters, digits, `_` or `-`, and must be unique; results are saved under it.
- `model` defaults to `claude-sonnet-5-5` (or `--default-model`). `max_tokens` defaults to 4096. `system` and `effort` (`low` to `max`) are optional.
- Models think by default and thinking counts toward `max_tokens`; for short answers on Haiku or Sonnet use `"effort": "low"` and a `max_tokens` of 1024 or more.
- A `system` text used by two or more requests on the same model is sent with a cache breakpoint, so later requests read it from the cache. Batch cache hits are best effort, not promised.
- A line with an unknown key (a typo such as `max_token`) is rejected.
- `tools/batch/example-requests.jsonl` is a two request example.

## Commands

```
build/venv/bin/python tools/batch/batch.py estimate requests.jsonl
build/venv/bin/python tools/batch/batch.py submit requests.jsonl --yes
build/venv/bin/python tools/batch/batch.py fetch <batch id> results.jsonl
```

- `estimate` counts tokens (free) and prints a cost ceiling at batch prices: the input tokens plus every reply using its full `max_tokens`. The real cost is usually well below it. A batch with a shared cached system text counts its input at the 1.25x cache write rate, so the ceiling stays an upper bound.
- `submit` prints the same estimate and sends nothing without `--yes`. Per CLAUDE.md, give Flynn the estimate first; batches over a few dollars need his yes. `submit` refuses a ceiling over `--max-usd` (default 3.00) even with `--yes`. It also refuses a file it already sent (a repeat is billed twice) unless you pass `--again`. Each submit is recorded in `build/batch/submitted.jsonl` (ignored by git) so a batch id is not lost.
- `fetch` waits for the batch to end (checks every 30 seconds; `--no-wait` exits with code 2 instead of waiting) and writes one line per result, sorted by `custom_id`: `status` (`succeeded`, `errored`, `canceled` or `expired`), `text`, `stop_reason`, `model` and `usage`, or an `error`. It prints the actual cost and warns about replies cut off at `max_tokens`. It exits 0 when every request succeeded and 3 when some did not; the file is written either way. It will not overwrite an existing out file without `--force`.

## Prices

The batch price table is `PRICES` at the top of `batch.py`, checked on 2026-12-18 against platform.claude.com/docs/en/about-claude/pricing. `submit` refuses a model that has no entry. Claude Haiku 5.5 charges more for a request whose prompt is over 100,000 tokens; the script applies that.

## Check the script itself

```
build/venv/bin/python -m unittest discover -s tools/batch
```
