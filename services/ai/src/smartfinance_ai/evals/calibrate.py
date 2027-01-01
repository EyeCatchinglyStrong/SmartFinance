"""Fit per-level calibrators on a labeled dataset (ADR-0005).

Each level answers on its own, without the cascade stopping early, so a level is
judged on everything it would be asked rather than only on what earlier levels
left over. Levels that report no raw score (exact lookups) have nothing to fit.

Fit on a split the eval gates do not read, or the eval numbers stop meaning anything.
"""

from collections import defaultdict
from collections.abc import Sequence

from smartfinance_ai.evals.dataset import EvalCase
from smartfinance_ai.pipeline import Cascade
from smartfinance_ai.pipeline.calibration import (
    CalibrationError,
    PiecewiseLinearCalibrator,
    fit_isotonic,
)

MIN_SAMPLES = 30


async def fit_levels(
    cascade: Cascade,
    cases: Sequence[EvalCase],
    *,
    batch_size: int = 50,
    min_samples: int = MIN_SAMPLES,
) -> dict[str, PiecewiseLinearCalibrator]:
    expected = {case.item.item_id: case.expected for case in cases}
    samples: dict[str, list[tuple[float, bool]]] = defaultdict(list)
    prepared = [item for case in cases if (item := cascade.prepare(case.item)) is not None]

    for level in cascade.levels:
        for start in range(0, len(prepared), batch_size):
            answers = await level.classify(prepared[start : start + batch_size])
            for item_id, candidate in answers.items():
                if candidate.raw_score is not None:
                    right = candidate.category_id == expected[item_id]
                    samples[level.level].append((candidate.raw_score, right))

    too_few = {level: len(rows) for level, rows in samples.items() if len(rows) < min_samples}
    if too_few:
        raise CalibrationError(f"need {min_samples} samples per level, got {too_few}")
    return {level: fit_isotonic(rows) for level, rows in samples.items()}
