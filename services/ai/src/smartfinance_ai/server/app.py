"""Composition root: builds the cascade from settings and runs the gRPC server.

Level order is the cost order of ADR-0005: cache, dictionary, LLM. Retrieval (L4)
slots in between dictionary and LLM when it lands.
"""

import asyncio
import contextlib
import logging
import signal
from dataclasses import dataclass

import grpc
from grpc_health.v1 import health, health_pb2, health_pb2_grpc

from smartfinance.ai.v1 import classifier_pb2_grpc, knowledge_pb2_grpc
from smartfinance_ai.config import Settings
from smartfinance_ai.knowledge import load_taxonomy
from smartfinance_ai.knowledge.dictionary import MerchantDictionary, load_seed
from smartfinance_ai.llm import LlmGateway, build_gateway
from smartfinance_ai.pipeline import Cascade, ClassificationLevel, Thresholds
from smartfinance_ai.pipeline.cache_level import CacheLevel, InMemoryPredictionCache
from smartfinance_ai.pipeline.dictionary_level import DictionaryLevel
from smartfinance_ai.pipeline.llm_level import LlmLevel
from smartfinance_ai.server.services import ClassifierService, KnowledgeService

logger = logging.getLogger(__name__)

SERVICE_NAMES = (
    "smartfinance.ai.v1.ClassifierService",
    "smartfinance.ai.v1.KnowledgeService",
)


@dataclass(frozen=True)
class Components:
    cascade: Cascade
    dictionary: MerchantDictionary
    gateway: LlmGateway


def build_components(settings: Settings, gateway: LlmGateway | None = None) -> Components:
    taxonomy = load_taxonomy(1)

    dictionary = MerchantDictionary(taxonomy)
    seeded = load_seed(dictionary)
    logger.info("dictionary loaded", extra={"entries": seeded, "version": dictionary.version})

    gateway = gateway if gateway is not None else build_gateway(settings)
    levels: list[ClassificationLevel] = [
        CacheLevel(
            InMemoryPredictionCache(settings.cache_max_entries, settings.cache_ttl_s),
            namespace=settings.cache_namespace,
            taxonomy_version=taxonomy.version,
        ),
        DictionaryLevel(dictionary, settings.dictionary_confidence),
        LlmLevel(gateway, taxonomy, batch_size=settings.llm_batch_size),
    ]
    if not gateway.enabled:
        logger.warning("no LLM provider configured; cascade runs without the LLM level")

    cascade = Cascade(
        levels,
        taxonomy,
        Thresholds(auto=settings.t_auto, suggest=settings.t_suggest),
        max_batch_items=settings.max_batch_items,
        level_timeout_s=settings.level_timeout_s,
    )
    return Components(cascade, dictionary, gateway)


def build_server(components: Components) -> tuple[grpc.aio.Server, health.HealthServicer]:
    server = grpc.aio.server()
    classifier_pb2_grpc.add_ClassifierServiceServicer_to_server(
        ClassifierService(components.cascade), server
    )
    knowledge_pb2_grpc.add_KnowledgeServiceServicer_to_server(
        KnowledgeService(components.dictionary), server
    )
    health_servicer = health.HealthServicer()
    health_pb2_grpc.add_HealthServicer_to_server(health_servicer, server)
    return server, health_servicer


def set_serving(health_servicer: health.HealthServicer, serving: bool) -> None:
    status = (
        health_pb2.HealthCheckResponse.SERVING
        if serving
        else health_pb2.HealthCheckResponse.NOT_SERVING
    )
    for name in ("", *SERVICE_NAMES):
        health_servicer.set(name, status)


async def serve(settings: Settings, *, shutdown_grace_s: float = 5.0) -> None:
    """Run until SIGTERM/SIGINT, then drain: report NOT_SERVING, finish in-flight calls."""
    components = build_components(settings)
    server, health_servicer = build_server(components)
    address = f"{settings.grpc_host}:{settings.grpc_port}"
    server.add_insecure_port(address)  # TLS terminates at the mesh/ingress (§11.4)

    await server.start()
    set_serving(health_servicer, True)
    logger.info("grpc server started", extra={"address": address})

    stop = asyncio.Event()
    loop = asyncio.get_running_loop()
    for sig in (signal.SIGTERM, signal.SIGINT):
        with contextlib.suppress(NotImplementedError):  # e.g. Windows
            loop.add_signal_handler(sig, stop.set)

    await stop.wait()
    logger.info("shutting down", extra={"grace_s": shutdown_grace_s})
    set_serving(health_servicer, False)
    await server.stop(shutdown_grace_s)
