"""Unit tests for migrate() schema-existence check under non-superuser roles (#853)."""

from collections.abc import Iterator
from contextlib import contextmanager
from typing import Any, cast

from smartfinance_ai.storage.database import Database, migrate


class _FakeCursor:
    def __init__(self, rows: list[tuple[Any, ...]]) -> None:
        self._rows = rows

    def fetchone(self) -> tuple[Any, ...] | None:
        return self._rows[0] if self._rows else None

    def __iter__(self) -> Iterator[tuple[Any, ...]]:
        return iter(self._rows)


class _FakeConn:
    def __init__(self, *, schema_exists: bool) -> None:
        self.schema_exists = schema_exists
        self.executed: list[str] = []

    def execute(self, sql: str, params: Any = None) -> _FakeCursor:
        del params
        self.executed.append(sql)
        if "pg_namespace" in sql:
            return _FakeCursor([(1,)] if self.schema_exists else [])
        if "SELECT name FROM ai.schema_migrations" in sql:
            # Pretend all real migrations are already applied so we only test schema bootstrap.
            from importlib import resources

            folder = resources.files("smartfinance_ai.storage") / "migrations"
            names = [(p.name,) for p in folder.iterdir() if p.name.endswith(".sql")]
            return _FakeCursor(names)
        return _FakeCursor([])


class _FakeDatabase:
    def __init__(self, conn: _FakeConn) -> None:
        self._conn = conn

    @contextmanager
    def connection(self) -> Iterator[_FakeConn]:
        yield self._conn


def test_migrate_skips_create_schema_when_ai_namespace_exists() -> None:
    conn = _FakeConn(schema_exists=True)
    migrate(cast(Database, _FakeDatabase(conn)))

    assert any("pg_namespace" in sql for sql in conn.executed)
    assert not any("CREATE SCHEMA" in sql.upper() for sql in conn.executed)


def test_migrate_creates_schema_when_ai_namespace_missing() -> None:
    conn = _FakeConn(schema_exists=False)
    migrate(cast(Database, _FakeDatabase(conn)))

    assert any("pg_namespace" in sql for sql in conn.executed)
    assert any("CREATE SCHEMA" in sql.upper() for sql in conn.executed)
