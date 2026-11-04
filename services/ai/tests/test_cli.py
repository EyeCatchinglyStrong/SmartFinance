import json

import pytest

from smartfinance_ai import __version__
from smartfinance_ai.__main__ import main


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
