import pytest
from pydantic import ValidationError

from smartfinance_ai.config import Settings
from smartfinance_ai.server.app import LLM_LEVEL_SHARE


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
        ("SF_AI_ENVIRONMENT", "qa"),
        ("SF_AI_GRPC_PORT", "70000"),
        ("SF_AI_LOG_LEVEL", "VERBOSE"),
    ],
)
def test_rejects_invalid_values(monkeypatch: pytest.MonkeyPatch, key: str, value: str) -> None:
    monkeypatch.setenv(key, value)

    with pytest.raises(ValidationError):
        Settings(_env_file=None)


@pytest.mark.parametrize("value", ["production", "prod"])
def test_production_has_one_name(monkeypatch: pytest.MonkeyPatch, value: str) -> None:
    """compose passes core's APP_ENV on, and core calls it ``production``."""
    monkeypatch.setenv("SF_AI_ENVIRONMENT", value)

    assert Settings(_env_file=None).environment == "production"


def test_health_port_default() -> None:
    assert Settings(_env_file=None).health_port == 8081


@pytest.mark.parametrize("name", ["SENTRY_DSN", "SF_AI_SENTRY_DSN"])
def test_the_error_tracker_dsn_has_the_name_all_services_share(
    monkeypatch: pytest.MonkeyPatch, name: str
) -> None:
    monkeypatch.setenv(name, "https://key@errors.example.org/7")

    settings = Settings(_env_file=None)

    assert settings.sentry_dsn is not None
    assert settings.sentry_dsn.get_secret_value() == "https://key@errors.example.org/7"
    assert "key@" not in repr(settings)


def test_settings_are_immutable() -> None:
    settings = Settings(_env_file=None)

    with pytest.raises(ValidationError):
        settings.grpc_port = 1  # type: ignore[misc]


def test_thresholds_must_be_ordered(monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setenv("SF_AI_T_AUTO", "0.6")
    monkeypatch.setenv("SF_AI_T_SUGGEST", "0.7")

    with pytest.raises(ValidationError, match="t_suggest"):
        Settings(_env_file=None)


class TestClassifyTimeBudget:
    """One classify call: LLM attempt < AI level < core-api's CLASSIFY_TIMEOUT (8 s)."""

    CORE_CLASSIFY_TIMEOUT_S = 8.0  # services/core/bootstrap/constants.go
    CORE_KNOWLEDGE_TIMEOUT_S = 5.0  # services/core/internal/infrastructure/grpc/ai_client.go
    CORE_VOICE_TIMEOUT_S = 25.0  # the same file

    def test_a_level_gives_up_before_core_does(self) -> None:
        settings = Settings(_env_file=None)

        assert settings.level_timeout_s == 6.0
        assert settings.level_timeout_s <= self.CORE_CLASSIFY_TIMEOUT_S - 2.0

    def test_one_llm_attempt_fits_inside_the_level(self) -> None:
        settings = Settings(_env_file=None)

        assert settings.llm_timeout_s == 4.0
        assert settings.llm_timeout_s < settings.level_timeout_s * LLM_LEVEL_SHARE

    def test_the_assistant_answers_before_core_gives_up(self) -> None:
        settings = Settings(_env_file=None)

        assert settings.assistant_timeout_s == 4.0
        assert settings.assistant_timeout_s <= self.CORE_KNOWLEDGE_TIMEOUT_S - 1.0

    def test_a_voice_answer_leaves_before_core_gives_up(self) -> None:
        """Speech recognition, its fallback model, the LLM and its retries share one limit."""
        settings = Settings(_env_file=None)

        assert settings.voice_timeout_s == 22.0
        assert settings.voice_timeout_s <= self.CORE_VOICE_TIMEOUT_S - 2.0
        # Speech recognition that hangs once still leaves its fallback model a turn.
        assert settings.stt_timeout_s < settings.voice_timeout_s
