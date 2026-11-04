"""Semantic search against the keyword search it replaces (rubric: "مقایسه سرچ قبلی و جدید").

Both searches look in the same phrases, so the difference is meaning versus shared
words. A case passes if its expected category is among the top 3 results. Cases with
no expected category are out of scope ("پایتخت فرانسه کجاست"): any result is a false
positive, which is what a report of recall alone would hide.

Thresholds are chosen on the ``tune`` split; the numbers to quote are ``holdout``.
"""

import json
from collections.abc import Sequence
from dataclasses import asdict, dataclass
from pathlib import Path
from typing import Any

from smartfinance_ai.knowledge import Taxonomy
from smartfinance_ai.search import SemanticSearch, keyword_categories, search_terms


@dataclass(frozen=True, slots=True)
class SearchCase:
    id: str
    query: str
    expected: str | None
    tag: str = "direct"
    split: str = "holdout"


@dataclass(frozen=True, slots=True)
class SearchReport:
    n: int
    semantic_hit_at_1: float
    semantic_hit_at_3: float
    keyword_hit_at_1: float
    keyword_hit_at_3: float
    paraphrase_semantic_hit_at_3: float
    paraphrase_keyword_hit_at_3: float
    no_result_rate: float
    out_of_scope_false_positives: float
    keyword_out_of_scope_false_positives: float
    misses: tuple[str, ...]

    def to_dict(self) -> dict[str, Any]:
        return asdict(self)

    def to_markdown(self) -> str:
        return "\n".join(
            [
                "| metric | keyword | semantic |",
                "|---|---|---|",
                f"| right category first | {self.keyword_hit_at_1:.1%} | "
                f"{self.semantic_hit_at_1:.1%} |",
                f"| right category in top 3 | {self.keyword_hit_at_3:.1%} | "
                f"{self.semantic_hit_at_3:.1%} |",
                f"| same, paraphrases only | {self.paraphrase_keyword_hit_at_3:.1%} | "
                f"{self.paraphrase_semantic_hit_at_3:.1%} |",
                f"| out-of-scope query gets a result | "
                f"{self.keyword_out_of_scope_false_positives:.1%} | "
                f"{self.out_of_scope_false_positives:.1%} |",
                f"| in-scope query gets no result | - | {self.no_result_rate:.1%} |",
                f"\nqueries: {self.n}",
            ]
        )


def load_search_cases(path: Path, taxonomy: Taxonomy) -> list[SearchCase]:
    cases: list[SearchCase] = []
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.strip():
            row = json.loads(line)
            expected = row.get("expected")
            if expected is not None and expected not in taxonomy:
                raise ValueError(f"{row['id']}: unknown label {expected}")
            cases.append(
                SearchCase(
                    row["id"],
                    row["query"],
                    expected,
                    row.get("tag", "direct"),
                    row.get("split", "holdout"),
                )
            )
    return cases


def _rate(hits: int, total: int) -> float:
    return hits / total if total else 0.0


def evaluate_search(
    search: SemanticSearch, cases: Sequence[SearchCase], taxonomy: Taxonomy
) -> SearchReport:
    pairs = search_terms(taxonomy)
    semantic: dict[str, list[str]] = {}
    keyword: dict[str, list[str]] = {}
    for case in cases:
        semantic[case.id] = [c.category_id for c in search.search(case.query, limit=3).categories]
        hits = keyword_categories(case.query, pairs)
        keyword[case.id] = sorted(hits, key=lambda category_id: hits[category_id], reverse=True)[:3]

    scoped = [c for c in cases if c.expected is not None]
    paraphrases = [c for c in scoped if c.tag == "paraphrase"]
    outside = [c for c in cases if c.expected is None]

    def first(found: dict[str, list[str]]) -> float:
        return _rate(sum(found[c.id][:1] == [c.expected] for c in scoped), len(scoped))

    def top3(found: dict[str, list[str]], among: Sequence[SearchCase]) -> float:
        return _rate(sum(c.expected in found[c.id] for c in among), len(among))

    def noise(found: dict[str, list[str]]) -> float:
        return _rate(sum(bool(found[c.id]) for c in outside), len(outside))

    return SearchReport(
        n=len(cases),
        semantic_hit_at_1=first(semantic),
        semantic_hit_at_3=top3(semantic, scoped),
        keyword_hit_at_1=first(keyword),
        keyword_hit_at_3=top3(keyword, scoped),
        paraphrase_semantic_hit_at_3=top3(semantic, paraphrases),
        paraphrase_keyword_hit_at_3=top3(keyword, paraphrases),
        no_result_rate=_rate(sum(not semantic[c.id] for c in scoped), len(scoped)),
        out_of_scope_false_positives=noise(semantic),
        keyword_out_of_scope_false_positives=noise(keyword),
        misses=tuple(c.id for c in scoped if c.expected not in semantic[c.id]),
    )
