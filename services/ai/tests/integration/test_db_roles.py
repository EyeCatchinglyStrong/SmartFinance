"""The two logins of the service, made by the real ``scripts/db/bootstrap.sql`` (003 T027, T032).

An owner (``sf_ai``) that runs the migrations, and the login of the running service
(``sf_ai_app``) that may change rows in the ``ai`` schema and do nothing else (FR-040, INV-5).
"""

import re
import uuid
from collections.abc import Callable, Iterator
from datetime import timedelta
from pathlib import Path

import psycopg
import pytest
from psycopg import sql
from psycopg.conninfo import make_conninfo

from smartfinance_ai.knowledge import load_taxonomy
from smartfinance_ai.storage import (
    Database,
    RuntimeRoleError,
    assert_dml_only,
    migrate,
    open_storage,
)
from tests.induction.store_contract import NOW, skeleton

pytestmark = pytest.mark.integration

BOOTSTRAP = Path(__file__).parents[4] / "scripts/db/bootstrap.sql"
ROLES = ("sf_core", "sf_core_app", "sf_ai", "sf_ai_app")


@pytest.fixture(scope="module")
def dsn_of(postgres_dsn: str) -> Iterator[Callable[[str], str]]:
    """The DSN of each role, in a new database that is set up like a deployment.

    Roles belong to the whole server, so these get names of their own. The script would
    otherwise change the passwords of the roles that are there.
    """
    tag = uuid.uuid4().hex[:8]
    password = uuid.uuid4().hex
    name = f"sf_bootstrap_{tag}"
    script = BOOTSTRAP.read_text()
    script = re.sub(r"^\s*\\.*$", "", script, flags=re.MULTILINE)  # psql's: the default passwords
    script = re.sub(r":'\w+'", f"'{password}'", script)
    script = re.sub(r"\bsf_(core|ai)(_app)?\b", rf"sf_\1\2_{tag}", script)

    def dsn(role: str) -> str:
        return make_conninfo(postgres_dsn, dbname=name, user=f"{role}_{tag}", password=password)

    with psycopg.connect(postgres_dsn, autocommit=True) as server:
        server.execute(sql.SQL("CREATE DATABASE {}").format(sql.Identifier(name)))
        try:
            with psycopg.connect(make_conninfo(postgres_dsn, dbname=name)) as admin:
                admin.execute(script)
            with psycopg.connect(dsn("sf_core")) as core:
                core.execute("CREATE TABLE core.users (id uuid PRIMARY KEY, phone_hmac text)")
            owner = Database(dsn("sf_ai"))
            owner.open()
            try:
                migrate(owner)
            finally:
                owner.close()
            yield dsn
        finally:
            server.execute(sql.SQL("DROP DATABASE {} WITH (FORCE)").format(sql.Identifier(name)))
            for role in ROLES:
                drop = sql.SQL("DROP ROLE IF EXISTS {}")
                server.execute(drop.format(sql.Identifier(f"{role}_{tag}")))


def _check(dsn: str) -> None:
    database = Database(dsn)
    database.open()
    try:
        assert_dml_only(database)
    finally:
        database.close()


def test_the_superuser_is_refused(database: Database) -> None:
    with pytest.raises(RuntimeRoleError, match="superuser"):
        assert_dml_only(database)


def test_the_owner_is_refused(dsn_of: Callable[[str], str]) -> None:
    with pytest.raises(RuntimeRoleError, match="CREATE on schema ai"):
        _check(dsn_of("sf_ai"))


def test_the_runtime_role_is_accepted(dsn_of: Callable[[str], str]) -> None:
    _check(dsn_of("sf_ai_app"))


def test_the_service_runs_on_the_runtime_role(dsn_of: Callable[[str], str]) -> None:
    storage = open_storage(dsn_of("sf_ai_app"), load_taxonomy(1), require_dml_only=True)
    try:
        assert storage.dictionary.seed() > 0  # takes numbers from a sequence
        # Row locks need UPDATE on top of SELECT.
        assert storage.skeletons.submit([skeleton(1)]) == 1
        assert storage.skeletons.purge_before(NOW + timedelta(days=1)) == 1
    finally:
        storage.close()


def test_the_runtime_role_may_change_the_rows_of_every_table(dsn_of: Callable[[str], str]) -> None:
    """Nobody has to remember a grant in a new migration. The bootstrap's defaults give it."""
    with psycopg.connect(dsn_of("sf_ai_app")) as conn:
        refused = conn.execute(
            """SELECT c.relname, p.name
               FROM pg_class c
               CROSS JOIN unnest(ARRAY['SELECT', 'INSERT', 'UPDATE', 'DELETE']) AS p(name)
               WHERE c.relnamespace = 'ai'::regnamespace AND c.relkind = 'r'
                 AND NOT has_table_privilege(c.oid, p.name)"""
        ).fetchall()
        tables = conn.execute("SELECT count(*) FROM pg_tables WHERE schemaname = 'ai'").fetchone()

    assert refused == []
    assert tables is not None
    assert tables[0] != 0


@pytest.mark.parametrize("schema", ["ai", "core", "public"])
def test_the_runtime_role_cannot_create_a_table(dsn_of: Callable[[str], str], schema: str) -> None:
    create = sql.SQL("CREATE TABLE {} (id int)").format(sql.Identifier(schema, "nope"))
    with (
        psycopg.connect(dsn_of("sf_ai_app")) as conn,
        pytest.raises(psycopg.errors.InsufficientPrivilege),
    ):
        conn.execute(create)


@pytest.mark.parametrize("role", ["sf_ai", "sf_ai_app"])
def test_the_ai_service_cannot_read_users(dsn_of: Callable[[str], str], role: str) -> None:
    with (
        psycopg.connect(dsn_of(role)) as conn,
        pytest.raises(psycopg.errors.InsufficientPrivilege),
    ):
        conn.execute("SELECT * FROM core.users")


@pytest.mark.parametrize("role", ["sf_core", "sf_core_app"])
def test_core_cannot_read_votes(dsn_of: Callable[[str], str], role: str) -> None:
    with (
        psycopg.connect(dsn_of(role)) as conn,
        pytest.raises(psycopg.errors.InsufficientPrivilege),
    ):
        conn.execute("SELECT * FROM ai.votes")
