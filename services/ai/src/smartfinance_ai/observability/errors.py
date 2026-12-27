"""Reports errors to Sentry when a DSN is configured (001 FR-053, FR-055, FR-056).

Whatever is logged at ERROR is reported, and so is an exception nobody caught, in the main
thread or another. That covers an exception that escapes an RPC, because grpc logs it.

A report says where something broke, not on what. Requests, breadcrumbs, local variables,
and host names are never collected or are dropped here, and the text that remains is masked
like a log line. If the scrubbing itself fails, the SDK discards the report.
"""

import logging
from collections.abc import Callable
from typing import Any

import sentry_sdk
from sentry_sdk.integrations.atexit import AtexitIntegration
from sentry_sdk.integrations.dedupe import DedupeIntegration
from sentry_sdk.integrations.excepthook import ExcepthookIntegration
from sentry_sdk.integrations.logging import LoggingIntegration
from sentry_sdk.integrations.threading import ThreadingIntegration
from sentry_sdk.transport import Transport
from sentry_sdk.types import Event, Hint
from sentry_sdk.utils import BadDsn

from smartfinance_ai import __version__
from smartfinance_ai.config import Settings
from smartfinance_ai.observability.request_context import current_request_id
from smartfinance_ai.privacy import mask_fields

logger = logging.getLogger(__name__)

FLUSH_TIMEOUT_S = 2.0

_DROPPED = ("request", "user", "server_name", "breadcrumbs", "modules")
# The parts with text in them. The rest are ids, times, and names the SDK writes itself.
_MASKED = ("message", "logentry", "exception", "threads", "extra", "tags")


def scrub_event(event: Event, _hint: Hint) -> Event:
    """``before_send``: the last stop before an event leaves the process."""
    report: dict[str, Any] = dict(event)
    for section in _DROPPED:
        report.pop(section, None)
    report.update(mask_fields({name: report[name] for name in _MASKED if name in report}))
    if "contexts" in report:
        contexts = dict(report["contexts"])
        trace = contexts.pop("trace", None)  # ids only, and an id can look like an address
        report["contexts"] = mask_fields(contexts) | ({"trace": trace} if trace else {})
    request_id = current_request_id()
    if request_id:
        report["tags"] = {**report.get("tags", {}), "request_id": request_id}
    return report  # type: ignore[return-value]


def setup_error_tracking(
    settings: Settings, service: str, *, transport: Transport | None = None
) -> Callable[[], None]:
    """Start reporting as ``service``. Returns what sends the last reports at shutdown."""
    dsn = settings.sentry_dsn.get_secret_value() if settings.sentry_dsn else ""
    if not dsn:
        logger.info("error tracking disabled")
        return lambda: None
    try:
        sentry_sdk.init(
            dsn=dsn,
            environment=settings.environment,
            release=f"smartfinance-ai@{__version__}",
            transport=transport,
            before_send=scrub_event,
            max_breadcrumbs=0,
            include_local_variables=False,
            max_request_body_size="never",
            auto_session_tracking=False,
            # An explicit list: the defaults also patch HTTP clients and report argv.
            default_integrations=False,
            auto_enabling_integrations=False,
            integrations=[
                AtexitIntegration(callback=lambda _pending, _timeout: None),
                DedupeIntegration(),
                ExcepthookIntegration(),
                LoggingIntegration(level=None, event_level=logging.ERROR),
                ThreadingIntegration(),
            ],
        )
    except BadDsn:
        # Without the value: it holds a key. The service is worth more than its reports.
        logger.warning("SENTRY_DSN is not a valid DSN; error tracking disabled")
        return lambda: None
    sentry_sdk.get_global_scope().set_tag("service", service)
    logger.info("error tracking enabled")
    return lambda: sentry_sdk.flush(FLUSH_TIMEOUT_S)
