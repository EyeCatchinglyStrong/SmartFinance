"""Error tracking (001/T085, FR-053 and FR-056): optional, and never a way out for data."""

import json
import logging
from collections.abc import Iterator
from typing import Any

import pytest
import sentry_sdk
from pydantic import SecretStr
from sentry_sdk.envelope import Envelope
from sentry_sdk.transport import Transport

from smartfinance_ai.config import Settings
from smartfinance_ai.observability.errors import scrub_event, setup_error_tracking
from smartfinance_ai.observability.request_context import bind_request_id

_CARD = "6037991122334455"
_MERCHANT = "کافه لمیز ونک"
_DSN = "https://0123456789abcdef@errors.example.org/7"

logger = logging.getLogger("smartfinance_ai.tests.errors")


class Outbox(Transport):
    """Keeps what would have been sent, exactly as serialized."""

    def __init__(self) -> None:
        super().__init__()
        self.sent: list[str] = []

    def capture_envelope(self, envelope: Envelope) -> None:
        self.sent.append(envelope.serialize().decode())

    @property
    def events(self) -> list[dict[str, Any]]:
        return [json.loads(body.splitlines()[-1]) for body in self.sent]


@pytest.fixture
def outbox() -> Iterator[Outbox]:
    transport = Outbox()
    settings = Settings(_env_file=None, environment="staging", sentry_dsn=SecretStr(_DSN))
    setup_error_tracking(settings, "ai-worker", transport=transport)
    yield transport
    sentry_sdk.get_global_scope().set_client(None)
    bind_request_id("")


def test_without_a_dsn_it_is_off_and_says_so_once(caplog: pytest.LogCaptureFixture) -> None:
    with caplog.at_level(logging.INFO):
        flush = setup_error_tracking(Settings(_env_file=None, sentry_dsn=None), "ai-api")

    assert not sentry_sdk.is_initialized()
    assert [r.getMessage() for r in caplog.records] == ["error tracking disabled"]
    flush()


def test_an_empty_dsn_counts_as_unset(caplog: pytest.LogCaptureFixture) -> None:
    """compose passes ``SENTRY_DSN: ${SENTRY_DSN:-}``."""
    setup_error_tracking(Settings(_env_file=None, sentry_dsn=SecretStr("")), "ai-api")

    assert not sentry_sdk.is_initialized()


def test_a_malformed_dsn_does_not_stop_the_service(caplog: pytest.LogCaptureFixture) -> None:
    with caplog.at_level(logging.INFO):
        setup_error_tracking(
            Settings(_env_file=None, sentry_dsn=SecretStr("not-a-dsn-s3cret")), "ai-api"
        )

    assert not sentry_sdk.is_initialized()
    assert "s3cret" not in caplog.text
    assert [r.levelname for r in caplog.records] == ["WARNING"]


def test_an_error_is_reported_with_its_origin(outbox: Outbox) -> None:
    bind_request_id("req-demo-123")
    try:
        raise ValueError("boom")
    except ValueError:
        logger.exception("handler failed")

    (event,) = outbox.events
    assert event["environment"] == "staging"
    assert event["tags"] == {"service": "ai-worker", "request_id": "req-demo-123"}
    assert event["logentry"]["message"] == "handler failed"
    assert event["exception"]["values"][-1]["type"] == "ValueError"


def test_a_warning_is_not_an_error(outbox: Outbox) -> None:
    logger.warning("retrying")

    assert outbox.events == []


def test_the_report_carries_no_personal_data(outbox: Outbox) -> None:
    merchant = _MERCHANT  # a local variable: a stack frame must not carry its value
    logger.info("breadcrumb for %s", merchant)
    try:
        raise ValueError(f"cannot parse {_CARD}")
    except ValueError:
        logger.exception(
            "failed for %s", "09123456789", extra={"prompt": merchant, "note": f"pan {_CARD}"}
        )

    (sent,) = outbox.sent
    assert _CARD not in sent
    assert "09123456789" not in sent
    # json.dumps escapes Persian, so look for it in the decoded event.
    assert "لمیز" not in json.dumps(outbox.events, ensure_ascii=False)
    (event,) = outbox.events
    assert event["exception"]["values"][-1]["value"] == "cannot parse ****-****-****-4455"
    assert event["extra"]["note"] == "pan ****-****-****-4455"
    assert "server_name" not in event
    assert "breadcrumbs" not in event


def test_request_data_and_the_user_are_dropped() -> None:
    event = scrub_event(
        {
            "event_id": "1bf92f3577b34da6a3ce929d1e1e4736",
            "request": {"headers": {"authorization": "x"}, "data": "body"},
            "user": {"id": "7", "ip_address": "203.0.113.9"},
            "server_name": "host-1",
            "contexts": {"trace": {"trace_id": "4" * 32}, "app": {"note": _CARD}},
            "tags": {"phone": "09123456789"},
        },
        {},
    )

    assert event == {
        "event_id": "1bf92f3577b34da6a3ce929d1e1e4736",
        "contexts": {
            "trace": {"trace_id": "4" * 32},
            "app": {"note": "****-****-****-4455"},
        },
        "tags": {"phone": "*********89"},
    }
