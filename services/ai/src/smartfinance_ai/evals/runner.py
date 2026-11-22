"""Run the production cascade over a dataset."""

import time
from collections.abc import Sequence

from smartfinance_ai.evals.dataset import EvalCase
from smartfinance_ai.evals.metrics import EvalReport, compute_report
from smartfinance_ai.pipeline import Cascade, Prediction


async def run_eval(
    cascade: Cascade, cases: Sequence[EvalCase], *, batch_size: int = 50
) -> EvalReport:
    """Classify every case in request-sized batches and score the result.

    Batches run in dataset order. The cache level therefore learns from earlier
    batches exactly as it would from earlier requests in production.
    """
    predictions: list[Prediction] = []
    batch_ms: list[float] = []
    for start in range(0, len(cases), batch_size):
        batch = cases[start : start + batch_size]
        started = time.perf_counter()
        predictions.extend(await cascade.classify([c.item for c in batch]))
        batch_ms.append((time.perf_counter() - started) * 1000)
    return compute_report(cases, predictions, batch_ms)
