import json
from pathlib import Path
from typing import Any

import pytest

from smartfinance_ai.evals.ledger_search import (
    TODAY,
    evaluate_ledger_search,
    load_ledger_queries,
)
from smartfinance_ai.knowledge import load_taxonomy
from smartfinance_ai.knowledge.dictionary import MerchantDictionary, load_seed
from smartfinance_ai.llm import LlmGateway, ScriptedProvider, TokenBudget
from smartfinance_ai.privacy import Stage, pii_gate
from smartfinance_ai.retrieval import InMemoryVectorIndex
from smartfinance_ai.search import SemanticSearch
from smartfinance_ai.search.interpreter import LedgerQueryInterpreter
from tests.retrieval.fakes import TrigramEmbedder

TAXONOMY = load_taxonomy(1)
GOLDEN = Path("evals/datasets/search_golden_v1.jsonl")


def _interpreter(*answers: dict[str, Any]) -> LedgerQueryInterpreter:
    embedder = TrigramEmbedder()
    dictionary = MerchantDictionary(TAXONOMY)
    load_seed(dictionary)
    return LedgerQueryInterpreter(
        SemanticSearch(embedder, TAXONOMY, InMemoryVectorIndex(embedder.dim)),
        dictionary,
        LlmGateway([ScriptedProvider(answers)], TokenBudget(1_000_000), backoff_s=0),
    )


def _cases(tmp_path: Path, *rows: dict[str, Any]) -> Any:
    path = tmp_path / "cases.jsonl"
    path.write_text("\n".join(json.dumps(row) for row in rows), encoding="utf-8")
    return load_ledger_queries(path, TAXONOMY)


async def test_each_part_is_scored_on_its_own(tmp_path: Path) -> None:
    coffee = {"category_ids": ["food.cafe"], "direction": "debit"}
    month = {"jalali_from": "1405-07-01", "jalali_to": "1405-07-30"}
    cases = _cases(
        tmp_path,
        {"id": "right", "query": "قهوه ماه پیش", **coffee, **month},
        {"id": "wrong date", "query": "قهوه ماه پیش", **coffee},
        {"id": "wrong place", "query": "قهوه", "category_ids": ["food.restaurant"]},
        {"id": "amount", "query": "قهوه بالای ۲۰۰ هزار", **coffee, "amount_min_minor": 2_000_000},
    )

    report = await evaluate_ledger_search(_interpreter(), cases, TAXONOMY)

    assert report.n == 4
    assert report.categories == 0.75
    assert report.dates == 0.75
    assert report.amounts == 1.0
    assert report.direction == 0.75
    assert report.whole_filter == 0.5
    assert report.by_rules_alone == 1.0
    assert report.misses == {"wrong date": ("dates",), "wrong place": ("categories", "direction")}
    assert "| right dates | 75.0% |" in report.to_markdown()


async def test_the_old_keyword_search_is_scored_on_the_same_queries(tmp_path: Path) -> None:
    coffee = {"category_ids": ["food.cafe"], "direction": "debit"}
    cases = _cases(
        tmp_path,
        {"id": "same word", "query": "قهوه", **coffee},
        {"id": "other words", "query": "لاته صبح‌ها", **coffee},
    )

    report = await evaluate_ledger_search(_interpreter(), cases, TAXONOMY, allow_llm=False)

    assert report.keyword_categories == 0.5
    assert "| right categories, keyword search | 50.0% |" in report.to_markdown()


async def test_a_merchant_counts_with_any_of_its_spellings(tmp_path: Path) -> None:
    cases = _cases(
        tmp_path,
        {"id": "named", "query": "اسنپ", "merchants": ["اسنپ"]},
        {"id": "other", "query": "تپسی", "merchants": ["اسنپ"]},
        {"id": "none", "query": "قهوه", "category_ids": ["food.cafe"], "direction": "debit"},
    )

    report = await evaluate_ledger_search(_interpreter(), cases, TAXONOMY)

    assert report.merchants == pytest.approx(2 / 3)
    assert report.misses == {"other": ("merchants",)}


async def test_a_parent_and_all_its_leaves_are_the_same_answer(tmp_path: Path) -> None:
    travel = {"query": "سفر", "direction": "debit"}
    cases = _cases(
        tmp_path,
        {"id": "leaves", "category_ids": ["travel.tickets", "travel.lodging"], **travel},
        {"id": "less", "category_ids": ["travel.tickets"], **travel},
        {
            "id": "allowed",
            "category_ids": ["travel.tickets"],
            "category_ids_ok": ["travel.lodging"],
            **travel,
        },
    )

    report = await evaluate_ledger_search(_interpreter(), cases, TAXONOMY)

    assert report.misses == {"less": ("categories",)}


async def test_the_golden_set_is_valid_and_dates_and_amounts_are_all_read() -> None:
    cases = load_ledger_queries(GOLDEN, TAXONOMY)

    assert len(cases) >= 30
    assert {c.split for c in cases} == {"tune", "holdout"}
    assert str(TODAY) == "1405-08-15"
    for case in cases:
        pii_gate.require(case.query, Stage.SEARCH)
    # Rules read them, so no model is needed to hold this.
    report = await evaluate_ledger_search(_interpreter(), cases, TAXONOMY)
    assert report.dates == report.amounts == 1.0


@pytest.mark.parametrize(
    "wrong",
    [{"category_ids": ["nope"]}, {"jalali_from": "1405-13-01"}, {"direction": "up"}],
)
def test_a_wrong_label_fails_at_load(tmp_path: Path, wrong: dict[str, Any]) -> None:
    with pytest.raises(ValueError, match="q1"):
        _cases(tmp_path, {"id": "q1", "query": "قهوه", **wrong})
