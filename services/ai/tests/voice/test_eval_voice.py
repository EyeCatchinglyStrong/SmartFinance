"""The voice eval harness itself: the dataset parses and the metrics count what they say."""

from pathlib import Path

import pytest

from smartfinance_ai.evals.voice import (
    evaluate_voice,
    load_voice_cases,
    load_voice_ledger,
)
from smartfinance_ai.knowledge import load_taxonomy
from smartfinance_ai.knowledge.dictionary import MerchantDictionary
from smartfinance_ai.voice.merchants import CatalogMerchantResolver
from smartfinance_ai.voice.resolver import VoiceLabelResolver

DATASET = Path("evals/datasets/voice_v1.jsonl")
LEDGER = Path("evals/datasets/voice_ledger_v1.json")
TAXONOMY = load_taxonomy(1)


def _resolver() -> VoiceLabelResolver:
    dictionary = MerchantDictionary(TAXONOMY)
    dictionary.load(
        [
            ("اسنپ", "transport.ride_hailing"),
            ("تپسی", "transport.ride_hailing"),
            ("شاتل", "bills.internet"),
            ("دیجی کالا", "shopping.online"),
        ]
    )
    # No gateway: this exercises the deterministic floor, which needs no network.
    return VoiceLabelResolver(TAXONOMY, CatalogMerchantResolver(dictionary))


class TestDataset:
    def test_every_case_parses_and_names_a_split(self) -> None:
        cases = load_voice_cases(DATASET)

        assert len(cases) >= 20
        assert {c.split for c in cases} <= {"tune", "holdout"}

    def test_expected_rows_exist_in_the_ledger(self) -> None:
        rows, _ = load_voice_ledger(LEDGER)
        ids = {r.row_id for r in rows} | {"none"}

        assert all(c.expect in ids for c in load_voice_cases(DATASET))

    def test_the_ledger_carries_no_floats_in_money(self) -> None:
        rows, _ = load_voice_ledger(LEDGER)

        assert all(isinstance(r.amount_minor, int) for r in rows)

    def test_out_of_scope_and_absent_cases_are_present(self) -> None:
        tags = {c.tag for c in load_voice_cases(DATASET)}

        assert {"loose", "misheard", "out_of_scope", "absent"} <= tags


class TestReport:
    async def test_the_deterministic_floor_scores_the_terse_cases(self) -> None:
        cases = [c for c in load_voice_cases(DATASET) if c.tag == "terse"]
        rows, now = load_voice_ledger(LEDGER)

        report = await evaluate_voice(_resolver(), cases, rows, now)

        # Without an LLM the amount alone has to carry it; that is the floor, not the goal.
        assert report.n == len(cases)
        assert report.picked_right_row > 0.5

    async def test_an_out_of_scope_phrase_is_refused(self) -> None:
        cases = [c for c in load_voice_cases(DATASET) if c.tag == "out_of_scope"]
        rows, now = load_voice_ledger(LEDGER)

        report = await evaluate_voice(_resolver(), cases, rows, now)

        assert report.refused_when_nothing_fits == pytest.approx(1.0)
