"""Cascade level L4: nearest labeled merchants by embedding (ADR-0005).

The dictionary only answers merchant keys it has seen exactly. Retrieval answers
spellings and variants it has not: "فروشگاههای زنجیره ای رفاه" lands next to
"رفاه", "شارژ ایرانسل" next to "ایرانسل". It is the cheap level that keeps the long
tail away from the LLM.

Scoring, per item:

1. Embed the redacted, normalized merchant text and take the ``k`` most similar
   index entries. Entries whose category contradicts the money direction are
   dropped first, so a credit never inherits an expense category.
2. Weight each neighbour by ``exp((sim - best_sim) / temperature)``. Neighbours far
   below the best one barely count; ties share the vote.
3. The winning category has the largest total weight; ``agreement`` is its share.
4. ``confidence = calibrator(best similarity of that category) × agreement``. The
   calibrator handles the similarity scale: cosine similarities of E5 models sit
   in a narrow high band (unrelated short texts still score ~0.8), so the prior
   maps that band, not [0, 1], onto confidence. Agreement is already a share, so
   it multiplies afterwards: a close match its neighbours contradict scores lower
   than one they confirm.

Batches are embedded in one model call, in a worker thread so inference does not
block the event loop.
"""

import asyncio
import math
from collections.abc import Mapping, Sequence

from smartfinance_ai.knowledge import Taxonomy
from smartfinance_ai.pipeline.calibration import RETRIEVAL_PRIOR, Calibrator
from smartfinance_ai.pipeline.cascade import ALLOWED_KINDS
from smartfinance_ai.pipeline.types import Alternative, Candidate, Level, PreparedItem
from smartfinance_ai.retrieval import Embedder, Neighbour, VectorIndex, embedding_text

MAX_ALTERNATIVES = 3


class RetrievalLevel:
    def __init__(
        self,
        embedder: Embedder,
        index: VectorIndex,
        taxonomy: Taxonomy,
        *,
        k: int = 5,
        temperature: float = 0.01,
        calibrator: Calibrator = RETRIEVAL_PRIOR,
    ) -> None:
        if k < 1:
            raise ValueError("k must be at least 1")
        if temperature <= 0.0:
            raise ValueError("temperature must be positive")
        self._embedder = embedder
        self._index = index
        self._taxonomy = taxonomy
        self._k = k
        self._temperature = temperature
        self._calibrator = calibrator

    @property
    def level(self) -> Level:
        return Level.RETRIEVAL

    @property
    def model_id(self) -> str:
        return self._embedder.model_id

    async def classify(self, items: Sequence[PreparedItem]) -> Mapping[str, Candidate]:
        todo = [item for item in items if item.merchant_key]
        if not todo or len(self._index) == 0:
            return {}
        texts = list(dict.fromkeys(embedding_text(item.merchant_text) for item in todo))
        vectors = await asyncio.to_thread(self._embedder.embed, texts)
        # Extra neighbours so k remain after the direction filter.
        found = dict(zip(texts, self._index.search(vectors, self._k * 2), strict=True))

        answers: dict[str, Candidate] = {}
        for item in todo:
            neighbours = self._fitting(item, found[embedding_text(item.merchant_text)])
            candidate = self._score(neighbours[: self._k])
            if candidate is not None:
                answers[item.item_id] = candidate
        return answers

    def _fitting(
        self, item: PreparedItem, neighbours: Sequence[Neighbour]
    ) -> list[tuple[str, float]]:
        """``(current category id, similarity)`` of neighbours that fit the direction."""
        allowed = ALLOWED_KINDS[item.item.direction]
        fitting: list[tuple[str, float]] = []
        for n in neighbours:
            category_id = self._taxonomy.resolve(n.entry.category_id)
            if category_id is not None and self._taxonomy.get(category_id).kind in allowed:
                fitting.append((category_id, n.similarity))
        return fitting

    def _score(self, neighbours: Sequence[tuple[str, float]]) -> Candidate | None:
        if not neighbours:
            return None
        top = neighbours[0][1]
        weight: dict[str, float] = {}
        best_sim: dict[str, float] = {}
        for cid, sim in neighbours:
            weight[cid] = weight.get(cid, 0.0) + math.exp((sim - top) / self._temperature)
            best_sim[cid] = max(best_sim.get(cid, -1.0), sim)
        total = sum(weight.values())
        ranked = sorted(weight, key=lambda c: weight[c], reverse=True)
        scores = {c: self._calibrator(best_sim[c]) * weight[c] / total for c in ranked}
        winner = ranked[0]
        return Candidate(
            category_id=winner,
            confidence=scores[winner],
            level=Level.RETRIEVAL,
            model_id=self._embedder.model_id,
            alternatives=tuple(Alternative(c, scores[c]) for c in ranked[1 : MAX_ALTERNATIVES + 1]),
        )
