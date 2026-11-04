"""Offline evaluation of the classification cascade (QA-5, QA-10).

The eval harness runs the production cascade (same normalization, PII gate, and
levels) over a labeled dataset, so what it measures is what serves traffic. It
reports the metrics the feasibility study commits to and can gate CI on them.

Datasets live in ``services/ai/evals/datasets`` and contain synthetic or anonymized
consented data only, never real messages (FS §12).
"""

from smartfinance_ai.evals.calibrate import fit_levels
from smartfinance_ai.evals.dataset import EvalCase, load_dataset
from smartfinance_ai.evals.metrics import EvalReport, Gates, compute_report
from smartfinance_ai.evals.runner import run_eval

__all__ = [
    "EvalCase",
    "EvalReport",
    "Gates",
    "compute_report",
    "fit_levels",
    "load_dataset",
    "run_eval",
]
