"""Cascade level: cross-user prediction cache.

The cache is the main cost lever (architecture §14.2). Merchant keys are shared
across users, so once any user's "SNAPP*TRIP" has been resolved by retrieval or the
LLM, every later identical merchant is answered here for free. The hit rate rises
with the number of users.

Dictionary answers are not cached: the dictionary level runs first, so a dictionary
change is visible immediately.

The cache key includes the money direction (a merchant's refund and its purchase
are different categories), the taxonomy version, and a namespace that combines a
fingerprint of the prompt and models with a value operators bump to invalidate
everything. Provenance of the original answer (model id, prompt
version) is kept on the cached candidate (INV-6).

``InMemoryPredictionCache`` is per process; ``storage.RedisPredictionCache`` shares
it across replicas. Lookups run in a worker thread so a slow cache cannot stall the
event loop.
"""

import asyncio
import threading
import time
from collections import OrderedDict
from collections.abc import Callable, Mapping, Sequence
from dataclasses import replace
from typing import Protocol

from smartfinance_ai.pipeline.types import Candidate, Level, PreparedItem


class PredictionCache(Protocol):
    def get_many(self, keys: Sequence[str]) -> Mapping[str, Candidate]: ...

    def put_many(self, entries: Mapping[str, Candidate]) -> None: ...


class InMemoryPredictionCache:
    """Bounded LRU with per-entry expiry."""

    def __init__(
        self,
        max_entries: int,
        ttl_s: float,
        clock: Callable[[], float] = time.monotonic,
    ) -> None:
        self._max_entries = max_entries
        self._ttl_s = ttl_s
        self._clock = clock
        self._data: OrderedDict[str, tuple[float, Candidate]] = OrderedDict()
        self._lock = threading.Lock()

    def __len__(self) -> int:
        return len(self._data)

    def get(self, key: str) -> Candidate | None:
        with self._lock:
            found = self._data.get(key)
            if found is None:
                return None
            expires_at, candidate = found
            if self._clock() >= expires_at:
                del self._data[key]
                return None
            self._data.move_to_end(key)
            return candidate

    def put(self, key: str, candidate: Candidate) -> None:
        with self._lock:
            self._data[key] = (self._clock() + self._ttl_s, candidate)
            self._data.move_to_end(key)
            while len(self._data) > self._max_entries:
                self._data.popitem(last=False)

    def get_many(self, keys: Sequence[str]) -> Mapping[str, Candidate]:
        found = {key: self.get(key) for key in keys}
        return {key: candidate for key, candidate in found.items() if candidate is not None}

    def put_many(self, entries: Mapping[str, Candidate]) -> None:
        for key, candidate in entries.items():
            self.put(key, candidate)


class CacheLevel:
    def __init__(self, cache: PredictionCache, *, namespace: str, taxonomy_version: int) -> None:
        self._cache = cache
        self._taxonomy_version = taxonomy_version
        self.set_namespace(namespace)

    @property
    def level(self) -> Level:
        return Level.CACHE

    def set_namespace(self, namespace: str) -> None:
        """Everything cached under the old namespace is out of reach from now on."""
        self._prefix = f"{namespace}:t{self._taxonomy_version}"

    def key_for(self, item: PreparedItem) -> str:
        return f"{self._prefix}:{item.item.direction}:{item.merchant_key}"

    async def classify(self, items: Sequence[PreparedItem]) -> Mapping[str, Candidate]:
        keyed = {item.item_id: self.key_for(item) for item in items if item.merchant_key}
        if not keyed:
            return {}
        cached = await asyncio.to_thread(self._cache.get_many, list(set(keyed.values())))
        return {
            item_id: replace(cached[key], level=Level.CACHE)
            for item_id, key in keyed.items()
            if key in cached
        }

    async def learn(self, resolved: Sequence[tuple[PreparedItem, Candidate]]) -> None:
        entries = {self.key_for(item): c for item, c in resolved if item.merchant_key}
        if entries:
            await asyncio.to_thread(self._cache.put_many, entries)
