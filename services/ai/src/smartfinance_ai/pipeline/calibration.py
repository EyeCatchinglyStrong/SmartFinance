"""Confidence calibration.

Levels report raw scores (an LLM's self-reported confidence, a similarity score).
The cascade compares them to one threshold, which only works if a score of 0.9
means "right about 90% of the time" at every level. A calibrator maps raw scores
to that scale.

Isotonic regression fitted on the eval set produces a monotone piecewise-linear
map, which ``PiecewiseLinearCalibrator`` represents. Until the first fit, each
level uses a conservative prior that keeps uncalibrated scores from auto-accepting
too easily.
"""

from bisect import bisect_right
from collections.abc import Sequence
from typing import Protocol


class Calibrator(Protocol):
    def __call__(self, raw: float) -> float: ...


class PiecewiseLinearCalibrator:
    def __init__(self, points: Sequence[tuple[float, float]]) -> None:
        if len(points) < 2:
            raise ValueError("need at least two points")
        xs = [x for x, _ in points]
        ys = [y for _, y in points]
        if xs != sorted(xs) or len(set(xs)) != len(xs):
            raise ValueError("x values must be strictly increasing")
        if ys != sorted(ys):
            raise ValueError("calibration must be monotone (non-decreasing)")
        if not all(0.0 <= v <= 1.0 for v in xs + ys):
            raise ValueError("points must lie in [0, 1]")
        self._xs = xs
        self._ys = ys

    def __call__(self, raw: float) -> float:
        raw = min(max(raw, 0.0), 1.0)
        xs, ys = self._xs, self._ys
        if raw <= xs[0]:
            return ys[0]
        if raw >= xs[-1]:
            return ys[-1]
        i = bisect_right(xs, raw) - 1
        x0, x1, y0, y1 = xs[i], xs[i + 1], ys[i], ys[i + 1]
        return y0 + (y1 - y0) * (raw - x0) / (x1 - x0)


# LLMs are over-confident. Until fitted on eval data, a self-reported 1.0 maps to
# 0.92 (barely above the default t_auto) and 0.8 to 0.70 (a suggestion).
LLM_PRIOR = PiecewiseLinearCalibrator(((0.0, 0.0), (0.5, 0.35), (0.8, 0.70), (1.0, 0.92)))

# Retrieval scores are ``similarity × neighbour agreement`` from an E5 model, whose
# cosine similarities sit in a narrow high band: unrelated short merchant texts
# still score ~0.75-0.80, true variants of one merchant ~0.90 and above. The prior
# gives nothing below 0.80, suggests from ~0.86, and auto-accepts only near
# duplicates that their neighbours agree on. Refit on labeled data before relying
# on it.
RETRIEVAL_PRIOR = PiecewiseLinearCalibrator(
    ((0.0, 0.0), (0.80, 0.0), (0.86, 0.55), (0.92, 0.80), (0.97, 0.92), (1.0, 0.95))
)
