"""The DML-only check against real roles (003 T032, FR-040).

Builds the two logins the way ``scripts/db/bootstrap.sql`` does: an owner that holds the
``ai`` schema, and an app role with DML on its tables and nothing else.
"""

import uuid
from collections.abc import Iterator
from datetime import timedelta

import psycopg
import pytest
from psycopg.conninfo import make_conninfo

from smartfinance_ai.knowledge import load_taxonomy
from smartfinance_ai.storage import Database, RuntimeRoleError, assert_dml_only, open_storage
from smartfinance_ai.storage.database import read_privileges
from tests.induction.store_contract import NOW, skeleton

pytestmark = pytest.mark.integration


@pytest.fixture
def app_dsn(database: Database, postgres_dsn: str) -> Iterator[str]:
    """A login with DML on the ai schema only, dropped afterwards."""
    role = f"sf_ai_app_{uuid.uuid4().hex[:8]}"
    password = uuid.uuid4().hex
    with database.connection() as conn:
        conn.execute(f"CREATE ROLE \"{role}\" LOGIN PASSWORD '{password}'")
        conn.execute(f'GRANT CONNECT ON DATABASE "{conn.info.dbname}" TO "{role}"')
        conn.execute(f'GRANT USAGE ON SCHEMA ai TO "{role}"')
        conn.execute(f'GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA ai TO "{role}"')
        conn.execute(f'GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA ai TO "{role}"')
    yield make_conninfo(
        postgres_dsn, user=role, password=password, options="-c search_path=ai,public"
    )
    with database.connection() as conn:
        conn.execute(f'DROP OWNED BY "{role}"')
        conn.execute(f'DROP ROLE "{role}"')


def test_the_owner_login_is_refused(database: Database) -> None:
    with pytest.raises(RuntimeRoleError) as exc:
        assert_dml_only(database)

    assert "superuser" in str(exc.value) or "CREATE on schema ai" in str(exc.value)


def test_the_app_login_reads_as_dml_only(app_dsn: str) -> None:
    app = Database(app_dsn)
    app.open()
    try:
        privileges = read_privileges(app)
        assert privileges.ddl_reasons() == [], privileges
        assert_dml_only(app)
    finally:
        app.close()


def test_the_service_opens_storage_on_the_app_login(app_dsn: str) -> None:
    storage = open_storage(app_dsn, load_taxonomy(1), require_dml_only=True)
    try:
        storage.dictionary.seed()  # DML works
        # Here it also takes row locks, which need UPDATE on top of SELECT.
        assert storage.skeletons.submit([skeleton(1)]) == 1
        assert storage.skeletons.purge_before(NOW + timedelta(days=1)) == 1
    finally:
        storage.close()


def test_the_app_login_really_cannot_create_tables(app_dsn: str) -> None:
    with psycopg.connect(app_dsn) as conn, pytest.raises(psycopg.errors.InsufficientPrivilege):
        conn.execute("CREATE TABLE ai.should_not_exist (id int)")
