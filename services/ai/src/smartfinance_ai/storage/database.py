"""Connection pool and schema migrations.

Migrations are plain SQL files in ``migrations/``, applied in name order, each exactly
once, each in its own transaction. An advisory lock lets several replicas start at
the same time. There are no down-migrations: a fix is a new file.
"""

import logging
from collections.abc import Iterator
from contextlib import contextmanager
from importlib import resources
from typing import Any

import psycopg
from psycopg_pool import ConnectionPool

logger = logging.getLogger(__name__)

_MIGRATION_LOCK = 7_210_001


class Database:
    def __init__(self, dsn: str, *, min_size: int = 1, max_size: int = 8) -> None:
        self._pool: ConnectionPool[psycopg.Connection[Any]] = ConnectionPool(
            dsn, min_size=min_size, max_size=max_size, open=False
        )

    def open(self, timeout_s: float = 10.0) -> None:
        self._pool.open(wait=True, timeout=timeout_s)

    def close(self) -> None:
        self._pool.close()

    @contextmanager
    def connection(self) -> Iterator[psycopg.Connection[Any]]:
        """Commits on success and rolls back on an exception."""
        with self._pool.connection() as conn:
            yield conn


def migrate(database: Database) -> list[str]:
    """Apply pending migrations. Returns the names applied."""
    applied: list[str] = []
    with database.connection() as conn:
        conn.execute("SELECT pg_advisory_xact_lock(%s)", (_MIGRATION_LOCK,))
        if conn.execute("SELECT 1 FROM pg_namespace WHERE nspname = 'ai'").fetchone() is None:
            conn.execute("CREATE SCHEMA ai")
        conn.execute(
            """CREATE TABLE IF NOT EXISTS ai.schema_migrations (
                   name text PRIMARY KEY,
                   applied_at timestamptz NOT NULL DEFAULT now()
               )"""
        )
        done = {row[0] for row in conn.execute("SELECT name FROM ai.schema_migrations")}
        folder = resources.files("smartfinance_ai.storage") / "migrations"
        for path in sorted(folder.iterdir(), key=lambda p: p.name):
            if path.name in done or not path.name.endswith(".sql"):
                continue
            # A trusted file from this package, and it needs the multi-statement protocol.
            conn.execute(path.read_text(encoding="utf-8"))
            conn.execute("INSERT INTO ai.schema_migrations (name) VALUES (%s)", (path.name,))
            applied.append(path.name)
    if applied:
        logger.info("migrations applied", extra={"migrations": applied})
    return applied
