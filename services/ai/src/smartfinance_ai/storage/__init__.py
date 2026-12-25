"""Durable stores behind the in-memory protocols: Postgres (schema ``ai``) and Redis.

Everything here is synchronous and blocking; callers on the event loop go through
``asyncio.to_thread``. Unset settings keep the in-memory stores, so local runs, unit
tests, and the offline eval need no infrastructure.
"""

from smartfinance_ai.storage.database import (
    Database,
    RolePrivileges,
    RuntimeRoleError,
    assert_dml_only,
    migrate,
)
from smartfinance_ai.storage.postgres import (
    PgVectorIndex,
    PostgresCallLog,
    PostgresDictionary,
    PostgresLearningStore,
    PostgresProcessedEvents,
    PostgresSkeletonStore,
    Storage,
    open_storage,
)
from smartfinance_ai.storage.redis_cache import RedisPredictionCache

__all__ = [
    "Database",
    "PgVectorIndex",
    "PostgresCallLog",
    "PostgresDictionary",
    "PostgresLearningStore",
    "PostgresProcessedEvents",
    "PostgresSkeletonStore",
    "RedisPredictionCache",
    "RolePrivileges",
    "RuntimeRoleError",
    "Storage",
    "assert_dml_only",
    "migrate",
    "open_storage",
]
