"""Container probes for both roles (specs/002 T006, contracts §3).

The two deployables need different questions answered:

``ai-service``
    Serves gRPC, so the probe is a Check call against the standard health protocol on
    loopback. It reports NOT_SERVING while draining, which is exactly when the
    container should stop receiving work.

``ai-worker``
    Serves nothing, so there is nothing to call. Liveness is a heartbeat file that the
    consume loop refreshes only while the AMQP connection is up. A worker whose process
    is alive but whose connection died stops refreshing it, the file ages out, and the
    probe starts failing — which is what makes ``restart: always`` act. Probing
    ``/metrics`` instead would only prove the Prometheus thread is alive.

Both exit 0 when healthy, 1 otherwise, and print nothing on success, same as core's
``api healthcheck`` and ``worker healthcheck``.
"""

import asyncio
import logging
import os
import tempfile
import time
from pathlib import Path
from typing import Protocol

import grpc
from grpc_health.v1 import health_pb2, health_pb2_grpc

logger = logging.getLogger(__name__)

# Mirrors core-worker: refresh far more often than the probe's patience, so one slow
# cycle never looks like a dead worker.
HEARTBEAT_INTERVAL_S = 10.0
LIVENESS_MAX_AGE_S = 30.0

LIVENESS_FILENAME = "ai-worker.alive"
PROBE_TIMEOUT_S = 2.0


class Connection(Protocol):
    """What this module needs of aio_pika's robust connection, which reconnects itself."""

    connected: asyncio.Event


def liveness_path() -> Path:
    """``SF_AI_WORKER_LIVENESS_FILE``, or a file in the temp directory.

    Read from the environment rather than ``Settings``: the probe runs as its own short
    process in a container that may be unhealthy precisely because configuration does
    not load, and it should still be able to answer.
    """
    configured = os.environ.get("SF_AI_WORKER_LIVENESS_FILE")
    if configured:
        return Path(configured)
    return Path(tempfile.gettempdir()) / LIVENESS_FILENAME


def touch_liveness(path: Path) -> None:
    """Create the file if needed and set its modification time to now."""
    path.parent.mkdir(parents=True, exist_ok=True)
    path.touch(mode=0o600, exist_ok=True)
    # touch() leaves the mode of a file that already exists alone, so set it either way.
    path.chmod(0o600)
    now = time.time()
    os.utime(path, (now, now))


def check_liveness(path: Path, max_age_s: float = LIVENESS_MAX_AGE_S) -> bool:
    """True when the file exists and was refreshed within ``max_age_s``."""
    try:
        age = time.time() - path.stat().st_mtime
    except OSError:
        return False
    return age <= max_age_s


def probe_grpc(host: str, port: int, timeout_s: float = PROBE_TIMEOUT_S) -> bool:
    """True when the local gRPC server reports SERVING for the whole server ("")."""
    try:
        with grpc.insecure_channel(f"{host}:{port}") as channel:
            reply = health_pb2_grpc.HealthStub(channel).Check(
                health_pb2.HealthCheckRequest(service=""), timeout=timeout_s
            )
    except grpc.RpcError:
        return False
    return bool(reply.status == health_pb2.HealthCheckResponse.SERVING)


def _is_connected(connection: Connection) -> bool:
    return connection.connected.is_set()


async def run_liveness_heartbeat(
    connection: Connection,
    path: Path,
    *,
    every_s: float = HEARTBEAT_INTERVAL_S,
) -> None:
    """Refresh the worker's liveness file while the AMQP connection is up.

    Never raises on a write failure that is the caller's problem to survive: a full or
    read-only filesystem is reported by the probe failing, not by killing the consumer.
    """
    while True:
        if _is_connected(connection):
            try:
                await asyncio.to_thread(touch_liveness, path)
            except OSError:
                # The probe failing is the right outcome; say why in the log.
                logger.warning("liveness file not written", extra={"path": str(path)})
        await asyncio.sleep(every_s)
