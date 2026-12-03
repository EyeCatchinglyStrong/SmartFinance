"""Tests for DiagnosticsService.Ping over the real in-process gRPC server."""

from collections.abc import AsyncIterator

import grpc
import pytest
from grpc_health.v1 import health_pb2, health_pb2_grpc

from smartfinance.ai.v1 import diagnostics_pb2, diagnostics_pb2_grpc
from smartfinance_ai import __version__
from smartfinance_ai.config import Settings
from smartfinance_ai.server.app import build_components, build_server, set_serving


@pytest.fixture
async def diag_channel() -> AsyncIterator[grpc.aio.Channel]:
    settings = Settings(_env_file=None, retrieval_enabled=False)
    components = build_components(settings)
    server, health_servicer = build_server(components)
    port = server.add_insecure_port("127.0.0.1:0")
    await server.start()
    set_serving(health_servicer, True)
    async with grpc.aio.insecure_channel(f"127.0.0.1:{port}") as channel:
        yield channel
    await server.stop(None)


async def test_ping_echoes_message_and_request_id(diag_channel: grpc.aio.Channel) -> None:
    stub = diagnostics_pb2_grpc.DiagnosticsServiceStub(diag_channel)
    resp = await stub.Ping(
        diagnostics_pb2.PingRequest(message="hello"),
        metadata=(("x-request-id", "req-demo-123"),),
    )

    assert resp.message == "hello"
    assert resp.service_version == __version__
    assert resp.server_time.seconds > 0
    assert resp.observed_request_id == "req-demo-123"


async def test_ping_without_request_id_returns_empty_observed_id(
    diag_channel: grpc.aio.Channel,
) -> None:
    stub = diagnostics_pb2_grpc.DiagnosticsServiceStub(diag_channel)
    resp = await stub.Ping(diagnostics_pb2.PingRequest(message="ping"))

    assert resp.message == "ping"
    assert resp.observed_request_id == ""


async def test_ping_rejects_oversize_message(diag_channel: grpc.aio.Channel) -> None:
    stub = diagnostics_pb2_grpc.DiagnosticsServiceStub(diag_channel)
    with pytest.raises(grpc.aio.AioRpcError) as exc_info:
        await stub.Ping(diagnostics_pb2.PingRequest(message="a" * 257))
    assert exc_info.value.code() == grpc.StatusCode.INVALID_ARGUMENT


async def test_diagnostics_service_health_is_serving(diag_channel: grpc.aio.Channel) -> None:
    health_stub = health_pb2_grpc.HealthStub(diag_channel)
    resp = await health_stub.Check(
        health_pb2.HealthCheckRequest(service="smartfinance.ai.v1.DiagnosticsService")
    )
    assert resp.status == health_pb2.HealthCheckResponse.SERVING
