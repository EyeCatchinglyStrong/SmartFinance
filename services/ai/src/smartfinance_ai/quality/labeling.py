"""Turn the call log into the next labeling batch.

The golden set is hand-written, so it only ever contains merchants somebody thought of.
The call log holds the ones real users actually sent, including the formats nobody
predicted, which is exactly what the eval is blind to. This builds a worklist from it.

The unit is the merchant key, not the item: the dictionary, the cache, and the
retrieval index all key on it, so one label fixes every future occurrence of that
merchant at once. The ranking follows ``call_log.REASONS`` first and frequency second,
so coverage gaps come before merchants that merely cost tokens, and a long tail of
one-offs never pushes out something seen a thousand times.

Output is the eval dataset's own JSON Lines shape with ``expected`` left empty, so
labeling means filling that one field in and appending the file to
``evals/datasets/``. ``evals.dataset.load_dataset`` refuses an empty or unknown label,
so a half-labeled file cannot quietly become an eval.

Two honest limits:

- ``occurrences`` counts rows, not people. The call log carries no contributor, by
  design, so a merchant seen fifty times may be one person's daily coffee. This is not
  the k-anonymity that ``learning.feedback`` enforces before promoting a merchant, and
  it must not be read as one.
- ``cascade_said`` is in the row to give the labeller context, and it anchors them. It
  is a separate field from ``expected`` for that reason: fill ``expected`` in from the
  merchant text, then use ``cascade_said`` to see whether the service agreed.
"""

import json
from collections.abc import Container, Iterable, Sequence
from pathlib import Path
from typing import Any

from smartfinance_ai.normalization import merchant_key
from smartfinance_ai.pipeline.call_log import REASONS, LabelCandidate


def rank(candidates: Iterable[LabelCandidate]) -> list[LabelCandidate]:
    """Most valuable label first: by reason, then by how many items it would fix."""
    return sorted(candidates, key=lambda c: (REASONS.index(c.reason), -c.occurrences))


def labeled_keys(paths: Sequence[Path]) -> set[str]:
    """Merchant keys already in a dataset, so they are not queued up again.

    Read as plain JSON Lines rather than through ``load_dataset``: this has to work on a
    queue file that is still being labeled, which no taxonomy would accept yet.
    """
    keys: set[str] = set()
    for path in paths:
        for line in path.read_text(encoding="utf-8").splitlines():
            if not line.strip():
                continue
            text = json.loads(line).get("merchant_text", "")
            if key := merchant_key(str(text)):
                keys.add(key)
    return keys


def to_row(candidate: LabelCandidate, index: int) -> dict[str, Any]:
    """One eval dataset row, ``expected`` left for a human to fill in."""
    return {
        "id": f"log{index:04d}",
        "merchant_text": candidate.merchant_text,
        "direction": candidate.direction,
        "transaction_type": candidate.transaction_type,
        "expected": "",
        "tags": ["from-log", candidate.reason],
        "occurrences": candidate.occurrences,
        "cascade_said": candidate.category_id,
        "cascade_confidence": round(candidate.mean_confidence, 3),
    }


def build_queue(
    candidates: Iterable[LabelCandidate], *, exclude: Container[str] = frozenset()
) -> list[dict[str, Any]]:
    fresh = [c for c in rank(candidates) if c.merchant_key not in exclude]
    return [to_row(candidate, i) for i, candidate in enumerate(fresh, start=1)]


def write_queue(path: Path, rows: Sequence[dict[str, Any]]) -> None:
    lines = [json.dumps(row, ensure_ascii=False) for row in rows]
    path.write_text("\n".join(lines) + "\n" if lines else "", encoding="utf-8")
