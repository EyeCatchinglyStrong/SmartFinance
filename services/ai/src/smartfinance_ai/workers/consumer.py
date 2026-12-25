"""RabbitMQ topology and the consume loop (architecture §10.3).

::

    sf.events (topic) ──> ai.worker ──> handler
                             ^   │ transient failure
                             │   ├──> ai.worker.retry.10s ─┐
                             │   ├──> ai.worker.retry.1m  ─┤ message TTL, then
                             │   └──> ai.worker.retry.10m ─┤ back to ai.worker
                             └─────────────────────────────┘
                                 │ attempts exhausted, or invalid
                                 └──> ai.worker.dlq  (depth > 0 raises an alert)

Every step that can lose a message happens before the ack: outputs and retries are
published with publisher confirms first, so a crash at any point means redelivery,
never loss. Message bodies are never logged.
"""

import asyncio
import logging
from dataclasses import dataclass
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
from opentelemetry import trace
from opentelemetry.trace import SpanKind

from smartfinance_ai.healthcheck import run_liveness_heartbeat
from smartfinance_ai.observability.metrics import WORKER_EVENTS
from smartfinance_ai.observability.tracing import extract_context, mark_failed, span
from smartfinance_ai.workers.events import (
    CONSUMED,
    CONTENT_TYPE,
    CloudEvent,
    InvalidEventError,
    parse_event,
)
from smartfinance_ai.workers.handlers import Handlers

logger = logging.getLogger(__name__)

EXCHANGE = "sf.events"
QUEUE = "ai.worker"
DEAD_LETTER_QUEUE = "ai.worker.dlq"
ATTEMPTS_HEADER = "x-sf-attempts"
MAX_ATTEMPTS = 5

# (queue, delay) of retry 1, 2, 3, and every later one.
RETRY_TIERS = (
    (f"{QUEUE}.retry.10s", 10_000),
    (f"{QUEUE}.retry.1m", 60_000),
    (f"{QUEUE}.retry.10m", 600_000),
)


@dataclass(frozen=True)
class Topology:
    exchange: AbstractExchange
    queue: AbstractQueue


async def declare_topology(channel: AbstractChannel) -> Topology:
    exchange = await channel.declare_exchange(EXCHANGE, aio_pika.ExchangeType.TOPIC, durable=True)
    queue = await channel.declare_queue(QUEUE, durable=True)
    for routing_key in CONSUMED:
        await queue.bind(exchange, routing_key)
    await channel.declare_queue(DEAD_LETTER_QUEUE, durable=True)
    for name, delay_ms in RETRY_TIERS:
        await channel.declare_queue(
            name,
            durable=True,
            arguments={
                "x-message-ttl": delay_ms,
                "x-dead-letter-exchange": "",  # default exchange routes by queue name
                "x-dead-letter-routing-key": QUEUE,
            },
        )
    return Topology(exchange, queue)


def retry_queue(attempts_so_far: int) -> str | None:
    """Where a message that has now failed this many times waits; None if it is done for."""
    if attempts_so_far >= MAX_ATTEMPTS:
        return None
    return RETRY_TIERS[min(attempts_so_far, len(RETRY_TIERS)) - 1][0]


class Consumer:
    def __init__(
        self,
        handlers: Handlers,
        channel: AbstractChannel,
        topology: Topology,
    ) -> None:
        self._handlers = handlers
        self._channel = channel
        self._topology = topology

    async def on_message(self, message: AbstractIncomingMessage) -> None:
        attempts = _attempts(message)
        event: CloudEvent | InvalidEventError
        try:
            event = parse_event(message.body)
        except InvalidEventError as exc:
            event = exc
        attributes: dict[str, str | int] = {
            "messaging.system": "rabbitmq",
            "messaging.operation.type": "process",
            "messaging.destination.name": QUEUE,
            "worker.attempts": attempts,
        }
        if isinstance(event, CloudEvent):
            attributes |= {"cloudevents.event_type": event.type, "cloudevents.event_id": event.id}
        with span(
            "worker.event",
            kind=SpanKind.CONSUMER,
            attributes=attributes,
            context=extract_context(_trace_carrier(message, event)),
        ) as current:
            current.set_attribute("worker.outcome", await self._handle(message, attempts, event))
            await message.ack()

    async def _handle(
        self,
        message: AbstractIncomingMessage,
        attempts: int,
        parsed: CloudEvent | InvalidEventError,
    ) -> str:
        """Everything but the ack. Returns the outcome."""
        try:
            if isinstance(parsed, InvalidEventError):
                raise parsed
            event = parsed
            if attempts > 0 or message.redelivered:
                # See Handlers._feedback: a redelivery re-announces a dictionary change.
                event = _with_redelivery_flag(event)
            outputs = await self._handlers.outputs_of(event)
            for output in outputs:
                await self._publish(output)
            await self._handlers.mark_done(event)
            WORKER_EVENTS.labels(event.type, "processed").inc()
            return "processed"
        except InvalidEventError as exc:
            mark_failed(trace.get_current_span(), type(exc).__name__)
            # The type label comes from the routing key: a bound, known value.
            WORKER_EVENTS.labels(message.routing_key or "", "dead_lettered").inc()
            logger.warning("event dead-lettered", extra={"reason": str(exc)})
            await self._send_to(DEAD_LETTER_QUEUE, message, attempts)
            return "dead_lettered"
        except asyncio.CancelledError:
            await message.nack(requeue=True)
            raise
        except Exception as exc:
            mark_failed(trace.get_current_span(), type(exc).__name__)
            return await self._retry(message, attempts, exc)

    async def _retry(self, message: AbstractIncomingMessage, attempts: int, exc: Exception) -> str:
        failed = attempts + 1
        target = retry_queue(failed)
        outcome = "retried" if target else "dead_lettered"
        WORKER_EVENTS.labels(message.routing_key or "", outcome).inc()
        logger.warning(
            "event processing failed",
            extra={"attempt": failed, "error": type(exc).__name__, "next": target or "dlq"},
            exc_info=exc,
        )
        await self._send_to(target or DEAD_LETTER_QUEUE, message, failed)
        return outcome

    async def _send_to(self, queue: str, message: AbstractIncomingMessage, attempts: int) -> None:
        copy = aio_pika.Message(
            message.body,
            content_type=message.content_type,
            delivery_mode=aio_pika.DeliveryMode.PERSISTENT,
            headers={**(message.headers or {}), ATTEMPTS_HEADER: attempts},
        )
        await self._channel.default_exchange.publish(copy, routing_key=queue)

    async def _publish(self, event: CloudEvent) -> None:
        headers: dict[str, Any] = {"traceparent": event.traceparent} if event.traceparent else {}
        attributes = {
            "messaging.system": "rabbitmq",
            "messaging.operation.type": "send",
            "messaging.destination.name": EXCHANGE,
            "cloudevents.event_type": event.type,
            "cloudevents.event_id": event.id,
        }
        with span("worker.publish", kind=SpanKind.PRODUCER, attributes=attributes):
            await self._topology.exchange.publish(
                aio_pika.Message(
                    event.to_json(),
                    content_type=CONTENT_TYPE,
                    delivery_mode=aio_pika.DeliveryMode.PERSISTENT,
                    message_id=event.id,
                    headers=headers,
                ),
                routing_key=event.type,
            )


def _attempts(message: AbstractIncomingMessage) -> int:
    value = (message.headers or {}).get(ATTEMPTS_HEADER, 0)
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


def _with_redelivery_flag(event: CloudEvent) -> CloudEvent:
    return CloudEvent(
        event.id,
        event.source,
        event.type,
        {**event.data, "_redelivered": True},
        event.time,
        event.traceparent,
    )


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
    """Consume until ``stop`` is set. In-flight messages finish; unstarted ones stay queued.

    ``liveness_file`` is refreshed while the connection is up: that is the worker's
    container probe, since the worker serves nothing to call.
    """
    connection = await connect(url)
    async with connection:
        channel = await connection.channel(publisher_confirms=True)
        await channel.set_qos(prefetch_count=prefetch)
        topology = await declare_topology(channel)
        consumer = Consumer(handlers, channel, topology)
        tag = await topology.queue.consume(consumer.on_message)
        purger = asyncio.create_task(_purge_loop(handlers, purge_every_s))
        heartbeat = None
        if liveness_file is not None:
            heartbeat = asyncio.create_task(run_liveness_heartbeat(connection, liveness_file))
        logger.info("worker consuming", extra={"queue": QUEUE, "prefetch": prefetch})
        await stop.wait()
        logger.info("worker stopping")
        purger.cancel()
        if heartbeat is not None:
            heartbeat.cancel()
        await topology.queue.cancel(tag)


async def _purge_loop(handlers: Handlers, every_s: float) -> None:
    while True:
        try:
            purged = await asyncio.to_thread(handlers.purge_expired)
            logger.info("retention purge", extra=purged)
        except Exception:
            logger.exception("retention purge failed")
        await asyncio.sleep(every_s)
