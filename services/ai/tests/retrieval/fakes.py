"""Deterministic stand-ins for the embedding model."""

import hashlib
from collections.abc import Mapping, Sequence

import numpy as np

from smartfinance_ai.retrieval import Vectors
from smartfinance_ai.retrieval.embedding import normalize_rows


class TrigramEmbedder:
    """Hashed character trigrams: texts sharing substrings get similar vectors.

    Crude, but it behaves like a real model where tests need it (spelling variants
    of a name land close together) and needs no model files.
    """

    def __init__(self, dim: int = 256, fixed: Mapping[str, Sequence[float]] | None = None) -> None:
        self._dim = dim
        self._fixed = dict(fixed or {})
        self.calls: list[list[str]] = []

    @property
    def model_id(self) -> str:
        return "fake/trigram@0"

    @property
    def dim(self) -> int:
        return self._dim

    def embed(self, texts: Sequence[str]) -> Vectors:
        self.calls.append(list(texts))
        rows = np.zeros((len(texts), self._dim), dtype=np.float32)
        for row, text in zip(rows, texts, strict=True):
            if text in self._fixed:
                row[: len(self._fixed[text])] = self._fixed[text]
                continue
            padded = f"  {text.casefold()} "
            for i in range(len(padded) - 2):
                digest = hashlib.blake2b(padded[i : i + 3].encode(), digest_size=4).digest()
                row[int.from_bytes(digest) % self._dim] += 1.0
        return normalize_rows(rows)


def unit(*components: float) -> list[float]:
    """A unit vector from its leading components."""
    norm = float(np.linalg.norm(components))
    return [c / norm for c in components]
