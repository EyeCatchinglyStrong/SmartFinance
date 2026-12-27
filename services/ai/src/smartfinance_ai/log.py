"""Structured logging.

One JSON object per line, with the fields core-api writes too, so one query finds a request
in both (specs/001-repo-foundations/contracts/README.md §2). Dashboards and alerts depend
on the names.

Never log raw merchant text or anything the PII gate would redact; log ids, counts, and
metrics labels instead. Every line is masked on its way out all the same (FR-054), because
an exception message can quote what it choked on.
"""

import json
import logging
import sys
from datetime import UTC, datetime
from typing import Any

from opentelemetry import trace

from smartfinance_ai.config import Settings
from smartfinance_ai.observability.request_context import current_request_id
from smartfinance_ai.privacy import mask, mask_fields

# Attributes every LogRecord has; anything else was passed via ``extra=`` and is
# emitted as a structured field.
_RESERVED = frozenset(vars(logging.makeLogRecord({})).keys()) | {"message", "asctime"}


def _level_name(level: int) -> str:
    """The four names of the contract; Python has more."""
    if level >= logging.ERROR:
        return "ERROR"
    if level >= logging.WARNING:
        return "WARN"
    return "INFO" if level >= logging.INFO else "DEBUG"


def extra_fields(record: logging.LogRecord) -> dict[str, Any]:
    """What the caller passed as ``extra=``."""
    return {
        name: value
        for name, value in vars(record).items()
        if name not in _RESERVED and not name.startswith("_")
    }


class JsonFormatter(logging.Formatter):
    def __init__(self, service: str, environment: str) -> None:
        super().__init__()
        self._static = {"service": service, "env": environment}

    def format(self, record: logging.LogRecord) -> str:
        time = datetime.fromtimestamp(record.created, tz=UTC)
        payload: dict[str, Any] = {
            "time": time.isoformat(timespec="milliseconds").replace("+00:00", "Z"),
            "level": _level_name(record.levelno),
            **self._static,
            "msg": mask(record.getMessage()),
        }
        extra = mask_fields(extra_fields(record))
        # A message can name its request too, for callers that send no metadata.
        request_id = extra.pop("request_id", "") or mask(current_request_id())
        if request_id:
            payload["request_id"] = request_id
        span_context = trace.get_current_span().get_span_context()
        if span_context.is_valid:
            payload["trace_id"] = trace.format_trace_id(span_context.trace_id)
            payload["span_id"] = trace.format_span_id(span_context.span_id)
        payload["logger"] = record.name
        for name, value in extra.items():
            payload[f"extra_{name}" if name in payload else name] = value
        if record.exc_info:
            payload["exc"] = mask(self.formatException(record.exc_info))
        return json.dumps(payload, ensure_ascii=False)


class ConsoleFormatter(logging.Formatter):
    """For a terminal. Local logs get shared as well, so they are masked like the rest."""

    def __init__(self) -> None:
        super().__init__("%(asctime)s %(levelname)-8s %(name)s: %(message)s")

    def format(self, record: logging.LogRecord) -> str:
        return mask(super().format(record))


def configure_logging(settings: Settings, service: str | None = None) -> None:
    """``service`` is the role this process has, such as ``ai-api``."""
    handler = logging.StreamHandler(sys.stdout)
    if settings.log_format == "json":
        handler.setFormatter(JsonFormatter(service or settings.service_name, settings.environment))
    else:
        handler.setFormatter(ConsoleFormatter())

    root = logging.getLogger()
    root.handlers[:] = [handler]
    root.setLevel(settings.log_level)
