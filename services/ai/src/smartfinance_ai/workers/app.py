"""Composition root of the ``ai-worker`` role."""

import asyncio
import contextlib
import logging
import signal

from smartfinance_ai.config import Settings
from smartfinance_ai.healthcheck import liveness_path
from smartfinance_ai.induction.propose import TemplateProposer, run_proposer
from smartfinance_ai.llm import LlmGateway
from smartfinance_ai.observability.errors import setup_error_tracking
from smartfinance_ai.observability.metrics import start_metrics_server
from smartfinance_ai.observability.tracing import setup_tracing
from smartfinance_ai.pipeline.call_log import run_call_log_flusher
from smartfinance_ai.retrieval import Embedder
from smartfinance_ai.runtime_config import follow_runtime_config
from smartfinance_ai.server.app import Components, build_components, follow_dictionary
from smartfinance_ai.workers.consumer import run_consumer
from smartfinance_ai.workers.handlers import Handlers, InMemoryProcessedEvents
from smartfinance_ai.workers.outbox_relay import InMemoryOutbox, Outbox

logger = logging.getLogger(__name__)


def build_handlers(
    settings: Settings,
    gateway: LlmGateway | None = None,
    embedder: Embedder | None = None,
) -> tuple[Handlers, Components]:
    """A backfill has no client waiting on it, so its levels get the worker's longer timeout."""
    worker_settings = settings.model_copy(update={"level_timeout_s": settings.worker_timeout_s})
    components = build_components(worker_settings, gateway, embedder)

    storage = components.storage
    if storage is None:
        handlers = Handlers(
            components.cascade,
            components.aggregator,
            components.skeletons,
            InMemoryProcessedEvents(),
            InMemoryOutbox(),
            vote_retention_days=settings.vote_retention_days,
            skeleton_retention_days=settings.skeleton_retention_days,
        )
    else:
        handlers = Handlers(
            components.cascade,
            components.aggregator,
            components.skeletons,
            storage.processed,
            storage.outbox,
            transaction=storage.database.transaction,
            vote_retention_days=settings.vote_retention_days,
            skeleton_retention_days=settings.skeleton_retention_days,
            call_log=storage.call_log,
            call_log_retention_days=settings.call_log_retention_days,
        )
    return handlers, components


def build_proposer(components: Components, outbox: Outbox) -> TemplateProposer:
    storage = components.storage
    return TemplateProposer(
        components.skeletons,
        outbox,
        components.gateway,
        k=components.induction_min_devices,
        transaction=contextlib.nullcontext if storage is None else storage.database.transaction,
    )


async def run_worker(settings: Settings) -> None:
    if settings.rabbitmq_url is None:
        raise SystemExit("SF_AI_RABBITMQ_URL is not set")
    flush_traces = setup_tracing(settings, "ai-worker")
    flush_errors = setup_error_tracking(settings, "ai-worker")
    handlers, components = build_handlers(settings)
    start_metrics_server(settings.metrics_port)

    stop = asyncio.Event()
    loop = asyncio.get_running_loop()
    for sig in (signal.SIGTERM, signal.SIGINT):
        with contextlib.suppress(NotImplementedError):  # e.g. Windows
            loop.add_signal_handler(sig, stop.set)

    proposer = build_proposer(components, handlers.outbox)
    periodic = [run_proposer(proposer, settings.induction_interval_s)]
    if components.storage is not None:
        # ai-api writes too (admin decisions), so this replica cannot rely on its own writes.
        periodic.append(
            follow_dictionary(
                components.storage, components.dictionary, settings.dictionary_refresh_s
            )
        )
    if components.call_log is not None:
        periodic.append(run_call_log_flusher(components.call_log, settings.call_log_flush_s))
    if components.runtime is not None:
        periodic.append(
            follow_runtime_config(components.runtime, settings.runtime_config_refresh_s)
        )
    tasks = [asyncio.create_task(loop) for loop in periodic]

    try:
        await run_consumer(
            settings.rabbitmq_url.get_secret_value(),
            handlers,
            stop,
            prefetch=settings.worker_prefetch,
            liveness_file=liveness_path(),
        )
    finally:
        for task in tasks:
            task.cancel()
        if components.call_log is not None:
            await asyncio.to_thread(components.call_log.flush)
        if components.storage is not None:
            components.storage.close()
        await asyncio.to_thread(flush_traces)
        await asyncio.to_thread(flush_errors)
