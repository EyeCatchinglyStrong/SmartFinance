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
    drop_all,
    migrate,
)
from smartfinance_ai.storage.postgres import (
    PgVectorIndex,
    PostgresCallLog,
    PostgresDictionary,
    PostgresLearningStore,
    PostgresOutbox,
    PostgresProcessedEvents,
    Storage,
    open_storage,
)
from smartfinance_ai.storage.redis_cache import RedisPredictionCache
from smartfinance_ai.storage.skeletons import PostgresSkeletonStore

__all__ = [
    "Database",
    "PgVectorIndex",
    "PostgresCallLog",
    "PostgresDictionary",
    "PostgresLearningStore",
    "PostgresOutbox",
    "PostgresProcessedEvents",
    "PostgresSkeletonStore",
    "RedisPredictionCache",
    "RolePrivileges",
    "RuntimeRoleError",
    "Storage",
    "assert_dml_only",
    "drop_all",
    "migrate",
    "open_storage",
]
