"""The numbers of the admin's quality dashboard (018 FR-021, research R8).

Shares are basis points that add up to exactly 10,000, so the dashboard never shows 99.99%.
Accuracy is what users made of the answers: confirmed without a change, among the ones they
confirmed or corrected. That is not the accuracy on all answers, since people rather react to
a wrong one. ``make eval`` measures that, on labeled data.
"""

from collections.abc import Sequence
from dataclasses import dataclass

from smartfinance_ai.llm.gateway import MICRO_CENTS
from smartfinance_ai.pipeline.call_log import Usage
from smartfinance_ai.pipeline.types import Level
from smartfinance_ai.quality.report import OperatingReport, Targets

WHOLE_BP = 10_000

# Where one confidence bucket ends and the next one starts, as the dashboard (A03) shows them.
CONFIDENCE_BOUNDS_BP = (8_000, 9_500)
CONFIDENCE_BOUNDS = tuple(bound / WHOLE_BP for bound in CONFIDENCE_BOUNDS_BP)

# Fewer judged answers than this fail no gate. Two corrections on a quiet day are not a fault.
MIN_JUDGED = 30


@dataclass(frozen=True, slots=True)
class Bucket:
    min_bp: int
    max_bp: int
    share_bp: int


@dataclass(frozen=True, slots=True)
class QualityStats:
    predictions: int
    levels_bp: dict[Level, int]
    buckets: tuple[Bucket, ...]  # most confident first
    accuracy_bp: int  # 0 when it was not measured
    p95_latency_ms: int
    llm_cost_cents: int
    failing: tuple[str, ...]  # the gates that do, in words

    @property
    def offline_bp(self) -> int:
        """Answered without the LLM. What no level answered was not resolved at all."""
        return sum(self.levels_bp[lv] for lv in (Level.CACHE, Level.DICTIONARY, Level.RETRIEVAL))


def compute_quality_stats(report: OperatingReport, usage: Usage, targets: Targets) -> QualityStats:
    """``report`` and ``usage`` have to cover the same window."""
    items = {stats.level: stats.items for stats in report.by_level}
    levels = shares_bp([items.get(level, 0) for level in Level])
    edges = (0, *CONFIDENCE_BOUNDS_BP, WHOLE_BP)
    buckets = [
        Bucket(low, high, share)
        for low, high, share in zip(edges, edges[1:], shares_bp(usage.confidence), strict=False)
    ]

    judged = usage.confirmed + usage.corrected
    # Without a single confirmation nothing is known: an app that only sends corrections would
    # look like a service that is always wrong.
    accuracy = usage.confirmed / judged if usage.confirmed else None
    return QualityStats(
        predictions=report.n,
        levels_bp=dict(zip(Level, levels, strict=True)),
        buckets=tuple(reversed(buckets)),
        accuracy_bp=round((accuracy or 0) * WHOLE_BP),
        p95_latency_ms=usage.p95_ms,
        llm_cost_cents=(usage.llm_micro_cents + MICRO_CENTS // 2) // MICRO_CENTS,
        failing=tuple(targets.failures(report, accuracy if judged >= MIN_JUDGED else None)),
    )


def shares_bp(counts: Sequence[int]) -> list[int]:
    """Each count's share of all. The largest remainders are rounded up, so the sum is exact."""
    total = sum(counts)
    if total == 0:
        return [0] * len(counts)
    exact = [divmod(count * WHOLE_BP, total) for count in counts]
    missing = WHOLE_BP - sum(share for share, _ in exact)
    rounded_up = sorted(range(len(counts)), key=lambda i: exact[i][1], reverse=True)[:missing]
    return [share + (i in rounded_up) for i, (share, _) in enumerate(exact)]
