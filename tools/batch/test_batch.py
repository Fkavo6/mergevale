"""Offline checks for batch.py (no network). Run: build/venv/bin/python -m unittest discover -s tools/batch"""

import json
import tempfile
import unittest
from pathlib import Path

import batch


def write_lines(lines):
    f = tempfile.NamedTemporaryFile("w", suffix=".jsonl", delete=False, encoding="utf-8")
    f.write("\n".join(lines) + "\n")
    f.close()
    return f.name


def line(**kw):
    base = {"custom_id": "a", "prompt": "hi"}
    base.update(kw)
    return json.dumps(base)


class LoadTests(unittest.TestCase):
    def test_defaults(self):
        reqs = batch.load_requests(write_lines([line()]))
        self.assertEqual(reqs[0]["model"], "claude-sonnet-5-5")
        self.assertEqual(reqs[0]["max_tokens"], batch.DEFAULT_MAX_TOKENS)

    def test_rejects_bad_input(self):
        bad = [
            [line(custom_id="has space")],
            [line(), line()],  # duplicate id
            [line(prompt="  ")],
            [line(max_token=5)],  # typo key
            [line(max_tokens=0)],
            [line(effort="huge")],
            ["not json"],
            [""],
        ]
        for lines in bad:
            with self.subTest(lines=lines):
                with self.assertRaises(batch.UserError):
                    batch.load_requests(write_lines(lines))


class ParamsTests(unittest.TestCase):
    def test_shared_system_is_cached_single_is_not(self):
        reqs = batch.load_requests(
            write_lines(
                [
                    line(custom_id="a", system="shared"),
                    line(custom_id="b", system="shared"),
                    line(custom_id="c", system="alone"),
                ]
            )
        )
        a, b, c = batch.build_params(reqs)
        self.assertEqual(a["system"][0]["cache_control"], {"type": "ephemeral"})
        self.assertEqual(a["system"], b["system"])
        self.assertEqual(c["system"], "alone")

    def test_effort_goes_to_output_config(self):
        reqs = batch.load_requests(write_lines([line(effort="low")]))
        self.assertEqual(batch.build_params(reqs)[0]["output_config"], {"effort": "low"})


class PriceTests(unittest.TestCase):
    def test_money_keeps_tiny_costs_visible(self):
        self.assertEqual(batch.money(0.000516), "$0.000516")
        self.assertEqual(batch.money(0.0123), "$0.0123")
        self.assertEqual(batch.money(2.5), "$2.50")

    def test_batch_prices(self):
        self.assertAlmostEqual(batch.input_cost("claude-sonnet-5-5", 1_000_000), 1.0)
        self.assertAlmostEqual(batch.output_cost("claude-sonnet-5-5", 10, 1_000_000), 5.0)

    def test_haiku_long_prompt_tier(self):
        # Over 100,000 prompt tokens the whole request is priced at $0.25 in, $1.25 out.
        self.assertAlmostEqual(batch.input_cost("claude-haiku-5-5", 200_000), 200_000 * 0.25 / 1e6)
        self.assertAlmostEqual(batch.output_cost("claude-haiku-5-5", 200_000, 1_000_000), 1.25)

    def test_haiku_short_prompt_tier(self):
        self.assertAlmostEqual(batch.input_cost("claude-haiku-5-5", 100_000), 100_000 * 0.05 / 1e6)

    def test_unknown_model_has_no_price(self):
        self.assertIsNone(batch.input_cost("claude-nope", 5))

    def test_actual_cost_with_cache(self):
        usage = {
            "input_tokens": 1_000_000,
            "cache_creation_input_tokens": 1_000_000,
            "cache_read_input_tokens": 1_000_000,
            "output_tokens": 1_000_000,
        }
        # Sonnet 5.5 batch: 1.00 + 1.25 + 0.05 (read) + 5.00 (output)
        self.assertAlmostEqual(batch.actual_cost("claude-sonnet-5-5", usage), 7.30)


class _Counted:
    def __init__(self, n):
        self.input_tokens = n


class StubClient:
    """Stands in for anthropic.Anthropic(); records batch creates, never touches the network."""

    def __init__(self):
        self.created = []
        self.messages = self
        self.batches = self

    def count_tokens(self, **kwargs):
        return _Counted(100)

    def create(self, requests):
        self.created.append(requests)

        class Made:
            id = "msgbatch_stub"

        return Made()


class SubmitGuardTests(unittest.TestCase):
    """The money guards in submit: no --yes, ceiling over --max-usd, repeat of a sent file."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.old_ledger = batch.LEDGER
        batch.LEDGER = Path(self.tmp.name) / "submitted.jsonl"
        self.addCleanup(setattr, batch, "LEDGER", self.old_ledger)

    def args(self, path, **kw):
        base = dict(requests=path, yes=False, max_usd=3.0, again=False, default_model="claude-sonnet-5-5")
        base.update(kw)
        return type("Args", (), base)()

    def test_no_yes_sends_nothing(self):
        client = StubClient()
        path = write_lines([line()])
        self.assertEqual(batch.cmd_submit(self.args(path), client), 2)
        self.assertEqual(client.created, [])

    def test_ceiling_over_max_usd_sends_nothing_even_with_yes(self):
        client = StubClient()
        path = write_lines([line(max_tokens=1_000_000)])  # 1M output tokens at $5/MTok = $5
        with self.assertRaises(batch.UserError):
            batch.cmd_submit(self.args(path, yes=True), client)
        self.assertEqual(client.created, [])

    def test_under_cap_sends_once_and_repeat_is_refused(self):
        client = StubClient()
        path = write_lines([line()])
        self.assertEqual(batch.cmd_submit(self.args(path, yes=True), client), 0)
        self.assertEqual(len(client.created), 1)
        self.assertIn("msgbatch_stub", batch.LEDGER.read_text())
        with self.assertRaises(batch.UserError):
            batch.cmd_submit(self.args(path, yes=True), client)
        self.assertEqual(len(client.created), 1)

    def test_unpriced_model_sends_nothing(self):
        client = StubClient()
        path = write_lines([line(model="claude-nope")])
        with self.assertRaises(batch.UserError):
            batch.cmd_submit(self.args(path, yes=True), client)
        self.assertEqual(client.created, [])


if __name__ == "__main__":
    unittest.main()
