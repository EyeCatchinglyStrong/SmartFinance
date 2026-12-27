"""Tests for DiagnosticsService.Ping over the real in-process gRPC server."""

from collections.abc import AsyncIterator

import grpc
import pytest
from grpc_health.v1 import health_pb2, health_pb2_grpc
from grpc_reflection.v1alpha import reflection_pb2, reflection_pb2_grpc

from smartfinance.ai.v1 import diagnostics_pb2, diagnostics_pb2_grpc
from smartfinance_ai import __version__
from smartfinance_ai.config import Settings
from smartfinance_ai.server.app import SERVICE_NAMES, build_components, build_server, set_serving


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


async def test_the_limit_counts_bytes_not_characters(diag_channel: grpc.aio.Channel) -> None:
    """A Persian letter takes two."""
    stub = diagnostics_pb2_grpc.DiagnosticsServiceStub(diag_channel)

    assert (await stub.Ping(diagnostics_pb2.PingRequest(message="س" * 128))).message == "س" * 128
    with pytest.raises(grpc.aio.AioRpcError) as exc_info:
        await stub.Ping(diagnostics_pb2.PingRequest(message="س" * 129))
    assert exc_info.value.code() == grpc.StatusCode.INVALID_ARGUMENT


async def test_diagnostics_service_health_is_serving(diag_channel: grpc.aio.Channel) -> None:
    health_stub = health_pb2_grpc.HealthStub(diag_channel)
    resp = await health_stub.Check(
        health_pb2.HealthCheckRequest(service="smartfinance.ai.v1.DiagnosticsService")
    )
    assert resp.status == health_pb2.HealthCheckResponse.SERVING


async def _listed_services(*, reflection: bool) -> set[str]:
    components = build_components(Settings(_env_file=None, retrieval_enabled=False))
    server, _ = build_server(components, reflection=reflection)
    port = server.add_insecure_port("127.0.0.1:0")
    await server.start()
    try:
        async with grpc.aio.insecure_channel(f"127.0.0.1:{port}") as channel:
            replies = reflection_pb2_grpc.ServerReflectionStub(channel).ServerReflectionInfo(
                iter([reflection_pb2.ServerReflectionRequest(list_services="")])
            )
            return {s.name async for r in replies for s in r.list_services_response.service}
    finally:
        await server.stop(None)


async def test_reflection_lists_every_service() -> None:
    assert await _listed_services(reflection=True) >= set(SERVICE_NAMES)


async def test_reflection_is_off_unless_asked_for() -> None:
    with pytest.raises(grpc.aio.AioRpcError) as exc_info:
        await _listed_services(reflection=False)
    assert exc_info.value.code() == grpc.StatusCode.UNIMPLEMENTED
