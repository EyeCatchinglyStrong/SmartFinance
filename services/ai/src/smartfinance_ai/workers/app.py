"""Composition root of the ``ai-worker`` role."""

import asyncio
import contextlib
import logging
import signal

from smartfinance_ai.config import Settings
from smartfinance_ai.healthcheck import liveness_path
from smartfinance_ai.induction import InMemorySkeletonStore, SkeletonStore, TemplateInducer
from smartfinance_ai.knowledge.dictionary import DictionaryStore
from smartfinance_ai.llm import LlmGateway
from smartfinance_ai.observability.metrics import start_metrics_server
from smartfinance_ai.observability.tracing import setup_tracing
from smartfinance_ai.pipeline.call_log import CallLogStore, run_call_log_flusher
from smartfinance_ai.retrieval import Embedder
from smartfinance_ai.runtime_config import follow_runtime_config
from smartfinance_ai.server.app import Components, build_components, follow_dictionary
from smartfinance_ai.storage import PostgresProcessedEvents
from smartfinance_ai.workers.consumer import run_consumer
from smartfinance_ai.workers.handlers import Handlers, InMemoryProcessedEvents, ProcessedEvents

logger = logging.getLogger(__name__)


def build_handlers(
    settings: Settings,
    gateway: LlmGateway | None = None,
    embedder: Embedder | None = None,
) -> tuple[Handlers, Components]:
    """A backfill has no client waiting on it, so its levels get the worker's longer timeout."""
    worker_settings = settings.model_copy(update={"level_timeout_s": settings.worker_timeout_s})
    components = build_components(worker_settings, gateway, embedder)

    skeletons: SkeletonStore
    processed: ProcessedEvents
    dictionary: DictionaryStore
    call_log: CallLogStore | None = None
    if components.storage is not None:
        call_log = components.storage.call_log
        skeletons = components.storage.skeletons
        dictionary = components.storage.dictionary
        processed = PostgresProcessedEvents(components.storage.database)
    else:
        skeletons = InMemorySkeletonStore()
        dictionary = components.dictionary
        processed = InMemoryProcessedEvents()

    inducer = TemplateInducer(
        skeletons, components.gateway, min_cluster=settings.induction_min_cluster
    )
    handlers = Handlers(
        components.cascade,
        components.aggregator,
        inducer,
        dictionary,
        processed,
        vote_retention_days=settings.vote_retention_days,
        skeleton_retention_days=settings.skeleton_retention_days,
        call_log=call_log,
        call_log_retention_days=settings.call_log_retention_days,
    )
    return handlers, components


async def run_worker(settings: Settings) -> None:
    if settings.rabbitmq_url is None:
        raise SystemExit("SF_AI_RABBITMQ_URL is not set")
    flush_traces = setup_tracing(settings, "ai-worker")
    handlers, components = build_handlers(settings)
    start_metrics_server(settings.metrics_port)

    stop = asyncio.Event()
    loop = asyncio.get_running_loop()
    for sig in (signal.SIGTERM, signal.SIGINT):
        with contextlib.suppress(NotImplementedError):  # e.g. Windows
            loop.add_signal_handler(sig, stop.set)

    # ai-api writes too (admin decisions), so this replica cannot rely on its own writes.
    follower = None
    if components.storage is not None:
        follower = asyncio.create_task(
            follow_dictionary(
                components.storage, components.dictionary, settings.dictionary_refresh_s
            )
        )
    flusher = None
    if components.call_log is not None:
        flusher = asyncio.create_task(
            run_call_log_flusher(components.call_log, settings.call_log_flush_s)
        )
    reloader = None
    if components.runtime is not None:
        reloader = asyncio.create_task(
            follow_runtime_config(components.runtime, settings.runtime_config_refresh_s)
        )

    try:
        await run_consumer(
            settings.rabbitmq_url.get_secret_value(),
            handlers,
            stop,
            prefetch=settings.worker_prefetch,
            liveness_file=liveness_path(),
        )
    finally:
        if follower is not None:
            follower.cancel()
        if reloader is not None:
            reloader.cancel()
        if flusher is not None:
            flusher.cancel()
        if components.call_log is not None:
            await asyncio.to_thread(components.call_log.flush)
        if components.storage is not None:
            components.storage.close()
        await asyncio.to_thread(flush_traces)
