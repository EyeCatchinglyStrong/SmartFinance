"""Prediction cache shared across replicas, on Redis.

Short socket timeouts and no retries: the cache is an optimization, so when Redis is
slow or down the cascade treats it as a miss and carries on (QA-6). What's stored is
the answer and its provenance, keyed by merchant key; nothing about who asked.
"""

import json
import logging
from collections.abc import Mapping, Sequence
from dataclasses import asdict

import redis

from smartfinance_ai.pipeline.types import Alternative, Candidate, Level

logger = logging.getLogger(__name__)

_PREFIX = "sf:ai:prediction:"


def _encode(candidate: Candidate) -> str:
    return json.dumps(asdict(candidate), ensure_ascii=False)


def _decode(raw: str | bytes) -> Candidate | None:
    try:
        data = json.loads(raw)
        return Candidate(
            category_id=data["category_id"],
            confidence=data["confidence"],
            level=Level(data["level"]),
            model_id=data["model_id"],
            prompt_version=data["prompt_version"],
            alternatives=tuple(Alternative(**a) for a in data["alternatives"]),
            raw_score=data.get("raw_score"),
            final=data.get("final", False),
        )
    except (KeyError, TypeError, ValueError):
        return None  # written by an incompatible version: a miss, not an error


class RedisPredictionCache:
    def __init__(self, url: str, ttl_s: int, *, timeout_s: float = 0.2) -> None:
        self._ttl_s = ttl_s
        self._client = redis.Redis.from_url(
            url, socket_timeout=timeout_s, socket_connect_timeout=timeout_s
        )

    def get_many(self, keys: Sequence[str]) -> Mapping[str, Candidate]:
        if not keys:
            return {}
        try:
            values = self._client.mget([_PREFIX + key for key in keys])
        except redis.RedisError as exc:
            logger.warning("prediction cache unavailable", extra={"error": type(exc).__name__})
            return {}
        found: dict[str, Candidate] = {}
        for key, raw in zip(keys, values, strict=True):
            candidate = _decode(raw) if raw is not None else None
            if candidate is not None:
                found[key] = candidate
        return found

    def put_many(self, entries: Mapping[str, Candidate]) -> None:
        if not entries:
            return
        try:
            with self._client.pipeline(transaction=False) as pipe:
                for key, candidate in entries.items():
                    pipe.set(_PREFIX + key, _encode(candidate), ex=self._ttl_s)
                pipe.execute()
        except redis.RedisError as exc:
            logger.warning("prediction cache unavailable", extra={"error": type(exc).__name__})
