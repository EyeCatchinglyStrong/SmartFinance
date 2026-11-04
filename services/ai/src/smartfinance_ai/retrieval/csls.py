"""Hubness-corrected similarity (CSLS, Conneau et al. 2018).

Cosine similarity alone cannot tell a match from noise on the E5 int8 model: unrelated
Persian sentences score 0.85-0.89 against everything, overlapping real matches
(0.88-0.95). CSLS discounts both a query close to everything and an entry close to
everything (a "hub")::

    csls(q, t) = 2 cos(q, t) - mean cos(q, its nearest entries) - mean cos(t, its nearest)

A score around 0 means the entry is no closer than the query's usual neighbourhood.
"""

import numpy as np
import numpy.typing as npt

from smartfinance_ai.retrieval.embedding import Vectors

_NEIGHBOURS = 10


class CslsScorer:
    def __init__(self, vectors: Vectors) -> None:
        self._vectors = vectors
        similarity = (vectors @ vectors.T).astype(np.float64)
        if len(vectors) > 1:
            np.fill_diagonal(similarity, -1.0)
            k = min(_NEIGHBOURS, len(vectors) - 1)
            self._hubness = np.partition(similarity, -k, axis=1)[:, -k:].mean(axis=1)
        else:
            self._hubness = np.zeros(len(vectors), dtype=np.float64)

    def scores(self, query: Vectors) -> npt.NDArray[np.float64]:
        """One score per entry for a single query row."""
        similarity = (self._vectors @ query[0]).astype(np.float64)
        k = min(_NEIGHBOURS, len(similarity))
        result: npt.NDArray[np.float64] = (
            2 * similarity - np.partition(similarity, -k)[-k:].mean() - self._hubness
        )
        return result
