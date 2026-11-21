import pytest
from pydantic import ValidationError

from smartfinance_ai.config import Settings


def test_defaults_are_safe_for_local_dev(monkeypatch: pytest.MonkeyPatch) -> None:
    for key in ("SF_AI_ENVIRONMENT", "SF_AI_LOG_LEVEL", "SF_AI_LOG_FORMAT", "SF_AI_GRPC_PORT"):
        monkeypatch.delenv(key, raising=False)

    settings = Settings(_env_file=None)

    assert settings.environment == "local"
    assert settings.log_format == "json"
    assert settings.grpc_port == 50051


def test_reads_prefixed_environment(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setenv("SF_AI_ENVIRONMENT", "staging")
    monkeypatch.setenv("SF_AI_GRPC_PORT", "6000")

    settings = Settings(_env_file=None)

    assert settings.environment == "staging"
    assert settings.grpc_port == 6000


@pytest.mark.parametrize(
    ("key", "value"),
    [
        ("SF_AI_ENVIRONMENT", "production"),
        ("SF_AI_GRPC_PORT", "70000"),
        ("SF_AI_LOG_LEVEL", "VERBOSE"),
    ],
)
def test_rejects_invalid_values(monkeypatch: pytest.MonkeyPatch, key: str, value: str) -> None:
    monkeypatch.setenv(key, value)

    with pytest.raises(ValidationError):
        Settings(_env_file=None)


def test_settings_are_immutable() -> None:
    settings = Settings(_env_file=None)

    with pytest.raises(ValidationError):
        settings.grpc_port = 1  # type: ignore[misc]


def test_thresholds_must_be_ordered(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setenv("SF_AI_T_AUTO", "0.6")
    monkeypatch.setenv("SF_AI_T_SUGGEST", "0.7")

    with pytest.raises(ValidationError, match="t_suggest"):
        Settings(_env_file=None)
