import json
from datetime import datetime
from pathlib import Path

import httpx
import pytest

from smartfinance_ai import __version__, retrieval, storage
from smartfinance_ai.__main__ import main
from smartfinance_ai.pipeline.call_log import Tally
from smartfinance_ai.retrieval import ModelSpec


def test_version_command(capsys: pytest.CaptureFixture[str]) -> None:
    assert main(["version"]) == 0
    assert capsys.readouterr().out.strip() == __version__


def test_check_config_prints_effective_settings(
    capsys: pytest.CaptureFixture[str], monkeypatch: pytest.MonkeyPatch
) -> None:
    monkeypatch.setenv("SF_AI_LOG_FORMAT", "console")

    assert main(["check-config"]) == 0

    out = capsys.readouterr().out
    settings = json.loads(out[out.index("{") :])
    assert settings["service_name"] == "smartfinance-ai"


def test_unknown_command_exits_with_usage_error() -> None:
    with pytest.raises(SystemExit) as exc:
        main(["nope"])
    assert exc.value.code == 2


class TestReport:
    """The SQL itself is covered against real Postgres in tests/integration."""

    @staticmethod
    @pytest.fixture
    def tallied(monkeypatch: pytest.MonkeyPatch) -> list[tuple[datetime, datetime]]:
        windows: list[tuple[datetime, datetime]] = []

        def tally(_: object, since: datetime, until: datetime) -> list[Tally]:
            windows.append((since, until))
            return [Tally("llm", "auto_accept", 2, 1.8), Tally("dictionary", "auto_accept", 8, 7.8)]

        monkeypatch.setenv("SF_AI_POSTGRES_DSN", "postgresql://localhost/unused")
        monkeypatch.setattr(storage.Database, "open", lambda _: None)
        monkeypatch.setattr(storage.Database, "close", lambda _: None)
        monkeypatch.setattr(storage.PostgresCallLog, "tally", tally)
        return windows

    def test_without_postgres_there_is_nothing_to_read(
        self, capsys: pytest.CaptureFixture[str], monkeypatch: pytest.MonkeyPatch
    ) -> None:
        monkeypatch.delenv("SF_AI_POSTGRES_DSN", raising=False)

        assert main(["report"]) == 1

        assert "SF_AI_POSTGRES_DSN is not set" in capsys.readouterr().err

    @pytest.mark.usefixtures("tallied")
    def test_rates_are_printed_and_written_as_json(
        self, capsys: pytest.CaptureFixture[str], tmp_path: Path
    ) -> None:
        out_file = tmp_path / "report.json"

        assert main(["report", "--days", "1", "--report", str(out_file)]) == 0

        assert "| LLM share | 20.0% |" in capsys.readouterr().out
        assert json.loads(out_file.read_text())["llm_share"] == 0.2

    def test_the_window_is_whole_hours_ending_at_the_last_complete_one(
        self, tallied: list[tuple[datetime, datetime]]
    ) -> None:
        assert main(["report", "--days", "7"]) == 0

        (since, until) = tallied[0]
        assert until == until.replace(minute=0, second=0, microsecond=0)
        assert (until - since).days == 7

    @pytest.mark.usefixtures("tallied")
    def test_a_missed_target_exits_one(self, capsys: pytest.CaptureFixture[str]) -> None:
        assert main(["report", "--max-llm-share", "0.1"]) == 1

        assert "TARGET MISSED: llm_share 0.200 vs target 0.100" in capsys.readouterr().err

    @pytest.mark.usefixtures("tallied")
    def test_a_met_target_exits_zero(self) -> None:
        assert main(["report", "--max-llm-share", "0.5"]) == 0

    def test_an_empty_window_says_so_instead_of_passing_the_targets_quietly(
        self, capsys: pytest.CaptureFixture[str], monkeypatch: pytest.MonkeyPatch
    ) -> None:
        monkeypatch.setenv("SF_AI_POSTGRES_DSN", "postgresql://localhost/unused")
        monkeypatch.setattr(storage.Database, "open", lambda _: None)
        monkeypatch.setattr(storage.Database, "close", lambda _: None)
        monkeypatch.setattr(storage.PostgresCallLog, "tally", lambda *_: [])

        assert main(["report", "--max-llm-share", "0.0"]) == 0

        captured = capsys.readouterr()
        assert "no classification calls logged" in captured.out
        assert "targets not checked" in captured.err


class TestDrift:
    """The SQL itself is covered against real Postgres in tests/integration."""

    @staticmethod
    def _tallies(dictionary: int, llm: int) -> list[Tally]:
        return [
            Tally("dictionary", "auto_accept", dictionary, dictionary * 0.9),
            Tally("llm", "auto_accept", llm, llm * 0.9),
        ]

    @pytest.fixture
    def asked(self, monkeypatch: pytest.MonkeyPatch) -> list[tuple[datetime, datetime]]:
        """The baseline window is tallied first, then the recent one."""
        windows: list[tuple[datetime, datetime]] = []

        def tally(_: object, since: datetime, until: datetime) -> list[Tally]:
            windows.append((since, until))
            return self._tallies(950, 50) if len(windows) == 1 else self._tallies(700, 300)

        monkeypatch.setenv("SF_AI_POSTGRES_DSN", "postgresql://localhost/unused")
        monkeypatch.setattr(storage.Database, "open", lambda _: None)
        monkeypatch.setattr(storage.Database, "close", lambda _: None)
        monkeypatch.setattr(storage.PostgresCallLog, "tally", tally)
        return windows

    def test_without_postgres_there_is_nothing_to_compare(
        self, capsys: pytest.CaptureFixture[str], monkeypatch: pytest.MonkeyPatch
    ) -> None:
        monkeypatch.delenv("SF_AI_POSTGRES_DSN", raising=False)

        assert main(["drift"]) == 1

        assert "SF_AI_POSTGRES_DSN is not set" in capsys.readouterr().err

    @pytest.mark.usefixtures("asked")
    def test_the_shift_is_printed_and_written_as_json(
        self, capsys: pytest.CaptureFixture[str], tmp_path: Path
    ) -> None:
        out_file = tmp_path / "drift.json"

        assert main(["drift", "--report", str(out_file)]) == 0

        assert "| llm_share | 5.0% | 30.0% | +25.0% |" in capsys.readouterr().out
        assert json.loads(out_file.read_text())["level_mix_psi"] > 0

    def test_the_two_windows_are_back_to_back_and_end_on_a_whole_hour(
        self, asked: list[tuple[datetime, datetime]]
    ) -> None:
        assert main(["drift", "--days", "7", "--baseline-days", "14"]) == 0

        (baseline_since, split), (recent_since, until) = asked
        assert split == recent_since
        assert (split - baseline_since).days == 14
        assert (until - recent_since).days == 7
        assert until == until.replace(minute=0, second=0, microsecond=0)

    @pytest.mark.usefixtures("asked")
    def test_a_breached_limit_exits_one(self, capsys: pytest.CaptureFixture[str]) -> None:
        assert main(["drift", "--max-llm-share-increase", "0.1"]) == 1

        assert "DRIFT: llm_share increase 0.250 vs limit 0.100" in capsys.readouterr().err

    @pytest.mark.usefixtures("asked")
    def test_movement_inside_the_limits_exits_zero(self) -> None:
        assert main(["drift", "--max-llm-share-increase", "0.5", "--max-psi", "10"]) == 0

    def test_windows_too_thin_to_compare_check_nothing(
        self, capsys: pytest.CaptureFixture[str], monkeypatch: pytest.MonkeyPatch
    ) -> None:
        monkeypatch.setenv("SF_AI_POSTGRES_DSN", "postgresql://localhost/unused")
        monkeypatch.setattr(storage.Database, "open", lambda _: None)
        monkeypatch.setattr(storage.Database, "close", lambda _: None)
        monkeypatch.setattr(
            storage.PostgresCallLog, "tally", lambda *_: [Tally("llm", "auto_accept", 3, 2.7)]
        )

        assert main(["drift", "--max-psi", "0.0"]) == 0

        captured = capsys.readouterr()
        assert "too few items to compare" in captured.out
        assert "limits not checked" in captured.err


def test_download_model_fetches_into_the_given_dir(
    capsys: pytest.CaptureFixture[str], monkeypatch: pytest.MonkeyPatch, tmp_path: Path
) -> None:
    calls: list[tuple[str, Path, str]] = []

    def fake_download(spec: ModelSpec, directory: Path, client: httpx.Client) -> list[str]:
        calls.append((spec.model_id, directory, str(client.base_url)))
        return ["model.onnx"]

    monkeypatch.setattr(retrieval, "download_model", fake_download)
    monkeypatch.setenv("SF_AI_EMBEDDING_HUB_URL", "https://hf-mirror.test")

    assert main(["download-model", "--dir", str(tmp_path)]) == 0

    assert calls == [(retrieval.MULTILINGUAL_E5_SMALL.model_id, tmp_path, "https://hf-mirror.test")]
    assert "1 file(s) fetched" in capsys.readouterr().out
