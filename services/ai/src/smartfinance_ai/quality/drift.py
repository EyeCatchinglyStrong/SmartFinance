"""Has the cascade started behaving differently? Two call-log windows, compared.

Deliberately not a Prometheus gauge. ``classify_predictions_total`` already carries
``level`` and ``decision`` labels, so PromQL compares an hour against the same hour
last week better than a recomputed gauge would, and one definition of drift is worth
more than two that disagree. This covers what PromQL cannot: the 30 days the call log
retains, across restarts and past the metrics retention window, with the mean
confidence per level that a counter does not hold.

What moves, and what it usually means:

- the level mix: work shifting between levels. The dictionary losing share to the LLM
  is the expensive direction; the LLM losing all of its share usually means it is
  down or out of budget, not that it got cheap.
- ``llm_share``: cost and the FS target directly.
- ``uncategorized_rate``: the regression a user can see.
- mean confidence per level: a level answering with less conviction than it used to,
  which moves items past ``t_auto`` into suggestions before any rate shifts.

The level mix is scored with the population stability index, the usual measure for
"did this distribution move": ``PSI = Σ (recent − baseline) × ln(recent / baseline)``
over shares. Conventional reading, which is a rule of thumb and not a result: below
0.1 nothing moved, 0.1 to 0.25 is worth a look, above 0.25 is a real shift.
"""

import math
from collections.abc import Mapping
from dataclasses import dataclass
from datetime import datetime, timedelta
from typing import Any

from smartfinance_ai.quality.report import OperatingReport

PSI_MODERATE = 0.1
PSI_MAJOR = 0.25

# Windows are compared on at least this many items each. PSI over five levels on a
# handful of items reports the sampling noise as drift.
MIN_ITEMS = 500

# A level can legitimately be absent from one window: retrieval turned off, or the LLM
# out of budget all week. That is drift worth seeing, so an absent share is floored
# rather than dropped, which keeps the logarithm finite. Floored shares no longer sum
# to 1; PSI does not require them to.
_MIN_SHARE = 1e-4


def population_stability_index(baseline: Mapping[str, float], recent: Mapping[str, float]) -> float:
    """PSI over two share distributions, 0.0 when they are identical."""
    total = 0.0
    for key in set(baseline) | set(recent):
        b = max(baseline.get(key, 0.0), _MIN_SHARE)
        r = max(recent.get(key, 0.0), _MIN_SHARE)
        total += (r - b) * math.log(r / b)
    return total


@dataclass(frozen=True, slots=True)
class Shift:
    name: str
    baseline: float
    recent: float

    @property
    def delta(self) -> float:
        return self.recent - self.baseline


@dataclass(frozen=True, slots=True)
class DriftReport:
    baseline: OperatingReport
    recent: OperatingReport
    comparable: bool  # both windows hold at least min_items
    level_mix_psi: float
    rates: tuple[Shift, ...]
    confidence: tuple[Shift, ...]  # per level, only levels shown in both windows

    def to_dict(self) -> dict[str, Any]:
        return {
            "comparable": self.comparable,
            "level_mix_psi": self.level_mix_psi,
            "baseline": self.baseline.to_dict(),
            "recent": self.recent.to_dict(),
            "rates": [
                {"name": s.name, "baseline": s.baseline, "recent": s.recent, "delta": s.delta}
                for s in self.rates
            ],
            "confidence": [
                {"level": s.name, "baseline": s.baseline, "recent": s.recent, "delta": s.delta}
                for s in self.confidence
            ],
        }

    def to_markdown(self) -> str:
        head = (
            f"baseline {self.baseline.since.isoformat()} .. {self.baseline.until.isoformat()}"
            f" ({self.baseline.n} items)\n"
            f"recent   {self.recent.since.isoformat()} .. {self.recent.until.isoformat()}"
            f" ({self.recent.n} items)"
        )
        if not self.comparable:
            return f"{head}\n\ntoo few items to compare the windows"
        verdict = (
            "major shift"
            if self.level_mix_psi > PSI_MAJOR
            else "worth a look"
            if self.level_mix_psi > PSI_MODERATE
            else "stable"
        )
        return "\n".join(
            [
                head,
                "",
                f"level mix PSI: {self.level_mix_psi:.3f} ({verdict})",
                "",
                "| rate | baseline | recent | change |",
                "|---|---|---|---|",
                *(
                    f"| {s.name} | {s.baseline:.1%} | {s.recent:.1%} | {s.delta:+.1%} |"
                    for s in self.rates
                ),
                "",
                "| level | mean confidence was | is | change |",
                "|---|---|---|---|",
                *(
                    f"| {s.name} | {s.baseline:.3f} | {s.recent:.3f} | {s.delta:+.3f} |"
                    for s in self.confidence
                ),
            ]
        )


@dataclass(frozen=True, slots=True)
class DriftLimits:
    """What counts as too much movement. All off by default, like ``report.Targets``.

    Increases only: the LLM level answering less, or fewer items left uncategorized,
    needs no alert.
    """

    max_psi: float | None = None
    max_llm_share_increase: float | None = None
    max_uncategorized_increase: float | None = None

    def failures(self, report: DriftReport) -> list[str]:
        if not report.comparable:
            return []
        shifts = {s.name: s.delta for s in report.rates}
        checks = [
            ("level_mix_psi", report.level_mix_psi, self.max_psi),
            ("llm_share increase", shifts["llm_share"], self.max_llm_share_increase),
            (
                "uncategorized_rate increase",
                shifts["uncategorized_rate"],
                self.max_uncategorized_increase,
            ),
        ]
        return [
            f"{name} {value:.3f} vs limit {limit:.3f}"
            for name, value, limit in checks
            if limit is not None and value > limit
        ]


def _shares(report: OperatingReport) -> dict[str, float]:
    return {stats.level: stats.share for stats in report.by_level}


def compute_drift(
    baseline: OperatingReport, recent: OperatingReport, *, min_items: int = MIN_ITEMS
) -> DriftReport:
    comparable = baseline.n >= min_items and recent.n >= min_items
    rates = tuple(
        Shift(name, getattr(baseline, name), getattr(recent, name))
        for name in ("llm_share", "auto_rate", "suggest_rate", "uncategorized_rate")
    )
    was = {s.level: s for s in baseline.by_level}
    confidence = tuple(
        Shift(stats.level, before.mean_confidence, stats.mean_confidence)
        for stats in recent.by_level
        # Both windows need something shown, or one side has no mean to compare.
        if (before := was.get(stats.level)) is not None and before.shown and stats.shown
    )
    return DriftReport(
        baseline=baseline,
        recent=recent,
        comparable=comparable,
        level_mix_psi=population_stability_index(_shares(baseline), _shares(recent)),
        rates=rates,
        confidence=confidence,
    )


def windows(until: datetime, days: int, baseline_days: int) -> tuple[datetime, datetime]:
    """``(baseline_since, split)`` for two back-to-back windows ending at ``until``.

    The baseline sits immediately before the recent window rather than spanning all 30
    days, so two equal windows compare like with like. Seven against seven is the
    default because it keeps the weekday mix: one day against four weeks would report
    every Saturday as drift.
    """
    return until - timedelta(days=days + baseline_days), until - timedelta(days=days)
