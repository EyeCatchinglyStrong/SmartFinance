"""Every log line of an RPC carries the caller's ids (001/T085, FR-050 and FR-051)."""

import json
import logging
from collections.abc import AsyncIterator, Iterator

import grpc
import pytest

from smartfinance.ai.v1 import diagnostics_pb2, diagnostics_pb2_grpc
from smartfinance_ai.log import JsonFormatter
from smartfinance_ai.observability.request_context import current_request_id
from smartfinance_ai.server.interceptors import RequestContextInterceptor, TracingInterceptor

_REQUEST_ID = "019377a5-1234-7123-8456-123456789abc"
_TRACE_ID = "4bf92f3577b34da6a3ce929d0e0e4736"
_METADATA = (
    ("x-request-id", _REQUEST_ID),
    ("traceparent", f"00-{_TRACE_ID}-00f067aa0ba902b7-01"),
)

logger = logging.getLogger("smartfinance_ai.tests.context")


class Servicer(diagnostics_pb2_grpc.DiagnosticsServiceServicer):
    async def Ping(  # noqa: N802
        self,
        request: diagnostics_pb2.PingRequest,
        context: grpc.aio.ServicerContext[
            diagnostics_pb2.PingRequest, diagnostics_pb2.PingResponse
        ],
    ) -> diagnostics_pb2.PingResponse:
        logger.info("in the servicer")
        if request.message == "fail":
            raise RuntimeError("unexpected")
        return diagnostics_pb2.PingResponse(observed_request_id=current_request_id())


class Lines(logging.Handler):
    """Formats at once, as the real handler does: the ids are gone after the call."""

    def __init__(self) -> None:
        super().__init__()
        self.setFormatter(JsonFormatter("ai-api", "ci"))
        self.payloads: list[dict[str, object]] = []

    def emit(self, record: logging.LogRecord) -> None:
        self.payloads.append(json.loads(self.format(record)))


@pytest.fixture
def lines() -> Iterator[Lines]:
    handler = Lines()
    root = logging.getLogger()
    level = root.level
    root.addHandler(handler)
    root.setLevel(logging.INFO)
    yield handler
    root.setLevel(level)
    root.removeHandler(handler)


@pytest.fixture
async def stub() -> AsyncIterator["diagnostics_pb2_grpc.DiagnosticsServiceAsyncStub"]:
    server = grpc.aio.server(interceptors=[RequestContextInterceptor(), TracingInterceptor()])
    diagnostics_pb2_grpc.add_DiagnosticsServiceServicer_to_server(Servicer(), server)
    port = server.add_insecure_port("127.0.0.1:0")
    await server.start()
    async with grpc.aio.insecure_channel(f"127.0.0.1:{port}") as channel:
        yield diagnostics_pb2_grpc.DiagnosticsServiceStub(channel)
    await server.stop(None)


async def test_a_line_from_the_servicer_has_both_ids(
    stub: "diagnostics_pb2_grpc.DiagnosticsServiceAsyncStub", lines: Lines
) -> None:
    await stub.Ping(diagnostics_pb2.PingRequest(), metadata=_METADATA)

    (line,) = lines.payloads
    assert line["request_id"] == _REQUEST_ID
    assert line["trace_id"] == _TRACE_ID


async def test_so_does_the_line_grpc_writes_about_an_escaped_exception(
    stub: "diagnostics_pb2_grpc.DiagnosticsServiceAsyncStub", lines: Lines
) -> None:
    with pytest.raises(grpc.aio.AioRpcError):
        await stub.Ping(diagnostics_pb2.PingRequest(message="fail"), metadata=_METADATA)

    failure = lines.payloads[-1]
    assert failure["level"] == "ERROR"
    assert "RuntimeError" in str(failure["exc"])
    assert failure["request_id"] == _REQUEST_ID
    assert failure["trace_id"] == _TRACE_ID


async def test_ids_do_not_leak_into_the_next_call(
    stub: "diagnostics_pb2_grpc.DiagnosticsServiceAsyncStub", lines: Lines
) -> None:
    await stub.Ping(diagnostics_pb2.PingRequest(), metadata=_METADATA)
    response = await stub.Ping(diagnostics_pb2.PingRequest())

    assert response.observed_request_id == ""
    assert "request_id" not in lines.payloads[-1]
    assert lines.payloads[-1].get("trace_id") != _TRACE_ID


@pytest.mark.parametrize("value", ["short", "x" * 65, "has space in it", "a;b;c;d;e;f"])
async def test_only_ids_core_could_have_sent_are_taken(
    stub: "diagnostics_pb2_grpc.DiagnosticsServiceAsyncStub", value: str
) -> None:
    response = await stub.Ping(diagnostics_pb2.PingRequest(), metadata=(("x-request-id", value),))

    assert response.observed_request_id == ""
