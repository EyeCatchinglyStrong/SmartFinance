"""Queries about the ledger against the filters they should give (007 SC-007).

Each part of the filter is scored on its own, over every query: a part that should be empty and
is not hides rows just as a wrong one does. Dates and amounts do not depend on a model. What a
query is about does, so run this with and without the LLM.
"""

import json
import time
from collections.abc import Iterable, Mapping, Sequence
from dataclasses import asdict, dataclass
from pathlib import Path
from typing import Any

import numpy as np

from smartfinance_ai.knowledge import Taxonomy
from smartfinance_ai.search import Interpretation, JalaliDate, LedgerQueryInterpreter, parse_jalali
from smartfinance_ai.search.interpreter import RULES
from smartfinance_ai.search.semantic import keyword_categories, search_terms

# Every query is asked on this day, a Friday.
TODAY = JalaliDate(1405, 8, 15)
PARTS = ("categories", "merchants", "dates", "amounts", "direction", "text_terms")


@dataclass(frozen=True, slots=True)
class LedgerQueryCase:
    id: str
    query: str
    split: str = "holdout"
    category_ids: tuple[str, ...] = ()
    # Right as well, but not asked for in so many words.
    category_ids_ok: tuple[str, ...] = ()
    merchants: tuple[str, ...] = ()
    direction: str = ""
    direction_ok: tuple[str, ...] = ()
    dates: tuple[str, str] = ("", "")
    amounts: tuple[int, int] = (0, 0)
    text_terms: tuple[str, ...] = ()


@dataclass(frozen=True, slots=True)
class LedgerSearchReport:
    n: int
    # What the keyword search this replaces finds for the same queries.
    keyword_categories: float
    categories: float
    merchants: float
    dates: float
    amounts: float
    direction: float
    text_terms: float
    whole_filter: float
    by_rules_alone: float
    p50_ms: float
    p95_ms: float
    # Query id → the parts that were wrong.
    misses: Mapping[str, tuple[str, ...]]

    def to_dict(self) -> dict[str, Any]:
        return asdict(self)

    def to_markdown(self) -> str:
        shares = {
            "right categories, keyword search": self.keyword_categories,
            "right categories": self.categories,
            "right merchants": self.merchants,
            "right dates": self.dates,
            "right amounts": self.amounts,
            "right direction": self.direction,
            "right words to search for": self.text_terms,
            "whole filter right": self.whole_filter,
            "answered by rules and catalog alone": self.by_rules_alone,
        }
        return "\n".join(
            [
                "| metric | value |",
                "|---|---|",
                *(f"| {name} | {share:.1%} |" for name, share in shares.items()),
                f"| p50 / p95 | {self.p50_ms:.0f} / {self.p95_ms:.0f} ms |",
                f"\nqueries: {self.n}",
            ]
        )


def load_ledger_queries(path: Path, taxonomy: Taxonomy) -> list[LedgerQueryCase]:
    return [
        _case(json.loads(line), taxonomy)
        for line in path.read_text(encoding="utf-8").splitlines()
        if line.strip()
    ]


def _case(row: dict[str, Any], taxonomy: Taxonomy) -> LedgerQueryCase:
    case = LedgerQueryCase(
        id=row["id"],
        query=row["query"],
        split=row.get("split", "holdout"),
        category_ids=tuple(row.get("category_ids", ())),
        category_ids_ok=tuple(row.get("category_ids_ok", ())),
        merchants=tuple(row.get("merchants", ())),
        direction=row.get("direction", ""),
        direction_ok=tuple(row.get("direction_ok", ())),
        dates=(row.get("jalali_from", ""), row.get("jalali_to", "")),
        amounts=(row.get("amount_min_minor", 0), row.get("amount_max_minor", 0)),
        text_terms=tuple(row.get("text_terms", ())),
    )
    unknown = [c for c in (*case.category_ids, *case.category_ids_ok) if c not in taxonomy]
    if unknown:
        raise ValueError(f"{case.id}: unknown categories {unknown}")
    if not {case.direction, *case.direction_ok} <= {"", "debit", "credit"}:
        raise ValueError(f"{case.id}: unknown direction")
    for day in filter(None, case.dates):
        try:
            parse_jalali(day)
        except ValueError as exc:
            raise ValueError(f"{case.id}: {exc}") from exc
    return case


async def evaluate_ledger_search(
    interpreter: LedgerQueryInterpreter,
    cases: Sequence[LedgerQueryCase],
    taxonomy: Taxonomy,
    *,
    allow_llm: bool = True,
) -> LedgerSearchReport:
    wrong: dict[str, tuple[str, ...]] = {}
    by_rules, by_keyword, latencies = 0, 0, []
    terms = search_terms(taxonomy)
    for case in cases:
        hits = keyword_categories(case.query, terms)
        most = [c for c, shared in hits.items() if shared == max(hits.values())]
        by_keyword += _right_categories(case, most, taxonomy)
        started = time.perf_counter()
        result = await interpreter.interpret(case.query, TODAY, allow_llm=allow_llm)
        latencies.append((time.perf_counter() - started) * 1000)
        by_rules += result.model_id == RULES
        wrong[case.id] = tuple(_wrong_parts(case, result, taxonomy))

    total = max(len(cases), 1)
    right = {part: 1 - sum(part in parts for parts in wrong.values()) / total for part in PARTS}
    return LedgerSearchReport(
        n=len(cases),
        keyword_categories=by_keyword / total,
        **right,
        whole_filter=sum(not parts for parts in wrong.values()) / total,
        by_rules_alone=by_rules / total,
        p50_ms=float(np.percentile(latencies, 50)) if latencies else 0.0,
        p95_ms=float(np.percentile(latencies, 95)) if latencies else 0.0,
        misses={case_id: parts for case_id, parts in wrong.items() if parts},
    )


def _wrong_parts(
    case: LedgerQueryCase, result: Interpretation, taxonomy: Taxonomy
) -> Iterable[str]:
    got, dates, amounts = result.filter, result.filter.dates, result.filter.amounts

    if not _right_categories(case, got.category_ids, taxonomy):
        yield "categories"
    # A merchant comes with every spelling of its name, all in the same category.
    keys = {m.merchant_key for m in got.merchants}
    kinds = {m.category_id for m in got.merchants if m.merchant_key in case.merchants}
    if not set(case.merchants) <= keys or any(m.category_id not in kinds for m in got.merchants):
        yield "merchants"
    first = str(dates.first) if dates and dates.first else ""
    if (first, str(dates.last) if dates else "") != case.dates:
        yield "dates"
    if (amounts.min_minor if amounts else 0, amounts.max_minor if amounts else 0) != case.amounts:
        yield "amounts"
    if got.direction not in (case.direction, *case.direction_ok):
        yield "direction"
    if set(got.text_terms) != set(case.text_terms):
        yield "text_terms"


def _right_categories(
    case: LedgerQueryCase, category_ids: Iterable[str], taxonomy: Taxonomy
) -> bool:
    wanted = _leaves(case.category_ids, taxonomy)
    return (
        wanted
        <= _leaves(category_ids, taxonomy)
        <= wanted | _leaves(case.category_ids_ok, taxonomy)
    )


def _leaves(category_ids: Iterable[str], taxonomy: Taxonomy) -> set[str]:
    """A parent stands for its leaves, so either way to say it is the same answer."""
    wanted = set(category_ids)
    return {c.id for c in taxonomy.leaves() if c.id in wanted or c.parent_id in wanted}
