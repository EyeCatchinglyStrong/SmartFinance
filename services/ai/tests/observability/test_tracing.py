"""What a trace looks like, and what must never be in one."""

import asyncio
import json
import logging
import time
from collections.abc import Iterator
from concurrent import futures
from typing import Any
from unittest.mock import AsyncMock, MagicMock

import grpc
import pytest
from grpc_health.v1 import health_pb2, health_pb2_grpc
from opentelemetry import trace
from opentelemetry.proto.collector.trace.v1 import trace_service_pb2, trace_service_pb2_grpc
from opentelemetry.sdk.trace import ReadableSpan, TracerProvider
from opentelemetry.sdk.trace.export import SimpleSpanProcessor
from opentelemetry.sdk.trace.export.in_memory_span_exporter import InMemorySpanExporter
from opentelemetry.trace import SpanKind, StatusCode

from smartfinance.ai.v1 import classifier_pb2, classifier_pb2_grpc, types_pb2
from smartfinance_ai.config import Settings
from smartfinance_ai.induction.propose import TemplateProposer
from smartfinance_ai.induction.store import InMemorySkeletonStore
from smartfinance_ai.knowledge import load_taxonomy
from smartfinance_ai.llm import (
    CompletionRequest,
    LlmGateway,
    LlmUnavailableError,
    Message,
    ProviderError,
    ScriptedProvider,
    TokenBudget,
)
from smartfinance_ai.log import JsonFormatter
from smartfinance_ai.observability.tracing import build_tracer_provider, span
from smartfinance_ai.pipeline import Cascade, Direction, Item, Level, Thresholds
from smartfinance_ai.server.app import build_components, build_server, set_serving
from smartfinance_ai.workers.app import build_handlers
from smartfinance_ai.workers.consumer import ATTEMPT_HEADER, Consumer, WorkQueue, publisher
from smartfinance_ai.workers.events import CLASSIFY_JOB_REQUESTED, CloudEvent, parse_event
from smartfinance_ai.workers.outbox_relay import InMemoryOutbox, OutboxRelay
from tests.induction.store_contract import skeleton
from tests.retrieval.fakes import TrigramEmbedder

TRACE_ID = "0af7651916cd43dd8448eb211c80319c"
TRACEPARENT = f"00-{TRACE_ID}-b7ad6b7169203331-01"
SETTINGS = Settings(_env_file=None, retrieval_enabled=False)

_EXPORTER = InMemorySpanExporter()


@pytest.fixture(scope="module", autouse=True)
def _provider() -> None:
    """The provider is process-wide and can be set once, so this stays for the whole run."""
    if not isinstance(trace.get_tracer_provider(), TracerProvider):
        provider = TracerProvider()
        provider.add_span_processor(SimpleSpanProcessor(_EXPORTER))
        trace.set_tracer_provider(provider)


@pytest.fixture
def spans() -> Iterator[InMemorySpanExporter]:
    _EXPORTER.clear()
    yield _EXPORTER
    _EXPORTER.clear()


def _named(exporter: InMemorySpanExporter, name: str) -> list[ReadableSpan]:
    return [s for s in exporter.get_finished_spans() if s.name == name]


def _one(exporter: InMemorySpanExporter, name: str) -> ReadableSpan:
    (found,) = _named(exporter, name)
    return found


def _hex_trace_id(found: ReadableSpan) -> str:
    assert found.context is not None
    return trace.format_trace_id(found.context.trace_id)


def _parent_of(child: ReadableSpan, parent: ReadableSpan) -> bool:
    return (
        child.parent is not None
        and parent.context is not None
        and child.parent.span_id == parent.context.span_id
    )


def _text_of(exporter: InMemorySpanExporter) -> str:
    """Everything a span could leak through: names, attributes, status, events."""
    out = []
    for found in exporter.get_finished_spans():
        out.append(found.name)
        out.append(str(dict(found.attributes or {})))
        out.append(str(found.status.description))
        out.extend(str(event.name) + str(dict(event.attributes or {})) for event in found.events)
    return "\n".join(out)


def _llm_answer(category_id: str, confidence: float) -> dict[str, object]:
    return {"results": [{"ref": "0", "category_id": category_id, "confidence": confidence}]}


class TestGrpc:
    @pytest.fixture
    async def channel(self) -> Any:
        llm = ScriptedProvider([_llm_answer("food.cafe", 1.0)], name="primary", model_id="model-x")
        gateway = LlmGateway([llm], TokenBudget(1_000_000), backoff_s=0)
        components = build_components(SETTINGS, gateway=gateway)
        server, health_servicer = build_server(components)
        port = server.add_insecure_port("127.0.0.1:0")
        await server.start()
        set_serving(health_servicer, True)
        async with grpc.aio.insecure_channel(f"127.0.0.1:{port}") as channel:
            yield channel
        await server.stop(None)

    async def test_one_trace_from_caller_to_llm(
        self, channel: Any, spans: InMemorySpanExporter
    ) -> None:
        request = classifier_pb2.ClassifyRequest(
            items=[
                classifier_pb2.ClassifyItem(
                    item_id="1", merchant_text="کافه لمیز", direction=types_pb2.DIRECTION_DEBIT
                )
            ],
            request_id="req-7",
        )

        await classifier_pb2_grpc.ClassifierServiceStub(channel).Classify(
            request, metadata=(("traceparent", TRACEPARENT),)
        )

        rpc = _one(spans, "smartfinance.ai.v1.ClassifierService/Classify")
        classify = _one(spans, "cascade.classify")
        complete = _one(spans, "llm.complete")
        call = _one(spans, "llm.provider.call")
        levels = {
            str((s.attributes or {})["cascade.level"]): s for s in _named(spans, "cascade.level")
        }
        assert {_hex_trace_id(s) for s in spans.get_finished_spans()} == {TRACE_ID}
        assert rpc.kind is SpanKind.SERVER
        assert rpc.parent is not None
        assert rpc.parent.is_remote
        assert _parent_of(classify, rpc)
        assert set(levels) == {"dictionary", "cache", "llm"}
        assert all(_parent_of(s, classify) for s in levels.values())
        assert _parent_of(complete, levels["llm"])
        assert _parent_of(call, complete)
        assert call.kind is SpanKind.CLIENT

        attributes = dict(rpc.attributes or {})
        assert attributes["rpc.service"] == "smartfinance.ai.v1.ClassifierService"
        assert attributes["rpc.method"] == "Classify"
        assert attributes["rpc.grpc.status_code"] == 0
        assert attributes["smartfinance.request_id"] == "req-7"
        assert dict(classify.attributes or {})["cascade.answered.llm"] == 1
        assert dict(levels["llm"].attributes or {})["cascade.answered"] == 1
        assert dict(complete.attributes or {})["gen_ai.usage.input_tokens"] == 100
        assert dict(call.attributes or {})["gen_ai.provider.name"] == "primary"
        assert dict(call.attributes or {})["gen_ai.request.model"] == "model-x"

    async def test_without_a_caller_trace_a_new_one_starts(
        self, channel: Any, spans: InMemorySpanExporter
    ) -> None:
        await classifier_pb2_grpc.ClassifierServiceStub(channel).Classify(
            classifier_pb2.ClassifyRequest()
        )

        rpc = _one(spans, "smartfinance.ai.v1.ClassifierService/Classify")
        assert rpc.parent is None

    async def test_malformed_traceparent_starts_a_new_trace(
        self, channel: Any, spans: InMemorySpanExporter
    ) -> None:
        await classifier_pb2_grpc.ClassifierServiceStub(channel).Classify(
            classifier_pb2.ClassifyRequest(), metadata=(("traceparent", "garbage"),)
        )

        assert _one(spans, "smartfinance.ai.v1.ClassifierService/Classify").parent is None

    async def test_rejected_request_is_not_a_server_fault(
        self, channel: Any, spans: InMemorySpanExporter
    ) -> None:
        duplicate = classifier_pb2.ClassifyItem(item_id="dup", merchant_text="x")
        with pytest.raises(grpc.aio.AioRpcError) as exc:
            await classifier_pb2_grpc.ClassifierServiceStub(channel).Classify(
                classifier_pb2.ClassifyRequest(items=[duplicate, duplicate])
            )
        assert exc.value.code() == grpc.StatusCode.INVALID_ARGUMENT

        rpc = _one(spans, "smartfinance.ai.v1.ClassifierService/Classify")
        code = grpc.StatusCode.INVALID_ARGUMENT.value[0]
        assert dict(rpc.attributes or {})["rpc.grpc.status_code"] == code
        assert rpc.status.status_code is StatusCode.UNSET

    async def test_health_checks_are_not_traced(
        self, channel: Any, spans: InMemorySpanExporter
    ) -> None:
        await health_pb2_grpc.HealthStub(channel).Check(health_pb2.HealthCheckRequest())

        assert spans.get_finished_spans() == ()


async def test_unhandled_error_in_a_servicer_is_a_failed_span(
    spans: InMemorySpanExporter, monkeypatch: pytest.MonkeyPatch
) -> None:
    components = build_components(SETTINGS)
    monkeypatch.setattr(
        components.cascade, "classify", AsyncMock(side_effect=RuntimeError("merchant secret"))
    )
    server, _ = build_server(components)
    port = server.add_insecure_port("127.0.0.1:0")
    await server.start()
    async with grpc.aio.insecure_channel(f"127.0.0.1:{port}") as channel:
        with pytest.raises(grpc.aio.AioRpcError):
            await classifier_pb2_grpc.ClassifierServiceStub(channel).Classify(
                classifier_pb2.ClassifyRequest()
            )
    await server.stop(None)

    rpc = _one(spans, "smartfinance.ai.v1.ClassifierService/Classify")
    assert rpc.status.status_code is StatusCode.ERROR
    assert dict(rpc.attributes or {})["error.type"] == "RuntimeError"
    assert dict(rpc.attributes or {})["rpc.grpc.status_code"] == grpc.StatusCode.UNKNOWN.value[0]
    assert "merchant secret" not in _text_of(spans)


async def test_no_merchant_text_card_or_prompt_on_any_span(spans: InMemorySpanExporter) -> None:
    llm = ScriptedProvider(
        [ProviderError("primary: body quoted 'کافه محرمانه'", retryable=False)], name="primary"
    )
    gateway = LlmGateway([llm], TokenBudget(1_000_000), backoff_s=0)
    components = build_components(SETTINGS, gateway=gateway)

    await components.cascade.classify(
        [
            Item("1", "کافه محرمانه", Direction.DEBIT),
            Item("2", "کافه دیگر 6037 9912 3456 7893", Direction.DEBIT),
        ]
    )

    text = _text_of(spans)
    assert _named(spans, "llm.provider.call")
    for secret in ("محرمانه", "6037", "7893", "Classify", "کافه"):
        assert secret not in text
    assert len(llm.requests) == 1
    assert "محرمانه" in llm.requests[0].messages[1].content  # it was there to leak


class TestLevels:
    async def test_failed_and_timed_out_levels_fail_their_span_only(
        self, spans: InMemorySpanExporter
    ) -> None:
        class Broken:
            level = Level.RETRIEVAL

            async def classify(self, items: object) -> dict[str, object]:
                raise RuntimeError("merchant secret")

        class Slow:
            level = Level.LLM

            async def classify(self, items: object) -> dict[str, object]:
                await asyncio.sleep(60)
                return {}

        cascade = Cascade(
            [Broken(), Slow()],  # type: ignore[list-item]
            load_taxonomy(1),
            Thresholds(0.9, 0.5),
            level_timeout_s=0.01,
        )

        await cascade.classify([Item("1", "x", Direction.DEBIT)])

        broken, slow = _named(spans, "cascade.level")
        assert dict(broken.attributes or {})["error.type"] == "RuntimeError"
        assert broken.status.status_code is StatusCode.ERROR
        assert dict(slow.attributes or {})["error.type"] == "timeout"
        assert slow.status.status_code is StatusCode.ERROR
        assert _one(spans, "cascade.classify").status.status_code is StatusCode.UNSET
        assert "merchant secret" not in _text_of(spans)


class TestGateway:
    @staticmethod
    def _request() -> CompletionRequest:
        return CompletionRequest((Message("user", "x"),), {"type": "object"}, "schema-a")

    async def test_each_attempt_has_its_span_and_failures_keep_only_the_type(
        self, spans: InMemorySpanExporter
    ) -> None:
        provider = ScriptedProvider(
            [ProviderError("HTTP 500 body", retryable=True), {"ok": 1}], name="primary"
        )
        gateway = LlmGateway([provider], TokenBudget(1_000_000), backoff_s=0, max_retries=1)

        await gateway.complete(self._request())

        failed, succeeded = _named(spans, "llm.provider.call")
        assert dict(failed.attributes or {})["llm.attempt"] == 0
        assert dict(failed.attributes or {})["llm.retryable"] is True
        assert dict(failed.attributes or {})["error.type"] == "ProviderError"
        assert failed.status.status_code is StatusCode.ERROR
        assert dict(succeeded.attributes or {})["llm.attempt"] == 1
        assert succeeded.status.status_code is StatusCode.UNSET
        assert _one(spans, "llm.complete").status.status_code is StatusCode.UNSET
        assert "HTTP 500" not in _text_of(spans)

    async def test_unavailable_fails_the_call_span(self, spans: InMemorySpanExporter) -> None:
        gateway = LlmGateway([ScriptedProvider([])], TokenBudget(0), backoff_s=0)

        with pytest.raises(LlmUnavailableError):
            await gateway.complete(self._request())

        complete = _one(spans, "llm.complete")
        assert dict(complete.attributes or {})["error.type"] == "LlmUnavailableError"
        assert _named(spans, "llm.provider.call") == []

    async def test_coalesced_call_is_marked_and_makes_no_provider_call(
        self, spans: InMemorySpanExporter
    ) -> None:
        class Gated(ScriptedProvider):
            gate = asyncio.Event()

            async def complete(self, request: CompletionRequest) -> Any:
                await self.gate.wait()
                return await super().complete(request)

        provider = Gated([{"ok": 1}])
        gateway = LlmGateway([provider], TokenBudget(1_000_000), backoff_s=0)

        first = asyncio.create_task(gateway.complete(self._request()))
        await asyncio.sleep(0)
        second = asyncio.create_task(gateway.complete(self._request()))
        await asyncio.sleep(0)
        provider.gate.set()
        await asyncio.gather(first, second)

        flags = {
            dict(c.attributes or {}).get("llm.coalesced") for c in _named(spans, "llm.complete")
        }
        assert flags == {None, True}
        assert len(_named(spans, "llm.provider.call")) == 1


class TestInduction:
    async def test_a_proposal_is_one_trace_from_the_llm_to_the_event(
        self, spans: InMemorySpanExporter
    ) -> None:
        store, outbox = InMemorySkeletonStore(), InMemoryOutbox()
        store.submit([skeleton(n) for n in range(3)])
        answer = {"is_transaction": True, "type": "other", "direction": "debit"}
        gateway = LlmGateway([ScriptedProvider([answer])], TokenBudget(1_000_000), backoff_s=0)

        assert await TemplateProposer(store, outbox, gateway, k=3).run_once() == 1

        tried = _one(spans, "induction.propose")
        assert tried.attributes == {"induction.devices": 3, "induction.outcome": "proposed"}
        assert _parent_of(_one(spans, "llm.complete"), tried)
        (event,) = outbox.pending
        assert event.traceparent is not None
        assert tried.context is not None
        assert event.traceparent.split("-")[1:3] == [
            _hex_trace_id(tried),
            trace.format_span_id(tried.context.span_id),
        ]
        assert "برداشت" not in _text_of(spans)


class TestWorker:
    QUEUE = WorkQueue("ai.classify.jobs", CLASSIFY_JOB_REQUESTED)

    @staticmethod
    def _consumer(*outcomes: dict[str, Any]) -> tuple[Consumer, MagicMock]:
        gateway = LlmGateway([ScriptedProvider(outcomes)], TokenBudget(10_000_000), backoff_s=0)
        handlers, _ = build_handlers(SETTINGS, gateway, TrigramEmbedder())
        channel = MagicMock()
        channel.default_exchange.publish = AsyncMock()
        return Consumer(handlers, channel), channel

    @staticmethod
    def _message(body: bytes, headers: dict[str, Any] | None = None) -> MagicMock:
        message = MagicMock(body=body, headers=headers or {})
        message.ack = AsyncMock()
        message.nack = AsyncMock()
        return message

    @staticmethod
    def _job(traceparent: str | None = TRACEPARENT) -> CloudEvent:
        data = {
            "jobId": "j1",
            "items": [{"itemId": "1", "merchantText": "SNAPP", "direction": "DIRECTION_DEBIT"}],
        }
        return CloudEvent("e1", "core", CLASSIFY_JOB_REQUESTED, data, traceparent=traceparent)

    async def test_event_trace_continues_from_envelope_into_the_output(
        self, spans: InMemorySpanExporter
    ) -> None:
        """Across the outbox: the relay publishes later, outside the span of the event."""
        consumer, _ = self._consumer()
        message = self._message(self._job().to_json())
        exchange = MagicMock(publish=AsyncMock())

        await consumer.on_message(self.QUEUE, message)
        await OutboxRelay(consumer._handlers.outbox, publisher(exchange)).relay_once()

        event = _one(spans, "worker.event")
        publish = _one(spans, "worker.publish")
        assert event.kind is SpanKind.CONSUMER
        assert publish.kind is SpanKind.PRODUCER
        assert _hex_trace_id(event) == TRACE_ID
        assert event.parent is not None
        assert event.parent.is_remote
        attributes = dict(event.attributes or {})
        assert attributes["cloudevents.event_type"] == CLASSIFY_JOB_REQUESTED
        assert attributes["worker.outcome"] == "processed"
        assert _parent_of(_one(spans, "cascade.classify"), event)
        assert _parent_of(publish, event)
        message.ack.assert_awaited_once()

        published = exchange.publish.await_args.args[0]
        output = parse_event(published.body)
        assert output.traceparent is not None
        assert output.traceparent.split("-")[1] == TRACE_ID
        assert event.context is not None
        assert output.traceparent.split("-")[2] == trace.format_span_id(event.context.span_id)
        assert published.headers["traceparent"] == output.traceparent

    async def test_header_is_used_when_the_envelope_has_no_trace(
        self, spans: InMemorySpanExporter
    ) -> None:
        consumer, _ = self._consumer()
        message = self._message(
            self._job(traceparent=None).to_json(), headers={"traceparent": TRACEPARENT}
        )

        await consumer.on_message(self.QUEUE, message)

        assert _hex_trace_id(_one(spans, "worker.event")) == TRACE_ID

    async def test_invalid_event_is_a_failed_span_and_goes_to_the_dlq(
        self, spans: InMemorySpanExporter
    ) -> None:
        consumer, channel = self._consumer()
        message = self._message(b"not json", headers={"traceparent": TRACEPARENT})

        await consumer.on_message(self.QUEUE, message)

        event = _one(spans, "worker.event")
        assert _hex_trace_id(event) == TRACE_ID
        assert dict(event.attributes or {})["worker.outcome"] == "dead_lettered"
        assert dict(event.attributes or {})["error.type"] == "InvalidEventError"
        target = channel.default_exchange.publish.await_args.kwargs["routing_key"]
        assert target == "ai.classify.jobs.dlq"
        message.ack.assert_awaited_once()

    async def test_failed_processing_is_a_failed_span_and_is_retried(
        self, spans: InMemorySpanExporter, monkeypatch: pytest.MonkeyPatch
    ) -> None:
        consumer, channel = self._consumer()
        monkeypatch.setattr(
            consumer._handlers, "handle", AsyncMock(side_effect=RuntimeError("merchant secret"))
        )
        message = self._message(self._job().to_json(), headers={ATTEMPT_HEADER: 1})

        await consumer.on_message(self.QUEUE, message)

        event = _one(spans, "worker.event")
        attributes = dict(event.attributes or {})
        assert attributes["worker.outcome"] == "retried"
        assert attributes["worker.attempts"] == 1
        assert attributes["error.type"] == "RuntimeError"
        assert event.status.status_code is StatusCode.ERROR
        assert "merchant secret" not in _text_of(spans)
        retry = channel.default_exchange.publish.await_args
        assert retry.kwargs["routing_key"] == "ai.classify.jobs.retry.1m"
        assert retry.args[0].headers[ATTEMPT_HEADER] == 2
        assert parse_event(retry.args[0].body).traceparent == TRACEPARENT  # same trace next time


class TestLogs:
    @staticmethod
    def _record() -> Any:
        return logging.LogRecord("t", logging.INFO, "file.py", 1, "x", None, None)

    def test_json_log_inside_a_span_carries_its_trace_id(self, spans: InMemorySpanExporter) -> None:
        formatter = JsonFormatter("svc", "local")
        with span("s") as current:
            payload = json.loads(formatter.format(self._record()))

        assert payload["trace_id"] == trace.format_trace_id(current.get_span_context().trace_id)
        assert payload["span_id"] == trace.format_span_id(current.get_span_context().span_id)

    def test_json_log_outside_a_span_has_none(self) -> None:
        payload = json.loads(JsonFormatter("svc", "local").format(self._record()))

        assert "trace_id" not in payload


class _Collector(trace_service_pb2_grpc.TraceServiceServicer):
    def __init__(self) -> None:
        self.requests: list[trace_service_pb2.ExportTraceServiceRequest] = []

    def Export(  # noqa: N802 - name fixed by the generated base class
        self, request: trace_service_pb2.ExportTraceServiceRequest, context: Any
    ) -> trace_service_pb2.ExportTraceServiceResponse:
        self.requests.append(request)
        return trace_service_pb2.ExportTraceServiceResponse()


class TestExport:
    def test_spans_reach_a_collector_over_otlp(self) -> None:
        collector = _Collector()
        server = grpc.server(futures.ThreadPoolExecutor(max_workers=1))
        trace_service_pb2_grpc.add_TraceServiceServicer_to_server(collector, server)  # type: ignore[no-untyped-call]
        port = server.add_insecure_port("127.0.0.1:0")
        server.start()
        settings = Settings(
            _env_file=None, otlp_endpoint=f"http://127.0.0.1:{port}", environment="ci"
        )

        provider = build_tracer_provider(settings, "ai-api")
        with provider.get_tracer("t").start_as_current_span("exported"):
            pass
        provider.shutdown()
        server.stop(None)

        (request,) = collector.requests
        (resource_spans,) = request.resource_spans
        resource = {a.key: a.value.string_value for a in resource_spans.resource.attributes}
        assert resource["service.name"] == "ai-api"
        assert resource["deployment.environment.name"] == "ci"
        assert resource_spans.scope_spans[0].spans[0].name == "exported"

    def test_unreachable_collector_does_not_hang_shutdown(self) -> None:
        settings = Settings(_env_file=None, otlp_endpoint="http://127.0.0.1:9")
        provider = build_tracer_provider(settings, "ai-api", export_timeout_s=0.2)
        with provider.get_tracer("t").start_as_current_span("lost"):
            pass

        started = time.monotonic()
        provider.shutdown()

        assert time.monotonic() - started < 5

    def test_ratio_applies_to_new_traces_only(self) -> None:
        provider = build_tracer_provider(
            Settings(_env_file=None, otlp_endpoint="http://127.0.0.1:9", trace_sample_ratio=0.0),
            "ai-api",
            export_timeout_s=0.2,
        )
        tracer = provider.get_tracer("t")
        root = tracer.start_span("root")
        remote = trace.set_span_in_context(
            trace.NonRecordingSpan(
                trace.SpanContext(
                    int(TRACE_ID, 16),
                    0xB7AD6B7169203331,
                    is_remote=True,
                    trace_flags=trace.TraceFlags(trace.TraceFlags.SAMPLED),
                )
            )
        )
        child = tracer.start_span("child", context=remote)

        assert not root.get_span_context().trace_flags.sampled
        assert child.get_span_context().trace_flags.sampled
        provider.shutdown()


class TestNoEndpoint:
    def test_ids_exist_but_new_traces_are_not_sampled_and_nothing_exports(self) -> None:
        provider = build_tracer_provider(SETTINGS, "ai-api")
        started = provider.get_tracer("t").start_span("root")

        assert started.get_span_context().is_valid
        assert not started.get_span_context().trace_flags.sampled
        provider.shutdown()

    def test_sampled_upstream_trace_stays_sampled_downstream(self) -> None:
        provider = build_tracer_provider(SETTINGS, "ai-api")
        remote = trace.set_span_in_context(
            trace.NonRecordingSpan(
                trace.SpanContext(
                    int(TRACE_ID, 16),
                    0xB7AD6B7169203331,
                    is_remote=True,
                    trace_flags=trace.TraceFlags(trace.TraceFlags.SAMPLED),
                )
            )
        )

        child = provider.get_tracer("t").start_span("child", context=remote)

        assert child.get_span_context().trace_flags.sampled
        provider.shutdown()
