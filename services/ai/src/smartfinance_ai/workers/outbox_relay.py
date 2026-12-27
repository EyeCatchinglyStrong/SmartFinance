"""Transactional outbox: publish what was committed, and only that (ADR-0007, FR-036).

A handler writes its events in the transaction that holds the rest of its work. This relay
publishes them afterwards. A crash can therefore repeat a message, with the same id, but
never lose one, and never announce something that was rolled back.
"""

import asyncio
import contextlib
import logging
from collections.abc import Callable, Coroutine, Sequence
from concurrent.futures import CancelledError
from datetime import datetime
from typing import Any, Protocol

from smartfinance_ai.workers.events import CloudEvent

logger = logging.getLogger(__name__)

# The same numbers as core's relay (backend-architecture §5.2).
POLL_S = 0.5
BATCH = 100
MAX_PUBLISH_ATTEMPTS = 5
DRAIN_S = 10.0
MAX_BACKOFF_S = 30.0

Publish = Callable[[CloudEvent], None]


class BrokerUnavailableError(ConnectionError):
    """Nothing is wrong with the event. It waits, and the try does not count."""


class Outbox(Protocol):
    def add(self, events: Sequence[CloudEvent]) -> None:
        """Part of the caller's transaction."""
        ...

    def relay(self, publish: Publish, limit: int) -> int:
        """Publish up to ``limit`` waiting events, oldest first. Returns how many went out.

        ``publish`` raising ``BrokerUnavailableError`` ends the batch and is passed on. Any
        other exception counts against that event, which is given up on after
        ``MAX_PUBLISH_ATTEMPTS``, and the batch goes on.
        """
        ...

    def purge_published_before(self, cutoff: datetime) -> int: ...


class InMemoryOutbox:
    """For tests and local runs. ``storage.PostgresOutbox`` is the production one."""

    def __init__(self) -> None:
        self.pending: list[CloudEvent] = []
        self.failed: list[CloudEvent] = []
        self._attempts: dict[str, int] = {}

    def add(self, events: Sequence[CloudEvent]) -> None:
        self.pending += events

    def relay(self, publish: Publish, limit: int) -> int:
        published = 0
        for event in self.pending[:limit]:
            try:
                publish(event)
            except BrokerUnavailableError:
                raise
            except Exception as exc:
                attempts = self._attempts.get(event.id, 0) + 1
                self._attempts[event.id] = attempts
                log_refused(event, attempts, exc)
                if attempts < MAX_PUBLISH_ATTEMPTS:
                    continue
                self.failed.append(event)
            else:
                published += 1
            self.pending.remove(event)
        return published

    def purge_published_before(self, cutoff: datetime) -> int:
        return 0


def log_refused(event: CloudEvent, attempts: int, exc: Exception) -> None:
    given_up = attempts >= MAX_PUBLISH_ATTEMPTS
    logger.log(
        logging.ERROR if given_up else logging.WARNING,
        "outbox event given up on" if given_up else "outbox event refused",
        extra={"event_type": event.type, "attempt": attempts, "error": type(exc).__name__},
    )


class OutboxRelay:
    def __init__(
        self,
        outbox: Outbox,
        publish: Callable[[CloudEvent], Coroutine[Any, Any, None]],
        *,
        poll_s: float = POLL_S,
        batch: int = BATCH,
        drain_s: float = DRAIN_S,
    ) -> None:
        self._outbox = outbox
        self._publish = publish
        self._poll_s = poll_s
        self._batch = batch
        self._drain_s = drain_s

    async def relay_once(self) -> int:
        """One batch. The outbox blocks on the database, so it runs in a thread and comes
        back to this loop for each publish."""
        loop = asyncio.get_running_loop()

        def publish(event: CloudEvent) -> None:
            try:
                asyncio.run_coroutine_threadsafe(self._publish(event), loop).result()
            except CancelledError as exc:  # the process is stopping
                raise BrokerUnavailableError("stopping") from exc

        return await asyncio.to_thread(self._outbox.relay, publish, self._batch)

    async def run(self, stop: asyncio.Event) -> None:
        """Relay until ``stop`` is set, then drain what was committed just before."""
        wait_s = self._poll_s
        while not stop.is_set():
            try:
                full = await self.relay_once() >= self._batch
                wait_s = 0.0 if full else self._poll_s
            except Exception as exc:
                wait_s = min(max(wait_s, self._poll_s) * 2, MAX_BACKOFF_S)
                logger.warning(
                    "outbox relay failed",
                    extra={"error": type(exc).__name__, "retry_in_s": wait_s},
                )
            with contextlib.suppress(TimeoutError):
                await asyncio.wait_for(stop.wait(), wait_s)
        await self._drain()

    async def _drain(self) -> None:
        try:
            async with asyncio.timeout(self._drain_s):
                while await self.relay_once():
                    pass
        except Exception as exc:
            # Whatever is left is in the database and goes out after the next start.
            logger.warning("outbox not drained", extra={"error": type(exc).__name__})
