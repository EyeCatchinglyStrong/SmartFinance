"""Eval metrics and CI gates.

Definitions (all over the full dataset unless stated):

- ``accuracy``: share of items whose shown category is right without the user
  editing it: auto-accepted and correct, or suggested and correct (one tap to
  confirm). This is the FS target "≥ 90% correct without correction".
- ``auto_rate``: share auto-accepted.
- ``auto_precision``: of the auto-accepted items, share that are correct. Target
  ≥ 97%: auto-accepting a wrong category silently corrupts the ledger.
- ``llm_share``: share of items whose answer came from the LLM level. Target < 10%
  overall; this harness measures only what reaches the service, which is the tail
  the device could not resolve, so the number here is an upper bound.
- ``uncategorized_rate``: share shown as uncategorized.
- ``macro_f1``: unweighted mean F1 over categories that were expected or shown. Rare
  categories count as much as common ones, which ``accuracy`` hides.
- ``p95_batch_ms``: 95th percentile time per classify call.
"""

import math
from collections import Counter
from collections.abc import Sequence
from dataclasses import asdict, dataclass, field
from typing import Any

from smartfinance_ai.evals.dataset import EvalCase
from smartfinance_ai.pipeline import Decision, Level, Prediction


@dataclass(frozen=True, slots=True)
class Miss:
    id: str
    expected: str
    got: str
    level: str
    decision: str
    tags: tuple[str, ...]


@dataclass(frozen=True, slots=True)
class EvalReport:
    n: int
    accuracy: float
    auto_rate: float
    auto_precision: float
    llm_share: float
    uncategorized_rate: float
    macro_f1: float
    p95_batch_ms: float
    by_level: dict[str, int]
    accuracy_by_tag: dict[str, float]
    misses: tuple[Miss, ...] = field(default=())

    def to_dict(self) -> dict[str, Any]:
        return asdict(self)

    def to_markdown(self) -> str:
        lines = [
            "| metric | value |",
            "|---|---|",
            f"| items | {self.n} |",
            f"| accuracy (no correction) | {self.accuracy:.1%} |",
            f"| auto-accept rate | {self.auto_rate:.1%} |",
            f"| auto-accept precision | {self.auto_precision:.1%} |",
            f"| LLM share | {self.llm_share:.1%} |",
            f"| uncategorized | {self.uncategorized_rate:.1%} |",
            f"| macro F1 | {self.macro_f1:.3f} |",
            f"| p95 batch latency | {self.p95_batch_ms:.0f} ms |",
            "",
            "| level | items |",
            "|---|---|",
            *(f"| {level} | {count} |" for level, count in sorted(self.by_level.items())),
            "",
            "| tag | accuracy |",
            "|---|---|",
            *(f"| {tag} | {acc:.1%} |" for tag, acc in sorted(self.accuracy_by_tag.items())),
        ]
        return "\n".join(lines)


def _shown_correct(prediction: Prediction, expected: str) -> bool:
    return prediction.decision is not Decision.UNCATEGORIZED and prediction.category_id == expected


def _macro_f1(cases: Sequence[EvalCase], predictions: Sequence[Prediction]) -> float:
    true_pos: Counter[str] = Counter()
    false_pos: Counter[str] = Counter()
    false_neg: Counter[str] = Counter()
    for case, prediction in zip(cases, predictions, strict=True):
        shown = "" if prediction.decision is Decision.UNCATEGORIZED else prediction.category_id
        if shown == case.expected:
            true_pos[shown] += 1
            continue
        false_neg[case.expected] += 1
        if shown:
            false_pos[shown] += 1
    labels = set(true_pos) | set(false_pos) | set(false_neg)
    scores = [
        2 * true_pos[label] / (2 * true_pos[label] + false_pos[label] + false_neg[label])
        for label in labels
    ]
    return sum(scores) / len(scores) if scores else 0.0


def _p95(values: Sequence[float]) -> float:
    if not values:
        return 0.0
    ordered = sorted(values)
    return ordered[min(len(ordered) - 1, math.ceil(0.95 * len(ordered)) - 1)]


def compute_report(
    cases: Sequence[EvalCase],
    predictions: Sequence[Prediction],
    batch_ms: Sequence[float] = (),
) -> EvalReport:
    if len(cases) != len(predictions):
        raise ValueError("one prediction per case required")
    n = len(cases)
    auto = [p for p in predictions if p.decision is Decision.AUTO_ACCEPT]
    correct_auto = sum(
        1
        for c, p in zip(cases, predictions, strict=True)
        if p.decision is Decision.AUTO_ACCEPT and p.category_id == c.expected
    )
    correct = [_shown_correct(p, c.expected) for c, p in zip(cases, predictions, strict=True)]

    tag_totals: Counter[str] = Counter()
    tag_correct: Counter[str] = Counter()
    for case, ok in zip(cases, correct, strict=True):
        for tag in case.tags:
            tag_totals[tag] += 1
            tag_correct[tag] += ok

    misses = tuple(
        Miss(c.item.item_id, c.expected, p.category_id, p.level, p.decision, c.tags)
        for c, p, ok in zip(cases, predictions, correct, strict=True)
        if not ok
    )
    return EvalReport(
        n=n,
        accuracy=sum(correct) / n,
        auto_rate=len(auto) / n,
        auto_precision=correct_auto / len(auto) if auto else 1.0,
        llm_share=sum(p.level is Level.LLM for p in predictions) / n,
        uncategorized_rate=sum(p.decision is Decision.UNCATEGORIZED for p in predictions) / n,
        macro_f1=_macro_f1(cases, predictions),
        p95_batch_ms=_p95(batch_ms),
        by_level=dict(Counter(str(p.level) for p in predictions)),
        accuracy_by_tag={t: tag_correct[t] / tag_totals[t] for t in tag_totals},
        misses=misses,
    )


@dataclass(frozen=True, slots=True)
class Gates:
    """Minimum quality a change must keep. Checked in CI (QA-10)."""

    min_accuracy: float = 0.0
    min_macro_f1: float = 0.0
    min_auto_precision: float = 0.97
    max_llm_share: float = 1.0
    max_uncategorized_rate: float = 1.0

    def failures(self, report: EvalReport) -> list[str]:
        checks = [
            (report.accuracy >= self.min_accuracy, "accuracy", report.accuracy, self.min_accuracy),
            (report.macro_f1 >= self.min_macro_f1, "macro_f1", report.macro_f1, self.min_macro_f1),
            (
                report.auto_precision >= self.min_auto_precision,
                "auto_precision",
                report.auto_precision,
                self.min_auto_precision,
            ),
            (
                report.llm_share <= self.max_llm_share,
                "llm_share",
                report.llm_share,
                self.max_llm_share,
            ),
            (
                report.uncategorized_rate <= self.max_uncategorized_rate,
                "uncategorized_rate",
                report.uncategorized_rate,
                self.max_uncategorized_rate,
            ),
        ]
        return [
            f"{name} {value:.3f} vs gate {gate:.3f}" for ok, name, value, gate in checks if not ok
        ]
