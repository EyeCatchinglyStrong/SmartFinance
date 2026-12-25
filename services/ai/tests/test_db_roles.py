"""Least privilege for the AI service's database logins (003 T032, FR-040, INV-5).

Migrations run as the schema owner (``SF_AI_MIGRATE_POSTGRES_DSN``, role ``sf_ai``); the
service runs as a DML-only role (``SF_AI_POSTGRES_DSN``, role ``sf_ai_app``) and refuses
to start when that login could change the schema. The SQL that reads the privileges is
covered against real Postgres in ``tests/integration/test_db_roles.py``.
"""

from dataclasses import replace
from typing import Any, ClassVar

import pytest
from pydantic import SecretStr

from smartfinance_ai import storage
from smartfinance_ai.__main__ import main
from smartfinance_ai.config import Settings
from smartfinance_ai.knowledge import load_taxonomy
from smartfinance_ai.server import app as server_app
from smartfinance_ai.storage.database import RolePrivileges, RuntimeRoleError

DML_ONLY = RolePrivileges(
    role="sf_ai_app",
    superuser=False,
    create_db=False,
    create_role=False,
    create_on_database=False,
    schemas_with_create=(),
)


class TestDdlReasons:
    def test_a_dml_only_role_has_none(self) -> None:
        assert DML_ONLY.ddl_reasons() == []

    @pytest.mark.parametrize(
        ("change", "reason"),
        [
            ({"superuser": True}, "superuser"),
            ({"create_db": True}, "CREATEDB"),
            ({"create_role": True}, "CREATEROLE"),
            ({"create_on_database": True}, "CREATE on the database"),
            ({"schemas_with_create": ("ai",)}, "CREATE on schema ai"),
        ],
    )
    def test_each_ddl_path_is_named(self, change: dict[str, Any], reason: str) -> None:
        privileges = replace(DML_ONLY, **change)

        assert any(reason in r for r in privileges.ddl_reasons())

    def test_every_schema_is_listed(self) -> None:
        privileges = replace(DML_ONLY, schemas_with_create=("ai", "public"))

        assert privileges.ddl_reasons() == ["CREATE on schema ai", "CREATE on schema public"]


class TestAssertDmlOnly:
    def test_the_error_names_the_role_and_the_fix(self, monkeypatch: pytest.MonkeyPatch) -> None:
        owner = replace(DML_ONLY, role="sf_ai", schemas_with_create=("ai",))
        monkeypatch.setattr(storage.database, "read_privileges", lambda _: owner)

        with pytest.raises(RuntimeRoleError) as exc:
            storage.database.assert_dml_only(object())  # type: ignore[arg-type]

        message = str(exc.value)
        assert "sf_ai" in message
        assert "CREATE on schema ai" in message
        assert "SF_AI_MIGRATE_POSTGRES_DSN" in message

    def test_a_dml_only_role_passes(self, monkeypatch: pytest.MonkeyPatch) -> None:
        monkeypatch.setattr(storage.database, "read_privileges", lambda _: DML_ONLY)

        storage.database.assert_dml_only(object())  # type: ignore[arg-type]


class _Opened:
    """Stands in for ``Database`` so nothing connects."""

    instances: ClassVar[list["_Opened"]] = []

    def __init__(self, dsn: str) -> None:
        self.dsn, self.closed = dsn, False
        _Opened.instances.append(self)

    def open(self) -> None:
        pass

    def close(self) -> None:
        self.closed = True


class TestOpenStorage:
    @pytest.fixture(autouse=True)
    def _no_connection(self, monkeypatch: pytest.MonkeyPatch) -> None:
        _Opened.instances.clear()
        monkeypatch.setattr(storage.postgres, "Database", _Opened)

    def test_the_check_is_opt_in(self, monkeypatch: pytest.MonkeyPatch) -> None:
        def refuse(_: object) -> None:
            raise AssertionError("checked without being asked")

        monkeypatch.setattr(storage.postgres, "assert_dml_only", refuse)

        storage.open_storage("postgresql://x/y", load_taxonomy(1))

    def test_a_failed_check_closes_the_pool(self, monkeypatch: pytest.MonkeyPatch) -> None:
        def refuse(_: object) -> None:
            raise RuntimeRoleError("sf_ai can run DDL")

        monkeypatch.setattr(storage.postgres, "assert_dml_only", refuse)

        with pytest.raises(RuntimeRoleError):
            storage.open_storage("postgresql://x/y", load_taxonomy(1), require_dml_only=True)
        assert _Opened.instances[0].closed


class TestServiceStartup:
    def test_the_service_asks_for_the_check_by_default(
        self, monkeypatch: pytest.MonkeyPatch
    ) -> None:
        seen: dict[str, Any] = {}

        def fake_open(dsn: str, taxonomy: object, *, require_dml_only: bool = False) -> Any:
            seen["require"] = require_dml_only
            raise RuntimeRoleError("stop here")

        monkeypatch.setattr(server_app, "open_storage", fake_open)
        settings = Settings(_env_file=None, postgres_dsn=SecretStr("postgresql://x/y"))

        with pytest.raises(RuntimeRoleError):
            server_app.build_components(settings)
        assert seen["require"] is True

    def test_the_check_can_be_turned_off(self, monkeypatch: pytest.MonkeyPatch) -> None:
        seen: dict[str, Any] = {}

        def fake_open(dsn: str, taxonomy: object, *, require_dml_only: bool = False) -> Any:
            seen["require"] = require_dml_only
            raise RuntimeRoleError("stop here")

        monkeypatch.setattr(server_app, "open_storage", fake_open)
        settings = Settings(
            _env_file=None,
            postgres_dsn=SecretStr("postgresql://x/y"),
            require_dml_only_role=False,
        )

        with pytest.raises(RuntimeRoleError):
            server_app.build_components(settings)
        assert seen["require"] is False


class TestMigrateCommand:
    @pytest.fixture(autouse=True)
    def _no_connection(self, monkeypatch: pytest.MonkeyPatch) -> None:
        _Opened.instances.clear()
        monkeypatch.setattr(storage, "Database", _Opened)
        monkeypatch.setattr(storage, "migrate", lambda _: [])
        monkeypatch.delenv("SF_AI_MIGRATE_POSTGRES_DSN", raising=False)
        monkeypatch.delenv("SF_AI_POSTGRES_DSN", raising=False)

    def test_migrations_use_the_owner_login(self, monkeypatch: pytest.MonkeyPatch) -> None:
        monkeypatch.setenv("SF_AI_MIGRATE_POSTGRES_DSN", "postgresql://sf_ai@db/sf")
        monkeypatch.setenv("SF_AI_POSTGRES_DSN", "postgresql://sf_ai_app@db/sf")

        assert main(["migrate"]) == 0

        assert _Opened.instances[0].dsn == "postgresql://sf_ai@db/sf"

    def test_one_login_still_works_and_says_so(
        self, monkeypatch: pytest.MonkeyPatch, capsys: pytest.CaptureFixture[str]
    ) -> None:
        monkeypatch.setenv("SF_AI_POSTGRES_DSN", "postgresql://sf_ai@db/sf")

        assert main(["migrate"]) == 0

        assert _Opened.instances[0].dsn == "postgresql://sf_ai@db/sf"
        assert "SF_AI_MIGRATE_POSTGRES_DSN is not set" in capsys.readouterr().err

    def test_neither_login_is_an_error(self, capsys: pytest.CaptureFixture[str]) -> None:
        assert main(["migrate"]) == 1

        assert "SF_AI_MIGRATE_POSTGRES_DSN" in capsys.readouterr().err
