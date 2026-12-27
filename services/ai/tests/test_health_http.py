"""Liveness and readiness over HTTP (001/T061, FR-052 and FR-057)."""

import json
import socket
import threading
import time
import urllib.error
import urllib.request
from collections.abc import Callable, Iterator

import pytest

from smartfinance_ai.health_http import HealthServer, database_check


def _get(port: int, path: str, method: str = "GET") -> tuple[int, str]:
    request = urllib.request.Request(f"http://127.0.0.1:{port}{path}", method=method)
    try:
        with urllib.request.urlopen(request, timeout=5) as reply:  # noqa: S310
            return reply.status, reply.read().decode()
    except urllib.error.HTTPError as exc:
        return exc.code, exc.read().decode()


def _unused_port() -> int:
    with socket.socket() as probe:
        probe.bind(("127.0.0.1", 0))
        port: int = probe.getsockname()[1]
        return port


Start = Callable[..., HealthServer]


@pytest.fixture
def start() -> Iterator[Start]:
    servers: list[HealthServer] = []

    def _start(**checks: Callable[[], bool]) -> HealthServer:
        server = HealthServer("127.0.0.1", 0)
        for name, check in checks.items():
            server.add_check(name, check)
        server.start()
        servers.append(server)
        return server

    yield _start
    for server in servers:
        server.stop()


def test_alive_whatever_the_dependencies_say(start: Start) -> None:
    port = start(database=lambda: False).port

    assert _get(port, "/healthz") == (200, '{"status":"alive"}')


def test_ready_without_a_database_configured(start: Start) -> None:
    status, body = _get(start().port, "/readyz")

    assert (status, json.loads(body)) == (200, {"status": "ready", "checks": {}})


def test_ready_when_every_check_passes(start: Start) -> None:
    status, body = _get(start(database=lambda: True, model=lambda: True).port, "/readyz")

    assert status == 200
    assert json.loads(body) == {"status": "ready", "checks": {"database": "ok", "model": "ok"}}


def test_not_ready_when_the_database_cannot_be_reached(start: Start) -> None:
    dsn = f"postgresql://sf_ai_app:s3cret@127.0.0.1:{_unused_port()}/smartfinance"

    status, body = _get(start(database=database_check(dsn)).port, "/readyz")

    assert (status, json.loads(body)) == (
        503,
        {"status": "not_ready", "checks": {"database": "fail"}},
    )
    for detail in ("127.0.0.1", "sf_ai_app", "s3cret", "postgres"):
        assert detail not in body


def test_a_check_that_raises_has_failed(start: Start) -> None:
    def broken() -> bool:
        raise RuntimeError("host db-1 refused")

    status, body = _get(start(database=broken).port, "/readyz")

    assert status == 503
    assert "db-1" not in body


def test_a_database_that_hangs_neither_blocks_nor_piles_up_threads(start: Start) -> None:
    release = threading.Event()
    entered = []

    def hangs() -> bool:
        entered.append(1)
        return release.wait(30)

    port = start(database=hangs).port
    started = time.monotonic()
    first, second = _get(port, "/readyz"), _get(port, "/readyz")
    alive = _get(port, "/healthz")
    elapsed = time.monotonic() - started
    release.set()

    assert (first[0], second[0], alive[0]) == (503, 503, 200)
    assert len(entered) == 1  # the second probe waited for the first check
    assert 2.0 <= elapsed < 4.0  # one second each


@pytest.mark.parametrize("path", ["/", "/metrics", "/health", "/healthz/", "/readyzz"])
def test_nothing_else_is_served(start: Start, path: str) -> None:
    status, body = _get(start().port, path)

    assert (status, body) == (404, "")


def test_other_methods_are_refused(start: Start) -> None:
    assert _get(start().port, "/healthz", "POST")[0] in (404, 501)


def test_probes_are_not_logged_and_the_stack_is_not_advertised(
    start: Start, capsys: pytest.CaptureFixture[str]
) -> None:
    port = start().port
    with urllib.request.urlopen(f"http://127.0.0.1:{port}/healthz", timeout=5) as reply:
        server_header = reply.headers["Server"]

    assert "Python" not in server_header
    assert capsys.readouterr().err == ""


def test_port_zero_in_the_settings_turns_it_off() -> None:
    assert HealthServer.for_port("127.0.0.1", 0) is None
