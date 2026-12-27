"""``serve`` from start to SIGTERM (001/T064 and T065)."""

import asyncio
import json
import os
import signal
import socket
import urllib.error
import urllib.request
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager
from typing import Any

import grpc
import pytest

from smartfinance.ai.v1 import diagnostics_pb2, diagnostics_pb2_grpc
from smartfinance_ai.config import Settings
from smartfinance_ai.server.app import serve
from smartfinance_ai.server.services import DiagnosticsService


def _unused_port() -> int:
    with socket.socket() as probe:
        probe.bind(("127.0.0.1", 0))
        port: int = probe.getsockname()[1]
        return port


def _readyz(port: int) -> tuple[int, dict[str, Any]]:
    try:
        with urllib.request.urlopen(f"http://127.0.0.1:{port}/readyz", timeout=5) as reply:
            return reply.status, json.loads(reply.read())
    except urllib.error.HTTPError as exc:
        return exc.code, json.loads(exc.read())
    except OSError:
        return 0, {}


async def _until_ready(port: int) -> dict[str, Any]:
    for _ in range(200):
        status, body = await asyncio.to_thread(_readyz, port)
        if status == 200:
            return body
        await asyncio.sleep(0.05)
    raise AssertionError(f"never ready: {status} {body}")


@asynccontextmanager
async def _running(**overrides: Any) -> AsyncIterator[tuple[Settings, "asyncio.Task[None]"]]:
    settings = Settings(
        _env_file=None,
        grpc_host="127.0.0.1",
        grpc_port=_unused_port(),
        health_port=_unused_port(),
        metrics_port=0,
        **{"retrieval_enabled": False, **overrides},
    )
    task = asyncio.create_task(serve(settings))
    try:
        yield settings, task
    finally:
        if not task.done():
            os.kill(os.getpid(), signal.SIGTERM)
        await asyncio.wait_for(task, 15)


async def test_ready_once_the_grpc_server_listens() -> None:
    async with _running() as (settings, _):
        assert await _until_ready(settings.health_port) == {
            "status": "ready",
            "checks": {"grpc": "ok"},
        }


async def test_a_call_in_flight_finishes_after_sigterm(monkeypatch: pytest.MonkeyPatch) -> None:
    entered = asyncio.Event()

    async def slow(*_: object) -> diagnostics_pb2.PingResponse:
        entered.set()
        await asyncio.sleep(1)
        return diagnostics_pb2.PingResponse(message="done")

    monkeypatch.setattr(DiagnosticsService, "Ping", slow)

    async with _running() as (settings, task):
        await _until_ready(settings.health_port)
        async with grpc.aio.insecure_channel(f"127.0.0.1:{settings.grpc_port}") as channel:
            stub = diagnostics_pb2_grpc.DiagnosticsServiceStub(channel)
            call = stub.Ping(diagnostics_pb2.PingRequest())
            pending = asyncio.ensure_future(call)
            await entered.wait()

            os.kill(os.getpid(), signal.SIGTERM)
            await asyncio.sleep(0.2)
            status, body = await asyncio.to_thread(_readyz, settings.health_port)

            assert (status, body) == (503, {"status": "not_ready", "checks": {"grpc": "fail"}})
            assert not task.done()
            assert (await pending).message == "done"
        await asyncio.wait_for(asyncio.shield(task), 5)


async def test_not_ready_while_the_embedding_model_is_missing(tmp_path: object) -> None:
    """The service still answers from its other levels, but 007 FR-030 calls that not ready."""
    async with _running(retrieval_enabled=True, embedding_model_dir=tmp_path) as (settings, _):
        for _attempt in range(200):
            status, body = await asyncio.to_thread(_readyz, settings.health_port)
            if body.get("checks", {}).get("grpc") == "ok":
                break
            await asyncio.sleep(0.05)

    assert status == 503
    assert body["checks"] == {"grpc": "ok", "model": "fail"}
