"""Connection pool and schema migrations.

Migrations are plain SQL files in ``migrations/``, applied in name order, each exactly
once, each in its own transaction. An advisory lock lets several replicas start at
the same time. There are no down-migrations: a fix is a new file.

Two logins (FR-040, data-model §1): migrations run as the schema owner
(``SF_AI_MIGRATE_POSTGRES_DSN``, ``sf_ai``); the service runs as ``sf_ai_app``, which
may read and write rows but not change the schema. ``assert_dml_only`` is how the
service refuses to start on the wrong one.
"""

import logging
from collections.abc import Iterator
from contextlib import contextmanager
from dataclasses import dataclass
from importlib import resources
from typing import Any

import psycopg
from psycopg_pool import ConnectionPool

logger = logging.getLogger(__name__)

_MIGRATION_LOCK = 7_210_001

# Every schema the login could create objects in, except the catalogs and the per-session
# temporary schemas. has_schema_privilege is true for the owner as well as for a grantee.
_PRIVILEGES_SQL = """
SELECT current_user,
       r.rolsuper,
       r.rolcreatedb,
       r.rolcreaterole,
       has_database_privilege(current_database(), 'CREATE'),
       ARRAY(
           SELECT n.nspname::text
           FROM pg_namespace n
           WHERE n.nspname NOT LIKE 'pg\\_%'
             AND n.nspname <> 'information_schema'
             AND has_schema_privilege(n.oid, 'CREATE')
           ORDER BY n.nspname
       )
FROM pg_roles r
WHERE r.rolname = current_user
"""


class RuntimeRoleError(RuntimeError):
    """The service's login can change the schema. Startup stops here."""


@dataclass(frozen=True, slots=True)
class RolePrivileges:
    role: str
    superuser: bool
    create_db: bool
    create_role: bool
    create_on_database: bool
    schemas_with_create: tuple[str, ...]

    def ddl_reasons(self) -> list[str]:
        """Each way this login could run DDL. Empty means DML only."""
        reasons: list[str] = []
        if self.superuser:
            reasons.append("superuser")
        if self.create_db:
            reasons.append("CREATEDB")
        if self.create_role:
            reasons.append("CREATEROLE")
        if self.create_on_database:
            reasons.append("CREATE on the database")
        reasons += [f"CREATE on schema {name}" for name in self.schemas_with_create]
        return reasons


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


def read_privileges(database: Database) -> RolePrivileges:
    with database.connection() as conn:
        row = conn.execute(_PRIVILEGES_SQL).fetchone()
    if row is None:
        raise RuntimeRoleError("could not read the privileges of the current login")
    role, superuser, create_db, create_role, create_on_db, schemas = row
    return RolePrivileges(
        role=str(role),
        superuser=bool(superuser),
        create_db=bool(create_db),
        create_role=bool(create_role),
        create_on_database=bool(create_on_db),
        schemas_with_create=tuple(str(s) for s in schemas or ()),
    )


def assert_dml_only(database: Database) -> None:
    """Refuse a runtime login that could change the schema (FR-040, rubric #58)."""
    privileges = read_privileges(database)
    reasons = privileges.ddl_reasons()
    if reasons:
        raise RuntimeRoleError(
            f"the runtime login {privileges.role!r} can run DDL ({', '.join(reasons)}). "
            "Point SF_AI_POSTGRES_DSN at the DML-only role (sf_ai_app) and run migrations "
            "with SF_AI_MIGRATE_POSTGRES_DSN (owner role sf_ai). For a throwaway database "
            "with one login, set SF_AI_REQUIRE_DML_ONLY_ROLE=false."
        )
    logger.info("runtime database login is DML only", extra={"role": privileges.role})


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
