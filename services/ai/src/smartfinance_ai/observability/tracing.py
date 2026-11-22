"""OpenTelemetry tracing of the AI service (architecture §13).

One trace follows a request from core through the gRPC call or queue, the cascade
levels, and the LLM calls, and continues in the events this service publishes. W3C
``traceparent`` comes in through gRPC metadata and the CloudEvents envelope or AMQP
headers, and goes out in the envelope and headers.

Spans hold names, counts, ids, and outcomes. Merchant text, prompts, and answers never
go on a span, and neither do exception messages, which can quote their input. A failure
is recorded as the exception's type; the matching log line has the same ``trace_id``.

Code outside ``serve`` and ``worker`` (evals, tests, the CLI) installs nothing, so its
spans are the API's no-ops.
"""

import asyncio
from collections.abc import Callable, Iterator, Mapping
from contextlib import contextmanager

from opentelemetry import trace
from opentelemetry.context import Context
from opentelemetry.exporter.otlp.proto.grpc.trace_exporter import OTLPSpanExporter
from opentelemetry.sdk.resources import Resource
from opentelemetry.sdk.trace import TracerProvider
from opentelemetry.sdk.trace.export import BatchSpanProcessor
from opentelemetry.sdk.trace.sampling import ALWAYS_OFF, ParentBased, TraceIdRatioBased
from opentelemetry.trace import Span, SpanKind, Status, StatusCode
from opentelemetry.trace.propagation.tracecontext import TraceContextTextMapPropagator
from opentelemetry.util.types import AttributeValue

from smartfinance_ai import __version__
from smartfinance_ai.config import Settings

_TRACER = trace.get_tracer("smartfinance_ai")
# Trace context only. Baggage is free-form text from the caller and is not wanted here.
_PROPAGATOR = TraceContextTextMapPropagator()


def build_tracer_provider(
    settings: Settings, role: str, *, export_timeout_s: float = 5.0
) -> TracerProvider:
    """Without an endpoint nothing is exported, and roots are not sampled. Trace ids still
    reach the logs, and a sampled upstream trace stays sampled in the events we publish."""
    resource = Resource.create(
        {
            "service.name": role,
            "service.namespace": "smartfinance",
            "service.version": __version__,
            "deployment.environment.name": settings.environment,
        }
    )
    if settings.otlp_endpoint is None:
        return TracerProvider(resource=resource, sampler=ParentBased(ALWAYS_OFF))
    provider = TracerProvider(
        resource=resource, sampler=ParentBased(TraceIdRatioBased(settings.trace_sample_ratio))
    )
    # Exports run on a background thread: a collector outage never slows a request.
    provider.add_span_processor(
        BatchSpanProcessor(
            OTLPSpanExporter(endpoint=settings.otlp_endpoint, timeout=export_timeout_s)
        )
    )
    return provider


def setup_tracing(settings: Settings, role: str) -> Callable[[], None]:
    """Install the process-wide provider. Returns what flushes it at shutdown."""
    provider = build_tracer_provider(settings, role)
    trace.set_tracer_provider(provider)
    return provider.shutdown


def mark_failed(current: Span, error_type: str) -> None:
    current.set_attribute("error.type", error_type)
    current.set_status(Status(StatusCode.ERROR))


@contextmanager
def span(
    name: str,
    *,
    kind: SpanKind = SpanKind.INTERNAL,
    attributes: Mapping[str, AttributeValue] | None = None,
    context: Context | None = None,
    expected: tuple[type[BaseException], ...] = (),
) -> Iterator[Span]:
    """A current span. An exception that escapes, unless ``expected``, marks it failed."""
    with _TRACER.start_as_current_span(
        name,
        context=context,
        kind=kind,
        attributes=attributes,
        record_exception=False,
        set_status_on_exception=False,
    ) as current:
        try:
            yield current
        except expected:
            raise
        except (Exception, asyncio.CancelledError) as exc:
            mark_failed(current, type(exc).__name__)
            raise


def extract_context(carrier: Mapping[str, str]) -> Context:
    """The remote parent in ``carrier``. Absent or malformed starts a new trace."""
    return _PROPAGATOR.extract(carrier, context=Context())


def current_traceparent() -> str | None:
    carrier: dict[str, str] = {}
    _PROPAGATOR.inject(carrier)
    return carrier.get("traceparent")
