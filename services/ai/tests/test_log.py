"""Log lines follow specs/001-repo-foundations/contracts/README.md §2 (001/T085)."""

import json
import logging
import re
import sys
from collections.abc import Iterator

import pytest

from smartfinance_ai.config import Settings
from smartfinance_ai.log import ConsoleFormatter, JsonFormatter, configure_logging
from smartfinance_ai.observability.request_context import bind_request_id

_CARD = "6037991122334455"


def _record(msg: str, severity: int = logging.INFO, /, **extra: object) -> logging.LogRecord:
    record = logging.LogRecord("test", severity, "file.py", 1, msg, None, None)
    for key, value in extra.items():
        setattr(record, key, value)
    return record


def _line(record: logging.LogRecord) -> dict[str, object]:
    text = JsonFormatter("ai-api", "ci").format(record)
    assert "\n" not in text
    payload: dict[str, object] = json.loads(text)
    return payload


@pytest.fixture
def request_id() -> Iterator[str]:
    value = "019377a5-1234-7123-8456-123456789abc"
    bind_request_id(value)
    yield value
    bind_request_id("")


def test_a_line_has_the_contract_fields(request_id: str) -> None:
    payload = _line(_record("hello"))

    assert re.fullmatch(r"\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d\.\d{3}Z", str(payload.pop("time")))
    assert payload == {
        "level": "INFO",
        "service": "ai-api",
        "env": "ci",
        "msg": "hello",
        "request_id": request_id,
        "logger": "test",
    }


@pytest.mark.parametrize(
    ("level", "name"),
    [
        (logging.DEBUG, "DEBUG"),
        (logging.INFO, "INFO"),
        (logging.WARNING, "WARN"),
        (logging.ERROR, "ERROR"),
        (logging.CRITICAL, "ERROR"),
    ],
)
def test_level_names_are_the_ones_core_writes(level: int, name: str) -> None:
    assert _line(_record("x", level))["level"] == name


def test_extra_fields_are_kept() -> None:
    payload = _line(_record("classified", items=3, levels=["llm", "cache"]))

    assert payload["items"] == 3
    assert payload["levels"] == ["llm", "cache"]


def test_an_extra_field_cannot_replace_a_contract_field() -> None:
    """``extra={"level": "retrieval"}`` used to overwrite the severity of the line."""
    payload = _line(_record("x", logging.WARNING, level="retrieval", service="other"))

    assert (payload["level"], payload["service"]) == ("WARN", "ai-api")
    assert (payload["extra_level"], payload["extra_service"]) == ("retrieval", "other")


def test_an_empty_request_id_gives_way_to_the_bound_one(request_id: str) -> None:
    assert _line(_record("x", request_id=""))["request_id"] == request_id
    assert _line(_record("x", request_id="from-the-message"))["request_id"] == "from-the-message"


def test_without_a_request_there_is_no_request_id() -> None:
    assert "request_id" not in _line(_record("x", request_id=""))


def test_persian_text_stays_readable() -> None:
    assert "دسته‌بندی" in JsonFormatter("s", "ci").format(_record("دسته‌بندی"))


def test_personal_data_never_reaches_the_line() -> None:
    record = _record(f"card {_CARD}", phone="09123456789", merchant_text="کافه لمیز")
    try:
        raise ValueError(f"bad input {_CARD}")
    except ValueError:
        record.exc_info = sys.exc_info()

    text = JsonFormatter("ai-api", "ci").format(record)

    assert _CARD not in text
    assert "09123456789" not in text
    assert "لمیز" not in text
    assert "ValueError: bad input ****-****-****-4455" in json.loads(text)["exc"]


def test_the_console_format_is_masked_too() -> None:
    formatter = ConsoleFormatter()

    assert _CARD not in formatter.format(_record(f"card {_CARD}"))


@pytest.fixture
def root_logger() -> Iterator[logging.Logger]:
    root = logging.getLogger()
    handlers, level = root.handlers[:], root.level
    yield root
    root.handlers[:] = handlers
    root.setLevel(level)


@pytest.mark.parametrize(("service", "expected"), [("ai-worker", "ai-worker"), (None, "tool")])
def test_the_role_names_the_service(
    service: str | None,
    expected: str,
    root_logger: logging.Logger,
    capsys: pytest.CaptureFixture[str],
) -> None:
    configure_logging(Settings(_env_file=None, service_name="tool"), service)

    logging.getLogger("x").info("started")

    assert json.loads(capsys.readouterr().out)["service"] == expected
