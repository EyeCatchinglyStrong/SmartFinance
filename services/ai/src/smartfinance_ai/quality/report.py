"""What the service actually answered, from the call log (architecture §9.1).

The eval harness scores the cascade on labeled data. This scores it on production
traffic instead, which is the only place the real level mix shows up: a dataset
cannot say how often the LLM gets reached once the cache has warmed up on real
merchants.

The call log carries no ground truth, so there is no accuracy here, and there
cannot be: only the rates that need no labels. Names match ``evals.metrics``
where they mean the same thing, so an eval number and a production number can be
read side by side.

Over every item in the window:

- ``llm_share``   share answered by the LLM level. FS target < 10%. The eval number
  is an upper bound measured on a dataset; this one is what actually happened.
- ``auto_rate``   share auto-accepted, so shown without the user confirming.
- ``suggest_rate``        share shown as a suggestion to confirm.
- ``uncategorized_rate``  share shown with no category at all.

Per level, ``mean_confidence`` covers the items that level answered and that were
shown. Uncategorized items are left out: their confidence belongs to a candidate
that lost, and the level recorded for them is ``none``, so averaging them in would
describe the discards rather than the answers.
"""

from collections import defaultdict
from collections.abc import Sequence
from dataclasses import dataclass
from datetime import datetime
from typing import Any

from smartfinance_ai.pipeline.call_log import Tally
from smartfinance_ai.pipeline.types import Decision, Level


@dataclass(frozen=True, slots=True)
class LevelStats:
    level: str
    items: int
    share: float
    shown: int  # items of this level that reached the user, so had a confidence worth a mean
    mean_confidence: float  # over ``shown``; meaningless when that is 0


@dataclass(frozen=True, slots=True)
class OperatingReport:
    since: datetime
    until: datetime
    n: int
    llm_share: float
    auto_rate: float
    suggest_rate: float
    uncategorized_rate: float
    by_level: tuple[LevelStats, ...]  # most used level first

    def to_dict(self) -> dict[str, Any]:
        return {
            "since": self.since.isoformat(),
            "until": self.until.isoformat(),
            "n": self.n,
            "llm_share": self.llm_share,
            "auto_rate": self.auto_rate,
            "suggest_rate": self.suggest_rate,
            "uncategorized_rate": self.uncategorized_rate,
            "by_level": [
                {
                    "level": s.level,
                    "items": s.items,
                    "share": s.share,
                    "shown": s.shown,
                    "mean_confidence": s.mean_confidence if s.shown else None,
                }
                for s in self.by_level
            ],
        }

    def to_markdown(self) -> str:
        window = f"{self.since.isoformat()} .. {self.until.isoformat()}"
        if self.n == 0:
            return f"no classification calls logged in {window}"
        return "\n".join(
            [
                "| metric | value |",
                "|---|---|",
                f"| window | {window} |",
                f"| items | {self.n} |",
                f"| LLM share | {self.llm_share:.1%} |",
                f"| auto-accept rate | {self.auto_rate:.1%} |",
                f"| suggest rate | {self.suggest_rate:.1%} |",
                f"| uncategorized | {self.uncategorized_rate:.1%} |",
                "",
                "| level | items | share | mean confidence |",
                "|---|---|---|---|",
                *(
                    f"| {s.level} | {s.items} | {s.share:.1%} | "
                    # Nothing shown means no confidence to average, not a confidence of 0.
                    f"{f'{s.mean_confidence:.3f}' if s.shown else '-'} |"
                    for s in self.by_level
                ),
            ]
        )


@dataclass(frozen=True, slots=True)
class Targets:
    """Operating limits to alert on, the counterpart of ``evals.metrics.Gates``.

    All are off by default: what is acceptable depends on the deployment, and a
    number invented here would alert on nothing or on everything.
    """

    max_llm_share: float | None = None
    max_uncategorized_rate: float | None = None
    min_accuracy: float | None = None

    def failures(self, report: OperatingReport, accuracy: float | None = None) -> list[str]:
        """``accuracy`` comes from feedback, not from the call log. None: not measured."""
        checks = [
            ("llm_share", report.llm_share, self.max_llm_share),
            ("uncategorized_rate", report.uncategorized_rate, self.max_uncategorized_rate),
        ]
        failed = [
            (name, value, target)
            for name, value, target in checks
            if target is not None and value > target
        ]
        if self.min_accuracy is not None and accuracy is not None and accuracy < self.min_accuracy:
            failed.append(("accuracy", accuracy, self.min_accuracy))
        return [f"{name} {value:.3f} vs target {target:.3f}" for name, value, target in failed]


def compute_operating_report(
    tallies: Sequence[Tally], since: datetime, until: datetime
) -> OperatingReport:
    """Rates over one window. An empty window reports zero items and zero rates."""
    if until <= since:
        raise ValueError("until must be after since")

    n = sum(t.items for t in tallies)
    if n == 0:
        return OperatingReport(since, until, 0, 0.0, 0.0, 0.0, 0.0, ())

    by_decision: defaultdict[str, int] = defaultdict(int)
    level_items: defaultdict[str, int] = defaultdict(int)
    # Shown answers only, so the mean describes what a user saw.
    shown_items: defaultdict[str, int] = defaultdict(int)
    shown_confidence: defaultdict[str, float] = defaultdict(float)
    for tally in tallies:
        by_decision[tally.decision] += tally.items
        level_items[tally.level] += tally.items
        if tally.decision != Decision.UNCATEGORIZED:
            shown_items[tally.level] += tally.items
            shown_confidence[tally.level] += tally.confidence_sum

    by_level = tuple(
        LevelStats(
            level=level,
            items=items,
            share=items / n,
            shown=shown_items[level],
            mean_confidence=(
                shown_confidence[level] / shown_items[level] if shown_items[level] else 0.0
            ),
        )
        for level, items in sorted(level_items.items(), key=lambda kv: (-kv[1], kv[0]))
    )
    return OperatingReport(
        since=since,
        until=until,
        n=n,
        llm_share=level_items[Level.LLM] / n,
        auto_rate=by_decision[Decision.AUTO_ACCEPT] / n,
        suggest_rate=by_decision[Decision.SUGGEST] / n,
        uncategorized_rate=by_decision[Decision.UNCATEGORIZED] / n,
        by_level=by_level,
    )
