"""Fixtures for tests against real services (``make test-integration``).

Skipped unless the environment names a throwaway instance: the Postgres fixture drops
the ``ai`` schema before every test.
"""

import os
from collections.abc import Iterator

import pytest

from smartfinance_ai.knowledge import load_taxonomy
from smartfinance_ai.storage import Database, Storage, migrate, open_storage

POSTGRES_DSN = os.environ.get("SF_AI_TEST_POSTGRES_DSN", "")
REDIS_URL = os.environ.get("SF_AI_TEST_REDIS_URL", "")


@pytest.fixture(autouse=True)
def _one_login(monkeypatch: pytest.MonkeyPatch) -> None:
    """The throwaway test database has one superuser login. The DML-only check itself is
    exercised in test_db_roles.py with a real second role."""
    monkeypatch.setenv("SF_AI_REQUIRE_DML_ONLY_ROLE", "false")


@pytest.fixture(scope="session")
def postgres_dsn() -> str:
    if not POSTGRES_DSN:
        pytest.skip("SF_AI_TEST_POSTGRES_DSN not set")
    return POSTGRES_DSN


@pytest.fixture
def redis_url() -> str:
    if not REDIS_URL:
        pytest.skip("SF_AI_TEST_REDIS_URL not set")
    return REDIS_URL


@pytest.fixture
def database(postgres_dsn: str) -> Iterator[Database]:
    db = Database(postgres_dsn)
    db.open()
    with db.connection() as conn:
        conn.execute("DROP SCHEMA IF EXISTS ai CASCADE")
    migrate(db)
    yield db
    db.close()


@pytest.fixture
def storage(database: Database, postgres_dsn: str) -> Iterator[Storage]:
    opened = open_storage(postgres_dsn, load_taxonomy(1))
    yield opened
    opened.close()
