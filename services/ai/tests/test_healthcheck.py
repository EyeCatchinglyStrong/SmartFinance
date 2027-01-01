"""Container probes for both roles (specs/002 T006, contracts §3).

``ai-service`` answers the standard gRPC health protocol, so its probe is a Check call.
``ai-worker`` serves nothing, so liveness is a heartbeat file the consume loop refreshes
only while the AMQP connection is up: a worker whose connection died stops touching it
and the probe starts failing, which is what makes ``restart: always`` act.
"""

import asyncio
import os
import socket
import tempfile
import time
from collections.abc import Iterator
from concurrent import futures
from pathlib import Path

import grpc
import pytest
from grpc_health.v1 import health, health_pb2, health_pb2_grpc

from smartfinance_ai.__main__ import main
from smartfinance_ai.healthcheck import (
    LIVENESS_MAX_AGE_S,
    check_liveness,
    liveness_path,
    probe_grpc,
    run_liveness_heartbeat,
    touch_liveness,
)


def _free_port() -> int:
    with socket.socket() as sock:
        sock.bind(("127.0.0.1", 0))
        return int(sock.getsockname()[1])


@pytest.fixture
def unused_port() -> int:
    return _free_port()


@pytest.fixture
def health_server() -> Iterator[tuple[int, health.HealthServicer]]:
    """A gRPC server answering the health protocol, as ``serve`` leaves it: SERVING."""
    port = _free_port()
    server = grpc.server(futures.ThreadPoolExecutor(max_workers=2))
    servicer = health.HealthServicer()
    servicer.set("", health_pb2.HealthCheckResponse.SERVING)
    health_pb2_grpc.add_HealthServicer_to_server(servicer, server)
    server.add_insecure_port(f"127.0.0.1:{port}")
    server.start()
    try:
        yield port, servicer
    finally:
        server.stop(None).wait()


class TestLivenessFile:
    def test_defaults_to_a_file_in_the_temp_directory(
        self, monkeypatch: pytest.MonkeyPatch
    ) -> None:
        monkeypatch.delenv("SF_AI_WORKER_LIVENESS_FILE", raising=False)

        assert liveness_path() == Path(tempfile.gettempdir()) / "ai-worker.alive"

    def test_the_setting_overrides_it(
        self, monkeypatch: pytest.MonkeyPatch, tmp_path: Path
    ) -> None:
        wanted = tmp_path / "alive"
        monkeypatch.setenv("SF_AI_WORKER_LIVENESS_FILE", str(wanted))

        assert liveness_path() == wanted

    def test_a_missing_file_is_not_alive(self, tmp_path: Path) -> None:
        assert check_liveness(tmp_path / "never-written") is False

    def test_a_fresh_file_is_alive(self, tmp_path: Path) -> None:
        path = tmp_path / "alive"
        touch_liveness(path)

        assert check_liveness(path) is True

    def test_a_stale_file_is_not_alive(self, tmp_path: Path) -> None:
        path = tmp_path / "alive"
        touch_liveness(path)
        old = time.time() - LIVENESS_MAX_AGE_S - 1
        os.utime(path, (old, old))

        assert check_liveness(path) is False

    def test_the_file_is_not_group_or_world_readable(self, tmp_path: Path) -> None:
        path = tmp_path / "alive"
        touch_liveness(path)

        assert path.stat().st_mode & 0o077 == 0


class _Connection:
    """Stands in for aio_pika's robust connection, which reconnects on its own."""

    def __init__(self, *, connected: bool) -> None:
        self.connected = asyncio.Event()
        if connected:
            self.connected.set()


class TestHeartbeat:
    async def test_it_touches_the_file_while_connected(self, tmp_path: Path) -> None:
        path = tmp_path / "alive"
        task = asyncio.create_task(
            run_liveness_heartbeat(_Connection(connected=True), path, every_s=0.01)
        )
        await asyncio.sleep(0.05)
        task.cancel()

        assert check_liveness(path) is True

    async def test_a_disconnected_worker_stops_being_refreshed(self, tmp_path: Path) -> None:
        path = tmp_path / "alive"
        connection = _Connection(connected=True)
        task = asyncio.create_task(run_liveness_heartbeat(connection, path, every_s=0.01))
        await asyncio.sleep(0.05)

        connection.connected.clear()
        await asyncio.sleep(0.2)  # a write that was already on its way may still land
        touched_at = path.stat().st_mtime
        await asyncio.sleep(0.05)
        task.cancel()

        # Still there, but no longer refreshed: it ages out and the probe starts failing.
        assert path.stat().st_mtime == touched_at

    async def test_it_waits_for_a_connection_that_is_not_up_yet(self, tmp_path: Path) -> None:
        path = tmp_path / "alive"
        task = asyncio.create_task(
            run_liveness_heartbeat(_Connection(connected=False), path, every_s=0.01)
        )
        await asyncio.sleep(0.05)
        task.cancel()

        assert path.exists() is False


class TestGrpcProbe:
    def test_a_serving_server_passes(
        self, health_server: tuple[int, health.HealthServicer]
    ) -> None:
        port, _ = health_server

        assert probe_grpc("127.0.0.1", port, timeout_s=2.0) is True

    def test_a_draining_server_fails(
        self, health_server: tuple[int, health.HealthServicer]
    ) -> None:
        port, servicer = health_server
        servicer.set("", health_pb2.HealthCheckResponse.NOT_SERVING)

        assert probe_grpc("127.0.0.1", port, timeout_s=2.0) is False

    def test_nothing_listening_fails(self, unused_port: int) -> None:
        assert probe_grpc("127.0.0.1", unused_port, timeout_s=1.0) is False


class TestCli:
    def test_the_default_role_probes_grpc(
        self, health_server: tuple[int, health.HealthServicer], monkeypatch: pytest.MonkeyPatch
    ) -> None:
        port, _ = health_server
        monkeypatch.setenv("SF_AI_GRPC_PORT", str(port))

        assert main(["healthcheck"]) == 0

    def test_it_fails_when_the_server_is_not_there(
        self, unused_port: int, monkeypatch: pytest.MonkeyPatch
    ) -> None:
        monkeypatch.setenv("SF_AI_GRPC_PORT", str(unused_port))

        assert main(["healthcheck"]) == 1

    def test_the_worker_role_reads_the_liveness_file(
        self, tmp_path: Path, monkeypatch: pytest.MonkeyPatch
    ) -> None:
        path = tmp_path / "alive"
        monkeypatch.setenv("SF_AI_WORKER_LIVENESS_FILE", str(path))

        assert main(["healthcheck", "--worker"]) == 1

        touch_liveness(path)

        assert main(["healthcheck", "--worker"]) == 0

    def test_it_prints_nothing_when_healthy(
        self,
        health_server: tuple[int, health.HealthServicer],
        monkeypatch: pytest.MonkeyPatch,
        capsys: pytest.CaptureFixture[str],
    ) -> None:
        port, _ = health_server
        monkeypatch.setenv("SF_AI_GRPC_PORT", str(port))

        main(["healthcheck"])

        captured = capsys.readouterr()
        assert captured.out == ""
        assert captured.err == ""
