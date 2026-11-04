import json
from pathlib import Path

import httpx
import pytest

from smartfinance_ai import __version__, retrieval
from smartfinance_ai.__main__ import main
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
