import json
import logging

from smartfinance_ai.log import JsonFormatter


def _record(msg: str, **extra: object) -> logging.LogRecord:
    record = logging.makeLogRecord({"name": "test", "levelname": "INFO", "msg": msg})
    for key, value in extra.items():
        setattr(record, key, value)
    return record


def test_json_formatter_emits_stable_fields() -> None:
    line = JsonFormatter("smartfinance-ai", "ci").format(_record("hello"))
    payload = json.loads(line)

    assert payload["msg"] == "hello"
    assert payload["level"] == "info"
    assert payload["service"] == "smartfinance-ai"
    assert payload["env"] == "ci"
    assert "ts" in payload


def test_json_formatter_includes_extra_fields() -> None:
    line = JsonFormatter("s", "ci").format(_record("classified", items=3, level_used="L4"))
    payload = json.loads(line)

    assert payload["items"] == 3
    assert payload["level_used"] == "L4"


def test_json_formatter_keeps_persian_text_readable() -> None:
    line = JsonFormatter("s", "ci").format(_record("دسته‌بندی"))

    assert "دسته‌بندی" in line
