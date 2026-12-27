"""Liveness and readiness over HTTP, for probes inside the service network (001 FR-052).

``/healthz`` says that the process runs and looks at nothing else. ``/readyz`` says whether
it can do its work: one entry per dependency, by name and never with a host, a login, or an
error text. The bodies are the ones core-api's endpoints of the same names return.

This is the only HTTP this service speaks besides ``/metrics``, and neither port may be
published outside the network (FR-057, INV-4). The standard gRPC health service answers for
the RPCs; it does not follow the dependencies, because most classifications still work
without the database.

It runs on threads, not on the event loop: a loop that hangs must not also hang the probe
that is there to notice.
"""

import json
import logging
import threading
from collections.abc import Callable
from concurrent.futures import Future
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

import psycopg

logger = logging.getLogger(__name__)

CHECK_TIMEOUT_S = 1.0


def database_check(dsn: str) -> Callable[[], bool]:
    """A connection of its own: a pool that is only busy must not look like a dead database."""

    def check() -> bool:
        with psycopg.connect(dsn, connect_timeout=1, autocommit=True) as conn:
            conn.execute("SELECT 1")
        return True

    return check


class _Check:
    """At most one attempt at a time, so a dependency that hangs costs one thread, not one
    per probe. The attempt is given up on, not stopped: it ends when the dependency does."""

    def __init__(self, attempt: Callable[[], bool]) -> None:
        self._attempt = attempt
        self._lock = threading.Lock()
        self._running: Future[bool] | None = None

    def passes(self, timeout_s: float) -> bool:
        with self._lock:
            if self._running is None or self._running.done():
                self._running = self._start()
            running = self._running
        try:
            return running.result(timeout_s)
        except Exception:  # it raised, or it is still running
            return False

    def _start(self) -> Future[bool]:
        future: Future[bool] = Future()

        def run() -> None:
            try:
                future.set_result(self._attempt())
            except Exception as exc:
                future.set_exception(exc)

        threading.Thread(target=run, name="readiness-check", daemon=True).start()
        return future


class HealthServer:
    def __init__(self, host: str, port: int) -> None:
        """Port 0 takes any free one."""
        self._checks: dict[str, _Check] = {}
        health = self

        class Handler(BaseHTTPRequestHandler):
            server_version = "smartfinance-ai"
            sys_version = ""
            timeout = 5  # for a client that connects and says nothing

            def do_GET(self) -> None:
                if self.path == "/healthz":
                    self._reply(200, {"status": "alive"})
                elif self.path == "/readyz":
                    checks = health.check()
                    ready = all(checks.values())
                    self._reply(
                        200 if ready else 503,
                        {
                            "status": "ready" if ready else "not_ready",
                            "checks": {k: "ok" if ok else "fail" for k, ok in checks.items()},
                        },
                    )
                else:
                    self._reply(404, None)

            def _reply(self, status: int, body: dict[str, object] | None) -> None:
                content = b""
                self.send_response(status)
                if body is not None:
                    content = json.dumps(body, separators=(",", ":")).encode()
                    self.send_header("Content-Type", "application/json")
                self.send_header("Content-Length", str(len(content)))
                self.end_headers()
                self.wfile.write(content)

            def log_message(self, format: str, *args: object) -> None:
                """Probes come every few seconds and are not worth a line (FR-052)."""

        self._server = ThreadingHTTPServer((host, port), Handler)
        self._server.daemon_threads = True

    @classmethod
    def for_port(cls, host: str, port: int) -> "HealthServer | None":
        """As configured, where port 0 turns it off."""
        return cls(host, port) if port else None

    @property
    def port(self) -> int:
        return self._server.server_port

    def add_check(self, name: str, attempt: Callable[[], bool]) -> None:
        """``attempt`` runs on another thread and has a second; raising means it failed."""
        self._checks = {**self._checks, name: _Check(attempt)}

    def check(self) -> dict[str, bool]:
        return {name: check.passes(CHECK_TIMEOUT_S) for name, check in self._checks.items()}

    def start(self) -> None:
        threading.Thread(target=self._server.serve_forever, name="health-http", daemon=True).start()

    def stop(self) -> None:
        self._server.shutdown()
        self._server.server_close()
