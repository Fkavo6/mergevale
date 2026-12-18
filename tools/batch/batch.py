#!/usr/bin/env python3
"""Send a file of prompts to the Claude Message Batches API (half price).

Three commands:
  estimate <requests.jsonl>              count tokens, print the cost at batch prices (free)
  submit   <requests.jsonl> --yes        send the batch, print the batch id
  fetch    <batch id> <out.jsonl>        wait for the end, save results keyed by custom_id

Run it with the project's Python environment:
  build/venv/bin/python tools/batch/batch.py estimate requests.jsonl

Sign in once with `ant auth login`; the SDK reads that sign in, no key is needed.
Input format and cost rules: tools/batch/README.md.
"""

import argparse
import hashlib
import json
import re
import sys
import time
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
from pathlib import Path

DEFAULT_MODEL = "claude-sonnet-5-5"
DEFAULT_MAX_TOKENS = 4096
DEFAULT_MAX_USD = 3.00  # Flynn's rule (CLAUDE.md): a batch over a few dollars needs his yes
POLL_SECONDS = 30
COUNT_WORKERS = 8
MAX_REQUESTS = 100_000  # Batches API limit per batch
MAX_BYTES = 256 * 1024 * 1024  # Batches API limit per batch

REPO_ROOT = Path(__file__).resolve().parents[2]
LEDGER = REPO_ROOT / "build" / "batch" / "submitted.jsonl"

# Batch prices in USD per million tokens: (input, output, cache read multiplier).
# Checked 2026-12-18 on platform.claude.com/docs/en/about-claude/pricing (Batch processing
# and Prompt caching sections). A 5 minute cache write costs 1.25x the input price.
# Add a model here before using it; submit refuses a model with no price.
PRICES = {
    "claude-fable-5-2": (4.00, 20.00, 0.025),
    "claude-fable-5-1": (5.00, 25.00, 0.025),
    "claude-opus-5-5": (2.00, 10.00, 0.05),
    "claude-opus-5": (2.50, 12.50, 0.1),
    "claude-opus-4-8": (2.50, 12.50, 0.1),
    "claude-sonnet-5-5": (1.00, 5.00, 0.05),
    "claude-sonnet-5": (1.00, 5.00, 0.1),
    "claude-sonnet-4-6": (1.50, 7.50, 0.1),
    "claude-haiku-5-5": (0.05, 0.25, 0.1),
    "claude-haiku-4-5": (0.50, 2.50, 0.1),
}
# Claude Haiku 5.5 charges more for a request whose prompt is over 100,000 tokens.
HAIKU_55_LONG = (0.25, 1.25)
HAIKU_55_LONG_THRESHOLD = 100_000
CACHE_WRITE_MULTIPLIER = 1.25

ALLOWED_KEYS = {"custom_id", "model", "system", "prompt", "max_tokens", "effort"}
EFFORTS = {"low", "medium", "high", "xhigh", "max"}
CUSTOM_ID_RE = re.compile(r"^[A-Za-z0-9_-]{1,64}$")


class UserError(Exception):
    """A problem the user can fix; printed without a traceback."""


# ---------------------------------------------------------------- input


def load_requests(path, default_model=DEFAULT_MODEL):
    """Read and check a requests file. Returns a list of normalized dicts."""
    p = Path(path)
    if not p.is_file():
        raise UserError(f"no such file: {path}")
    requests, seen = [], set()
    for number, line in enumerate(p.read_text(encoding="utf-8").splitlines(), start=1):
        if not line.strip():
            continue
        try:
            raw = json.loads(line)
        except json.JSONDecodeError as exc:
            raise UserError(f"{path} line {number}: not valid JSON ({exc.msg})")
        if not isinstance(raw, dict):
            raise UserError(f"{path} line {number}: each line must be a JSON object")
        unknown = sorted(set(raw) - ALLOWED_KEYS)
        if unknown:
            raise UserError(
                f"{path} line {number}: unknown key(s) {', '.join(unknown)}; "
                f"allowed: {', '.join(sorted(ALLOWED_KEYS))}"
            )
        custom_id = raw.get("custom_id")
        if not isinstance(custom_id, str) or not CUSTOM_ID_RE.match(custom_id):
            raise UserError(
                f"{path} line {number}: custom_id must be 1 to 64 letters, digits, "
                f"underscores or hyphens"
            )
        if custom_id in seen:
            raise UserError(f"{path} line {number}: custom_id {custom_id!r} appears twice")
        seen.add(custom_id)
        prompt = raw.get("prompt")
        if not isinstance(prompt, str) or not prompt.strip():
            raise UserError(f"{path} line {number} ({custom_id}): prompt must be non-empty text")
        system = raw.get("system")
        if system is not None and (not isinstance(system, str) or not system.strip()):
            raise UserError(f"{path} line {number} ({custom_id}): system must be non-empty text")
        max_tokens = raw.get("max_tokens", DEFAULT_MAX_TOKENS)
        if not isinstance(max_tokens, int) or isinstance(max_tokens, bool) or max_tokens < 1:
            raise UserError(f"{path} line {number} ({custom_id}): max_tokens must be a positive whole number")
        effort = raw.get("effort")
        if effort is not None and effort not in EFFORTS:
            raise UserError(
                f"{path} line {number} ({custom_id}): effort must be one of {', '.join(sorted(EFFORTS))}"
            )
        model = raw.get("model", default_model)
        if not isinstance(model, str) or not model:
            raise UserError(f"{path} line {number} ({custom_id}): model must be a model id")
        requests.append(
            {
                "custom_id": custom_id,
                "model": model,
                "system": system,
                "prompt": prompt,
                "max_tokens": max_tokens,
                "effort": effort,
            }
        )
    if not requests:
        raise UserError(f"{path} has no requests")
    if len(requests) > MAX_REQUESTS:
        raise UserError(f"{len(requests)} requests; a batch holds at most {MAX_REQUESTS}")
    return requests


def build_params(requests):
    """Turn normalized requests into Messages API parameter dicts.

    A system text used by two or more requests on the same model is sent with a cache
    breakpoint so later requests read it from the cache; a system text used once is
    sent plain (a cache write costs 1.25x and would never be read).
    """
    uses = Counter((r["model"], r["system"]) for r in requests if r["system"])
    params = []
    for r in requests:
        p = {
            "model": r["model"],
            "max_tokens": r["max_tokens"],
            "messages": [{"role": "user", "content": r["prompt"]}],
        }
        if r["system"]:
            if uses[(r["model"], r["system"])] >= 2:
                p["system"] = [
                    {"type": "text", "text": r["system"], "cache_control": {"type": "ephemeral"}}
                ]
            else:
                p["system"] = r["system"]
        if r["effort"]:
            p["output_config"] = {"effort": r["effort"]}
        params.append(p)
    return params


def uses_cache(params):
    return any(isinstance(p.get("system"), list) for p in params)


# ---------------------------------------------------------------- prices


def rates(model, input_tokens):
    """(input $/MTok, output $/MTok, cache read multiplier) for one request, or None."""
    entry = PRICES.get(model)
    if entry is None:
        return None
    price_in, price_out, read_mult = entry
    if model == "claude-haiku-5-5" and input_tokens > HAIKU_55_LONG_THRESHOLD:
        price_in, price_out = HAIKU_55_LONG
    return price_in, price_out, read_mult


def input_cost(model, input_tokens):
    r = rates(model, input_tokens)
    return None if r is None else input_tokens * r[0] / 1e6


def output_cost(model, input_tokens, output_tokens):
    r = rates(model, input_tokens)
    return None if r is None else output_tokens * r[1] / 1e6


def actual_cost(model, usage):
    """Cost in USD of one finished request from its usage fields, or None."""
    fresh = usage.get("input_tokens") or 0
    wrote = usage.get("cache_creation_input_tokens") or 0
    read = usage.get("cache_read_input_tokens") or 0
    out = usage.get("output_tokens") or 0
    r = rates(model, fresh + wrote + read)
    if r is None:
        return None
    price_in, price_out, read_mult = r
    return (
        fresh * price_in
        + wrote * price_in * CACHE_WRITE_MULTIPLIER
        + read * price_in * read_mult
        + out * price_out
    ) / 1e6


# ---------------------------------------------------------------- estimate


def count_all(client, params):
    """Input token count for every request (count_tokens is free)."""

    def one(p):
        kwargs = {"model": p["model"], "messages": p["messages"]}
        if "system" in p:
            kwargs["system"] = p["system"]
        return client.messages.count_tokens(**kwargs).input_tokens

    with ThreadPoolExecutor(max_workers=COUNT_WORKERS) as pool:
        return list(pool.map(one, params))


def make_estimate(client, requests):
    """Count tokens and work out the cost ceiling. Returns a dict."""
    params = build_params(requests)
    tokens = count_all(client, params)
    cached = uses_cache(params)
    per_model = {}
    unpriced = set()
    total = 0.0
    for r, n in zip(requests, tokens):
        m = per_model.setdefault(
            r["model"], {"requests": 0, "input_tokens": 0, "max_output_tokens": 0, "usd": 0.0}
        )
        m["requests"] += 1
        m["input_tokens"] += n
        m["max_output_tokens"] += r["max_tokens"]
        cost_in = input_cost(r["model"], n)
        cost_out = output_cost(r["model"], n, r["max_tokens"])
        if cost_in is None:
            unpriced.add(r["model"])
            continue
        # A cache write costs 1.25x, and requests that run side by side may each write,
        # so the ceiling counts the input of a cached batch at 1.25x.
        cost = cost_in * (CACHE_WRITE_MULTIPLIER if cached else 1.0) + cost_out
        m["usd"] += cost
        total += cost
    return {
        "requests": len(requests),
        "per_model": per_model,
        "cached": cached,
        "unpriced": sorted(unpriced),
        "ceiling_usd": total,
        "bytes": sum(len(json.dumps(p)) for p in params),
        "params": params,
    }


def money(usd):
    """Dollars with enough digits that a tiny cost does not print as $0.0000."""
    if usd >= 1:
        return f"${usd:.2f}"
    if usd >= 0.01:
        return f"${usd:.4f}"
    return f"${usd:.6f}".rstrip("0").rstrip(".")


def print_estimate(est):
    print(f"Requests: {est['requests']}")
    for model, m in sorted(est["per_model"].items()):
        price = money(m["usd"]) if model not in est["unpriced"] else "no price known"
        print(
            f"  {model}: {m['requests']} requests, {m['input_tokens']:,} input tokens, "
            f"up to {m['max_output_tokens']:,} output tokens, ceiling {price}"
        )
    if est["unpriced"]:
        print(f"No batch price for: {', '.join(est['unpriced'])}. Add it to PRICES in batch.py.")
    else:
        print(f"Cost ceiling at batch prices: {money(est['ceiling_usd'])}")
        print(
            "  (every reply uses its full max_tokens"
            + ("; shared system text is cached, input counted at the 1.25x cache write rate" if est["cached"] else "")
            + "; the real cost is usually well below this)"
        )


# ---------------------------------------------------------------- commands


def file_hash(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def ledger_entries():
    if not LEDGER.is_file():
        return []
    entries = []
    for line in LEDGER.read_text(encoding="utf-8").splitlines():
        if line.strip():
            entries.append(json.loads(line))
    return entries


def cmd_estimate(args, client):
    requests = load_requests(args.requests, args.default_model)
    est = make_estimate(client, requests)
    print_estimate(est)
    return 0


def cmd_submit(args, client):
    from anthropic.types.message_create_params import MessageCreateParamsNonStreaming
    from anthropic.types.messages.batch_create_params import Request

    requests = load_requests(args.requests, args.default_model)
    est = make_estimate(client, requests)
    print_estimate(est)
    if est["bytes"] > MAX_BYTES:
        raise UserError(f"the batch is {est['bytes']:,} bytes; the limit is {MAX_BYTES:,}")
    if est["unpriced"]:
        raise UserError("not sent: a model has no price in PRICES, so the cost cannot be checked")
    digest = file_hash(args.requests)
    earlier = [e for e in ledger_entries() if e.get("sha256") == digest]
    if earlier and not args.again:
        raise UserError(
            f"not sent: this exact file was already submitted as {earlier[-1]['batch_id']}. "
            "Fetch that batch instead; a repeat is billed twice. Use --again only if you mean it."
        )
    if not args.yes:
        print("Not sent. Re-run with --yes after the cost is approved.")
        return 2
    if est["ceiling_usd"] > args.max_usd:
        raise UserError(
            f"not sent: the ceiling ${est['ceiling_usd']:.2f} is over --max-usd {args.max_usd:.2f}. "
            "Get Flynn's yes for this cost, then re-run with a higher --max-usd."
        )
    batch = client.messages.batches.create(
        requests=[
            Request(custom_id=r["custom_id"], params=MessageCreateParamsNonStreaming(**p))
            for r, p in zip(requests, est["params"])
        ]
    )
    LEDGER.parent.mkdir(parents=True, exist_ok=True)
    with LEDGER.open("a", encoding="utf-8") as fh:
        fh.write(
            json.dumps(
                {
                    "batch_id": batch.id,
                    "submitted_at": datetime.now(timezone.utc).isoformat(timespec="seconds"),
                    "requests": len(requests),
                    "sha256": digest,
                    "source": str(args.requests),
                    "ceiling_usd": round(est["ceiling_usd"], 6),
                }
            )
            + "\n"
        )
    print(f"Submitted. Batch id: {batch.id}")
    print(f"Fetch with: build/venv/bin/python tools/batch/batch.py fetch {batch.id} <out.jsonl>")
    return 0


def result_record(item):
    """One output line for one batch result."""
    res = item.result
    rec = {"custom_id": item.custom_id, "status": res.type}
    if res.type == "succeeded":
        msg = res.message
        rec["text"] = "".join(b.text for b in msg.content if b.type == "text")
        rec["stop_reason"] = msg.stop_reason
        rec["model"] = msg.model
        rec["usage"] = {
            "input_tokens": msg.usage.input_tokens,
            "output_tokens": msg.usage.output_tokens,
            "cache_creation_input_tokens": getattr(msg.usage, "cache_creation_input_tokens", 0) or 0,
            "cache_read_input_tokens": getattr(msg.usage, "cache_read_input_tokens", 0) or 0,
        }
    elif res.type == "errored":
        err = getattr(getattr(res, "error", None), "error", None)
        rec["error"] = {
            "type": getattr(err, "type", "unknown"),
            "message": getattr(err, "message", ""),
        }
    return rec


def cmd_fetch(args, client):
    out = Path(args.out)
    if out.exists() and not args.force:
        raise UserError(f"{out} already exists; use --force to overwrite it")
    while True:
        batch = client.messages.batches.retrieve(args.batch_id)
        counts = batch.request_counts
        if batch.processing_status == "ended":
            break
        print(
            f"{batch.processing_status}: {counts.processing} processing, "
            f"{counts.succeeded} succeeded, {counts.errored} errored",
            file=sys.stderr,
        )
        if args.no_wait:
            print("Not finished yet (--no-wait).")
            return 2
        time.sleep(args.poll)

    records = {}
    for item in client.messages.batches.results(args.batch_id):
        records[item.custom_id] = result_record(item)

    out.parent.mkdir(parents=True, exist_ok=True)
    with out.open("w", encoding="utf-8") as fh:
        for custom_id in sorted(records):
            fh.write(json.dumps(records[custom_id], ensure_ascii=False) + "\n")

    status = Counter(r["status"] for r in records.values())
    truncated = [c for c, r in records.items() if r.get("stop_reason") == "max_tokens"]
    refused = [c for c, r in records.items() if r.get("stop_reason") == "refusal"]
    total, priced = 0.0, True
    for r in records.values():
        if r["status"] != "succeeded":
            continue
        cost = actual_cost(r["model"], r["usage"])
        if cost is None:
            priced = False
        else:
            total += cost
    print(f"Wrote {len(records)} results to {out}: " + ", ".join(f"{n} {s}" for s, n in sorted(status.items())))
    if priced:
        print(f"Actual cost at batch prices: {money(total)}")
    else:
        print("Actual cost not shown: a model in the results has no price in PRICES.")
    if truncated:
        print(f"Warning: {len(truncated)} reply(ies) stopped at max_tokens (cut off): {', '.join(sorted(truncated)[:10])}")
    if refused:
        print(f"Warning: {len(refused)} reply(ies) were refused: {', '.join(sorted(refused)[:10])}")
    return 0 if status.get("succeeded", 0) == len(records) else 3


# ---------------------------------------------------------------- main


def parse_args(argv):
    parser = argparse.ArgumentParser(
        description="Send prompts to the Claude Message Batches API (half price)."
    )
    sub = parser.add_subparsers(dest="command", required=True)

    def add_model_flag(p):
        p.add_argument(
            "--default-model",
            default=DEFAULT_MODEL,
            help=f"model for lines with no model (default {DEFAULT_MODEL})",
        )

    p = sub.add_parser("estimate", help="count tokens and print the cost ceiling (free)")
    p.add_argument("requests", help="requests .jsonl file")
    add_model_flag(p)
    p.set_defaults(func=cmd_estimate)

    p = sub.add_parser("submit", help="send the batch (needs --yes)")
    p.add_argument("requests", help="requests .jsonl file")
    p.add_argument("--yes", action="store_true", help="the cost was approved; actually send")
    p.add_argument(
        "--max-usd",
        type=float,
        default=DEFAULT_MAX_USD,
        help=f"refuse if the cost ceiling is above this (default {DEFAULT_MAX_USD:.2f})",
    )
    p.add_argument("--again", action="store_true", help="send even if this exact file was sent before")
    add_model_flag(p)
    p.set_defaults(func=cmd_submit)

    p = sub.add_parser("fetch", help="wait for a batch to end and save the results")
    p.add_argument("batch_id")
    p.add_argument("out", help="results .jsonl file to write")
    p.add_argument("--no-wait", action="store_true", help="exit with code 2 if not finished instead of waiting")
    p.add_argument("--poll", type=int, default=POLL_SECONDS, help="seconds between checks")
    p.add_argument("--force", action="store_true", help="overwrite an existing out file")
    p.set_defaults(func=cmd_fetch)

    return parser.parse_args(argv)


def main(argv=None):
    args = parse_args(sys.argv[1:] if argv is None else argv)
    try:
        import anthropic
    except ImportError:
        print(
            "The anthropic package is missing. From the repo root run:\n"
            "  python3 -m venv build/venv && build/venv/bin/pip install anthropic\n"
            "then run this script with build/venv/bin/python.",
            file=sys.stderr,
        )
        return 1
    try:
        client = anthropic.Anthropic()
        return args.func(args, client)
    except UserError as exc:
        print(f"Error: {exc}", file=sys.stderr)
        return 1
    except anthropic.AuthenticationError:
        print("Error: not signed in. Run `ant auth login` in Terminal, then try again.", file=sys.stderr)
        return 1
    except anthropic.NotFoundError as exc:
        print(f"Error: not found ({exc.message}). Check the model id or the batch id.", file=sys.stderr)
        return 1
    except anthropic.RateLimitError:
        print("Error: rate limited. Wait a minute and run the same command again.", file=sys.stderr)
        return 1
    except anthropic.APIStatusError as exc:
        print(f"Error: the API answered {exc.status_code}: {exc.message}", file=sys.stderr)
        return 1
    except anthropic.APIConnectionError:
        print("Error: could not reach the API. Check the network and run the command again.", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
