"""RabbitMQ topology and the consume loop (architecture §10.3).

::

    sf.events (topic) ──> ai.feedback ──> handler ──> Postgres ──> outbox relay ──> sf.events
                             ^   │ transient failure
                             │   ├──> ai.feedback.retry.10s ─┐
                             │   ├──> ai.feedback.retry.1m  ─┤ message TTL, then
                             │   └──> ai.feedback.retry.10m ─┤ back to ai.feedback
                             └───────────────────────────────┘
                                 │ attempts exhausted, or invalid
                                 └──> ai.feedback.dlq  (depth > 0 raises an alert)

``ai.classify.jobs`` and ``ai.user_deleted`` look the same. core-worker declares this
layout too (``services/core/internal/infrastructure/rabbitmq/topology.go``), and RabbitMQ
refuses a queue declared twice with different arguments, so the two have to agree.

A message is acknowledged after its transaction committed, or after its copy is confirmed
in a retry or dead-letter queue. A crash at any point means redelivery, never loss. Message
bodies are never logged.
"""

import asyncio
import logging
from collections.abc import Callable, Coroutine, Mapping
from dataclasses import dataclass
from datetime import UTC, datetime
from functools import partial
from pathlib import Path
from typing import Any

import aio_pika
from aio_pika.abc import (
    AbstractChannel,
    AbstractExchange,
    AbstractIncomingMessage,
    AbstractQueue,
    AbstractRobustConnection,
)
from aio_pika.exceptions import ChannelInvalidStateError
from opentelemetry import trace
from opentelemetry.trace import SpanKind

from smartfinance_ai.healthcheck import run_liveness_heartbeat
from smartfinance_ai.observability.metrics import CONSUMER_LAG, WORKER_EVENTS
from smartfinance_ai.observability.tracing import extract_context, mark_failed, span
from smartfinance_ai.workers.events import (
    CLASSIFY_JOB_COMPLETED,
    CLASSIFY_JOB_REQUESTED,
    CONTENT_TYPE,
    DICTIONARY_UPDATED,
    EXCHANGE,
    FEEDBACK_SUBMITTED,
    TEMPLATE_PROPOSED,
    USER_DELETED,
    CloudEvent,
    InvalidEventError,
    parse_event,
)
from smartfinance_ai.workers.handlers import Handlers
from smartfinance_ai.workers.outbox_relay import BrokerUnavailableError, OutboxRelay

logger = logging.getLogger(__name__)

ATTEMPT_HEADER = "x-attempt"
MAX_ATTEMPTS = 5
PUBLISH_TIMEOUT_S = 10.0
# How long a stopping worker waits for the events under way, and then for the outbox. The two
# together stay below the 10 s after which `docker stop` kills it. Neither loses anything:
# an unfinished event is delivered again, an unpublished one is still in the outbox.
FINISH_S = 6.0
DRAIN_S = 3.0

# (name, delay in ms) of retry 1, 2, 3, and every later one.
RETRY_DELAYS = (("10s", 10_000), ("1m", 60_000), ("10m", 600_000))


@dataclass(frozen=True, slots=True)
class WorkQueue:
    name: str
    routing_key: str

    @property
    def dead_letter(self) -> str:
        return f"{self.name}.dlq"

    def retry(self, delay: str) -> str:
        return f"{self.name}.retry.{delay}"

    def after_failure(self, failures: int) -> str:
        """Where a message that has now failed this many times goes."""
        if failures >= MAX_ATTEMPTS:
            return self.dead_letter
        return self.retry(RETRY_DELAYS[min(failures, len(RETRY_DELAYS)) - 1][0])


CONSUMED = (
    WorkQueue("ai.classify.jobs", CLASSIFY_JOB_REQUESTED),
    WorkQueue("ai.feedback", FEEDBACK_SUBMITTED),
    WorkQueue("ai.user_deleted", USER_DELETED),
)
# Core's queues for what this service publishes. Declared here as well, so an answer has
# somewhere to wait when this worker starts before core-worker ever has.
PRODUCED = (
    WorkQueue("core.classify.results", CLASSIFY_JOB_COMPLETED),
    WorkQueue("core.dictionary.updated", DICTIONARY_UPDATED),
    WorkQueue("core.template.proposed", TEMPLATE_PROPOSED),
)

# Until December 2026 this worker read one queue of its own, which core did not know.
_FORMER_QUEUE = "ai.worker"


@dataclass(frozen=True)
class Topology:
    exchange: AbstractExchange
    queues: Mapping[WorkQueue, AbstractQueue]


async def declare_topology(channel: AbstractChannel) -> Topology:
    exchange = await channel.declare_exchange(EXCHANGE, aio_pika.ExchangeType.TOPIC, durable=True)
    queues = {}
    for spec in (*CONSUMED, *PRODUCED):
        queues[spec] = await channel.declare_queue(spec.name, durable=True)
        for delay, delay_ms in RETRY_DELAYS:
            await channel.declare_queue(
                spec.retry(delay),
                durable=True,
                arguments={
                    "x-message-ttl": delay_ms,
                    "x-dead-letter-exchange": "",  # default exchange routes by queue name
                    "x-dead-letter-routing-key": spec.name,
                },
            )
        await channel.declare_queue(spec.dead_letter, durable=True)
        # Bound last: a message can only arrive once there is somewhere for it to fail to.
        await queues[spec].bind(exchange, spec.routing_key)
    return Topology(exchange, queues)


async def retire_former_queue(channel: AbstractChannel) -> None:
    """Drop the old shared queue, which would otherwise collect a copy of every event for
    ever. Nothing is lost with it: core declares its own layout before it publishes, so
    whatever waits there waits in ``CONSUMED`` too. The dead letters stay for a person."""
    for name in (_FORMER_QUEUE, *(f"{_FORMER_QUEUE}.retry.{delay}" for delay, _ in RETRY_DELAYS)):
        await channel.queue_delete(name)


class Consumer:
    """Handles messages of every queue; ``finish`` waits for the ones under way."""

    def __init__(self, handlers: Handlers, channel: AbstractChannel) -> None:
        self._handlers = handlers
        self._channel = channel
        self._under_way = 0
        self._idle = asyncio.Event()
        self._idle.set()

    async def finish(self) -> None:
        await self._idle.wait()

    async def on_message(self, queue: WorkQueue, message: AbstractIncomingMessage) -> None:
        self._under_way += 1
        self._idle.clear()
        try:
            await self._on_message(queue, message)
        finally:
            self._under_way -= 1
            if not self._under_way:
                self._idle.set()

    async def _on_message(self, queue: WorkQueue, message: AbstractIncomingMessage) -> None:
        failures = _failures(message)
        event: CloudEvent | InvalidEventError
        try:
            event = parse_event(message.body)
        except InvalidEventError as exc:
            event = exc
        attributes: dict[str, str | int] = {
            "messaging.system": "rabbitmq",
            "messaging.operation.type": "process",
            "messaging.destination.name": queue.name,
            "worker.attempts": failures,
        }
        if isinstance(event, CloudEvent):
            attributes |= {"cloudevents.event_type": event.type, "cloudevents.event_id": event.id}
            if not failures:
                _measure_lag(queue, event)
        with span(
            "worker.event",
            kind=SpanKind.CONSUMER,
            attributes=attributes,
            context=extract_context(_trace_carrier(message, event)),
        ) as current:
            outcome = await self._handle(queue, message, failures, event)
            current.set_attribute("worker.outcome", outcome)
            # The routing key of the queue, not of the message: a retry arrives with the
            # queue's name as its key. Either way a bound set of labels.
            WORKER_EVENTS.labels(queue.routing_key, outcome).inc()
            await message.ack()

    async def _handle(
        self,
        queue: WorkQueue,
        message: AbstractIncomingMessage,
        failures: int,
        event: CloudEvent | InvalidEventError,
    ) -> str:
        """Everything but the ack. Returns the outcome."""
        try:
            if isinstance(event, InvalidEventError):
                raise event
            return "processed" if await self._handlers.handle(event) else "duplicate"
        except InvalidEventError as exc:
            mark_failed(trace.get_current_span(), type(exc).__name__)
            logger.warning("event dead-lettered", extra={"queue": queue.name, "reason": str(exc)})
            await self._send_to(queue.dead_letter, message, failures)
            return "dead_lettered"
        except asyncio.CancelledError:
            await message.nack(requeue=True)
            raise
        except Exception as exc:
            mark_failed(trace.get_current_span(), type(exc).__name__)
            failures += 1
            target = queue.after_failure(failures)
            logger.warning(
                "event processing failed",
                extra={"attempt": failures, "error": type(exc).__name__, "next": target},
                exc_info=exc,
            )
            await self._send_to(target, message, failures)
            return "dead_lettered" if target == queue.dead_letter else "retried"

    async def _send_to(self, queue: str, message: AbstractIncomingMessage, failures: int) -> None:
        copy = aio_pika.Message(
            message.body,
            content_type=message.content_type,
            delivery_mode=aio_pika.DeliveryMode.PERSISTENT,
            message_id=message.message_id,
            headers={**(message.headers or {}), ATTEMPT_HEADER: failures},
        )
        await self._channel.default_exchange.publish(copy, routing_key=queue)


def _measure_lag(queue: WorkQueue, event: CloudEvent) -> None:
    try:
        waited = datetime.now(UTC) - datetime.fromisoformat(event.time)
    except (ValueError, TypeError):  # no time, or one without a time zone
        return
    CONSUMER_LAG.labels(queue.routing_key).observe(max(waited.total_seconds(), 0.0))


def _failures(message: AbstractIncomingMessage) -> int:
    value = (message.headers or {}).get(ATTEMPT_HEADER, 0)
    return value if isinstance(value, int) else 0


def _trace_carrier(
    message: AbstractIncomingMessage, event: CloudEvent | InvalidEventError
) -> dict[str, str]:
    """The envelope's trace context (§10.3), or the AMQP header's (§13) if it has none."""
    envelope = event.traceparent if isinstance(event, CloudEvent) else None
    for traceparent in (envelope, (message.headers or {}).get("traceparent")):
        if traceparent and isinstance(traceparent, str):
            return {"traceparent": traceparent}
    return {}


def publisher(exchange: AbstractExchange) -> Callable[[CloudEvent], Coroutine[Any, Any, None]]:
    """What the outbox relay publishes with. Returns once the broker has the event.

    The channel must raise for a message no queue is bound for (``on_return_raises``). That
    and a refusal are the event's problem. A lost connection is not.
    """

    async def publish(event: CloudEvent) -> None:
        headers: dict[str, Any] = {"traceparent": event.traceparent} if event.traceparent else {}
        message = aio_pika.Message(
            event.to_json(),
            content_type=CONTENT_TYPE,
            delivery_mode=aio_pika.DeliveryMode.PERSISTENT,
            message_id=event.id,
            headers=headers,
        )
        attributes = {
            "messaging.system": "rabbitmq",
            "messaging.operation.type": "send",
            "messaging.destination.name": EXCHANGE,
            "cloudevents.event_type": event.type,
            "cloudevents.event_id": event.id,
        }
        with span(
            "worker.publish",
            kind=SpanKind.PRODUCER,
            attributes=attributes,
            context=extract_context(headers),
        ):
            try:
                await exchange.publish(message, routing_key=event.type, timeout=PUBLISH_TIMEOUT_S)
            except (ConnectionError, TimeoutError, ChannelInvalidStateError) as exc:
                raise BrokerUnavailableError(type(exc).__name__) from exc

    return publish


async def connect(url: str) -> AbstractRobustConnection:
    return await aio_pika.connect_robust(url)


async def run_consumer(
    url: str,
    handlers: Handlers,
    stop: asyncio.Event,
    *,
    prefetch: int = 8,
    purge_every_s: float = 3600.0,
    liveness_file: Path | None = None,
) -> None:
    """Consume and relay until ``stop`` is set. Messages under way finish and their results
    go out; unstarted ones stay queued.

    ``prefetch`` is per queue. ``liveness_file`` is refreshed while the connection is up:
    that is the worker's container probe, since the worker serves nothing to call.
    """
    connection = await connect(url)
    async with connection:
        channel = await connection.channel(publisher_confirms=True, on_return_raises=True)
        await channel.set_qos(prefetch_count=prefetch)
        topology = await declare_topology(channel)
        await retire_former_queue(channel)

        relay_channel = await connection.channel(publisher_confirms=True, on_return_raises=True)
        relay = OutboxRelay(
            handlers.outbox,
            publisher(await relay_channel.get_exchange(EXCHANGE)),
            drain_s=DRAIN_S,
        )
        relay_stop = asyncio.Event()
        relaying = asyncio.create_task(relay.run(relay_stop))
        background = [asyncio.create_task(_purge_loop(handlers, purge_every_s))]
        if liveness_file is not None:
            background.append(
                asyncio.create_task(run_liveness_heartbeat(connection, liveness_file))
            )

        consumer = Consumer(handlers, channel)
        tags = {
            spec: await topology.queues[spec].consume(partial(consumer.on_message, spec))
            for spec in CONSUMED
        }
        logger.info(
            "worker consuming", extra={"queues": [q.name for q in CONSUMED], "prefetch": prefetch}
        )
        await stop.wait()

        logger.info("worker stopping")
        for task in background:
            task.cancel()
        for spec, tag in tags.items():
            await topology.queues[spec].cancel(tag)
        try:
            async with asyncio.timeout(FINISH_S):
                await consumer.finish()
        except TimeoutError:
            logger.warning("stopping with events under way; they will be redelivered")
        # Last, so it takes the results of the events that just finished along.
        relay_stop.set()
        await relaying


async def _purge_loop(handlers: Handlers, every_s: float) -> None:
    while True:
        try:
            purged = await asyncio.to_thread(handlers.purge_expired)
            logger.info("retention purge", extra=purged)
        except Exception:
            logger.exception("retention purge failed")
        await asyncio.sleep(every_s)
