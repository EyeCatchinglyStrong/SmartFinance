"""Composition root: builds the cascade from settings and runs the gRPC server.

Level order is ADR-0005's: dictionary, cache, retrieval, LLM. The dictionary comes
before the cache because it is authoritative: a dictionary change has to take effect
at once, and an answer it can give never needs caching.
"""

import asyncio
import contextlib
import logging
import signal
import threading
from dataclasses import dataclass

import grpc
from grpc_health.v1 import health, health_pb2, health_pb2_grpc
from grpc_reflection.v1alpha.reflection import SERVICE_NAME as REFLECTION_NAME
from grpc_reflection.v1alpha.reflection import enable_server_reflection

from smartfinance.ai.v1 import (
    admin_pb2_grpc,
    classifier_pb2_grpc,
    diagnostics_pb2_grpc,
    knowledge_pb2_grpc,
    voice_pb2_grpc,
)
from smartfinance_ai.config import Settings
from smartfinance_ai.health_http import HealthServer, database_check
from smartfinance_ai.induction.servicer import TemplateInductionService
from smartfinance_ai.induction.store import InMemorySkeletonStore, SkeletonStore
from smartfinance_ai.knowledge import Taxonomy, load_taxonomy
from smartfinance_ai.knowledge.dictionary import (
    DictionaryStore,
    MerchantDictionary,
    load_seed,
    seed_pairs,
)
from smartfinance_ai.knowledge.taxonomy import FALLBACK_ID
from smartfinance_ai.learning import FeedbackAggregator, InMemoryLearningStore, LearningStore
from smartfinance_ai.learning.feedback import Listener
from smartfinance_ai.learning.indexer import RetrievalIndexer
from smartfinance_ai.llm import LlmGateway, build_gateway
from smartfinance_ai.normalization import merchant_key
from smartfinance_ai.observability.errors import setup_error_tracking
from smartfinance_ai.observability.metrics import DICTIONARY_VERSION, start_metrics_server
from smartfinance_ai.observability.tracing import setup_tracing
from smartfinance_ai.pipeline import Cascade, ClassificationLevel, Level, Thresholds
from smartfinance_ai.pipeline.cache_level import (
    CacheLevel,
    InMemoryPredictionCache,
    PredictionCache,
)
from smartfinance_ai.pipeline.calibration import (
    LLM_PRIOR,
    RETRIEVAL_PRIOR,
    Calibrator,
    load_calibration,
)
from smartfinance_ai.pipeline.call_log import CallLog, run_call_log_flusher
from smartfinance_ai.pipeline.dictionary_level import DictionaryLevel
from smartfinance_ai.pipeline.llm_level import LlmLevel
from smartfinance_ai.pipeline.retrieval_level import RetrievalLevel
from smartfinance_ai.prompts import load_prompt
from smartfinance_ai.quality import Targets
from smartfinance_ai.rag import HelpAssistant, load_articles
from smartfinance_ai.retrieval import (
    MULTILINGUAL_E5_SMALL,
    Embedder,
    InMemoryVectorIndex,
    OnnxEmbedder,
    VectorIndex,
    index_pairs,
    missing_files,
)
from smartfinance_ai.runtime_config import (
    RuntimeConfig,
    cache_namespace,
    fingerprint,
    follow_runtime_config,
    read_effective_settings,
)
from smartfinance_ai.search import LedgerQueryInterpreter, SemanticSearch
from smartfinance_ai.server.interceptors import RequestContextInterceptor, TracingInterceptor
from smartfinance_ai.server.services import (
    ClassifierService,
    DiagnosticsService,
    KnowledgeAdminService,
    KnowledgeService,
    QualityService,
    VoiceLabelService,
)
from smartfinance_ai.storage import PgVectorIndex, RedisPredictionCache, Storage, open_storage
from smartfinance_ai.voice.cache import VoiceResultCache
from smartfinance_ai.voice.merchants import CatalogMerchantResolver
from smartfinance_ai.voice.resolver import VoiceLabelResolver
from smartfinance_ai.voice.transcribe import (
    MAX_AUDIO_BYTES,
    OpenAICompatTranscriber,
    vocabulary_prompt,
)

logger = logging.getLogger(__name__)

# A voice request carries a recording and up to 25 rows in one message; every other request
# is a few KB. Anything larger than this is not a client.
MAX_REQUEST_BYTES = MAX_AUDIO_BYTES + (256 << 10)
# Part of a level's timeout the LLM level may use, so finished batches are still collected.
LLM_LEVEL_SHARE = 0.9

SERVICE_NAMES = (
    "smartfinance.ai.v1.ClassifierService",
    "smartfinance.ai.v1.DiagnosticsService",
    "smartfinance.ai.v1.KnowledgeService",
    "smartfinance.ai.v1.KnowledgeAdminService",
    "smartfinance.ai.v1.VoiceLabelService",
    "smartfinance.ai.v1.TemplateInductionService",
    "smartfinance.ai.v1.QualityService",
)


@dataclass(frozen=True)
class Components:
    cascade: Cascade
    dictionary: MerchantDictionary
    gateway: LlmGateway
    aggregator: FeedbackAggregator
    skeletons: SkeletonStore
    induction_min_devices: int
    quality_targets: Targets
    retrieval: RetrievalLevel | None = None
    storage: Storage | None = None
    search: SemanticSearch | None = None
    interpreter: LedgerQueryInterpreter | None = None
    assistant: HelpAssistant | None = None
    voice: VoiceLabelResolver | None = None
    runtime: RuntimeConfig | None = None
    # Flushed only by `serve` and `worker`, so offline runs such as evals write nothing.
    call_log: CallLog | None = None


def build_retrieval_level(
    settings: Settings,
    taxonomy: Taxonomy,
    embedder: Embedder | None = None,
    calibrator: Calibrator = RETRIEVAL_PRIOR,
    storage: Storage | None = None,
    dictionary: MerchantDictionary | None = None,
) -> RetrievalLevel | None:
    """L4 seeded from the curated merchant seed, or None if disabled or model absent.

    A seed merchant keeps the category it has in ``dictionary`` now: an admin's decision on
    it must survive this rebuild at every restart.
    """
    if not settings.retrieval_enabled:
        return None
    if embedder is None:
        spec, directory = MULTILINGUAL_E5_SMALL, settings.embedding_model_dir
        missing = missing_files(spec, directory)
        if missing:
            logger.warning(
                "embedding model missing; cascade runs without the retrieval level",
                extra={"dir": str(directory), "missing": missing},
            )
            return None
        embedder = OnnxEmbedder(spec, directory, threads=settings.embedding_threads)

    pairs = seed_pairs(taxonomy.version)
    if dictionary is not None:
        pairs = [
            (name, dictionary.lookup(merchant_key(name)) or category) for name, category in pairs
        ]
    if settings.retrieval_label_anchors:
        pairs += label_anchors(taxonomy)
    index: VectorIndex
    if storage is not None:
        index = PgVectorIndex(storage.database, embedder.model_id, embedder.dim)
        index.drop_other_models()
    else:
        index = InMemoryVectorIndex(embedder.dim)
    indexed = index_pairs(index, embedder, pairs)
    logger.info("retrieval index built", extra={"entries": indexed, "model": embedder.model_id})
    return RetrievalLevel(embedder, index, taxonomy, k=settings.retrieval_k, calibrator=calibrator)


def label_anchors(taxonomy: Taxonomy) -> list[tuple[str, str]]:
    """Leaf labels in both languages as index entries ("کافه" → food.cafe).

    The fallback category is left out: "other" is not something to match against.
    """
    return [
        (label, c.id)
        for c in taxonomy.leaves()
        if c.id != FALLBACK_ID
        for label in (c.label_fa, c.label_en)
    ]


def _build_cache(settings: Settings) -> PredictionCache:
    if settings.redis_url is not None:
        return RedisPredictionCache(settings.redis_url.get_secret_value(), settings.cache_ttl_s)
    return InMemoryPredictionCache(settings.cache_max_entries, settings.cache_ttl_s)


def build_components(
    settings: Settings,
    gateway: LlmGateway | None = None,
    embedder: Embedder | None = None,
) -> Components:
    taxonomy = load_taxonomy(1)
    effective, runtime_raw = read_effective_settings(settings)

    # With Postgres the in-memory dictionary is a replica: requests never wait on the
    # database, and the versions served to devices are the authoritative ones.
    storage = None
    dictionary = MerchantDictionary(taxonomy)
    if settings.postgres_dsn is not None:
        storage = open_storage(
            settings.postgres_dsn.get_secret_value(),
            taxonomy,
            require_dml_only=settings.require_dml_only_role,
        )
        storage.dictionary.seed()
        dictionary.apply(storage.dictionary.changes_since(0))
    else:
        load_seed(dictionary)
    logger.info(
        "dictionary loaded", extra={"entries": len(dictionary), "version": dictionary.version}
    )

    injected = gateway is not None
    gateway = gateway if gateway is not None else build_gateway(effective)
    fitted = load_calibration(settings.calibration_file) if settings.calibration_file else {}
    retrieval = build_retrieval_level(
        settings,
        taxonomy,
        embedder,
        fitted.get(Level.RETRIEVAL, RETRIEVAL_PRIOR),
        storage,
        dictionary,
    )
    prompt = load_prompt("classify")
    producers = (prompt.ref, retrieval.model_id if retrieval else "")
    namespace = (
        f"{settings.cache_namespace}:{fingerprint(producers, gateway.model_ids)}"
        if injected
        else cache_namespace(effective, producers)
    )
    cache = CacheLevel(
        _build_cache(settings), namespace=namespace, taxonomy_version=taxonomy.version
    )
    levels: list[ClassificationLevel] = [
        DictionaryLevel(dictionary, settings.dictionary_confidence),
        cache,
    ]
    if retrieval is not None:
        levels.append(retrieval)
    levels.append(
        LlmLevel(
            gateway,
            taxonomy,
            batch_size=settings.llm_batch_size,
            prompt=prompt,
            deadline_s=settings.level_timeout_s * LLM_LEVEL_SHARE,
            examples=retrieval,
            calibrator=fitted.get(Level.LLM, LLM_PRIOR),
            few_shot_k=settings.llm_few_shot_k,
        )
    )
    if not gateway.enabled:
        logger.warning("no LLM provider configured; cascade runs without the LLM level")

    call_log = None
    if storage is not None and settings.call_log_enabled:
        call_log = CallLog(storage.call_log, max_buffered=settings.call_log_max_buffered)
        gateway.on_answer = call_log.record_llm_call

    cascade = Cascade(
        levels,
        taxonomy,
        Thresholds(auto=effective.t_auto, suggest=effective.t_suggest),
        max_batch_items=settings.max_batch_items,
        level_timeout_s=settings.level_timeout_s,
        call_log=call_log,
    )
    search = interpreter = assistant = None
    if retrieval is not None:
        search = SemanticSearch(retrieval.embedder, taxonomy, retrieval.index)
        interpreter = LedgerQueryInterpreter(
            search, dictionary, gateway, timeout_s=settings.search_timeout_s
        )
        assistant = HelpAssistant(
            retrieval.embedder,
            gateway,
            load_articles(),
            min_score=settings.assistant_min_score,
            timeout_s=settings.assistant_timeout_s,
        )
    voice = build_voice_resolver(effective, taxonomy, dictionary, search, gateway)
    runtime = None
    if settings.runtime_config_file is not None:
        runtime = RuntimeConfig(
            settings,
            effective,
            runtime_raw,
            cascade=cascade,
            cache=cache,
            gateway=gateway,
            producers=producers,
        )
    return Components(
        cascade=cascade,
        dictionary=dictionary,
        gateway=gateway,
        aggregator=_build_aggregator(settings, dictionary, storage, retrieval),
        skeletons=storage.skeletons if storage is not None else InMemorySkeletonStore(),
        induction_min_devices=settings.induction_min_devices,
        quality_targets=Targets(
            max_llm_share=settings.quality_max_llm_share,
            max_uncategorized_rate=settings.quality_max_uncategorized_rate,
            min_accuracy=settings.quality_min_accuracy,
        ),
        retrieval=retrieval,
        storage=storage,
        search=search,
        interpreter=interpreter,
        assistant=assistant,
        voice=voice,
        runtime=runtime,
        call_log=call_log,
    )


def build_voice_resolver(
    settings: Settings,
    taxonomy: Taxonomy,
    dictionary: MerchantDictionary,
    search: SemanticSearch | None,
    gateway: LlmGateway,
) -> VoiceLabelResolver | None:
    """Voice labelling (ADR-0017), or None when no recognition endpoint is configured.

    The endpoint defaults to the LLM gateway's: in this deployment one gateway serves
    both. The recognition vocabulary is the public merchant seed, the same list that
    feeds cascade levels L2 and L3, so it carries no user data.
    """
    base_url = settings.stt_base_url or settings.llm_base_url
    if not base_url or not settings.stt_model:
        logger.warning("no speech recognition endpoint configured; voice labelling is off")
        return None
    key = settings.stt_api_key or settings.llm_api_key
    transcriber = OpenAICompatTranscriber(
        base_url,
        key.get_secret_value() if key else "",
        settings.stt_model,
        fallback_model=settings.stt_fallback_model,
        timeout_s=settings.stt_timeout_s,
    )
    vocabulary = ""
    if settings.stt_vocabulary_chars:
        names = [name for name, _ in seed_pairs(taxonomy.version)]
        vocabulary = vocabulary_prompt(names, settings.stt_vocabulary_chars)
    # Its own gateway, for its own timeout: see Settings.voice_llm_timeout_s. A later
    # change to the runtime config file reroutes the cascade's gateway, not this one.
    voice_gateway = None
    if gateway.enabled:
        voice_gateway = build_gateway(
            settings.model_copy(update={"llm_timeout_s": settings.voice_llm_timeout_s})
        )
        voice_gateway.on_answer = gateway.on_answer
    return VoiceLabelResolver(
        taxonomy,
        CatalogMerchantResolver(dictionary, search),
        transcriber=transcriber,
        gateway=voice_gateway,
        vocabulary=vocabulary,
        # Per process and short-lived: a repeated phrase is a retry, not a new question.
        cache=VoiceResultCache(
            max_entries=settings.voice_cache_entries, ttl_s=settings.voice_cache_ttl_s
        )
        if settings.voice_cache_entries > 0
        else None,
        taxonomy_version=taxonomy.version,
        timeout_s=settings.voice_timeout_s,
    )


def _build_aggregator(
    settings: Settings,
    dictionary: MerchantDictionary,
    storage: Storage | None,
    retrieval: RetrievalLevel | None,
) -> FeedbackAggregator:
    """One for each role: the worker takes votes, ai-api takes admin decisions. With Postgres
    they share all state. Without it each has its own, which is only good for local runs."""
    store: LearningStore = storage.learning if storage is not None else InMemoryLearningStore()
    target: DictionaryStore = storage.dictionary if storage is not None else dictionary
    listeners: list[Listener] = []
    if retrieval is not None:
        listeners.append(RetrievalIndexer(retrieval.embedder, retrieval.index))
    # With Postgres the replica follows the authoritative store. Cascades in this process
    # should see a change at once rather than at the next refresh, but not before it is
    # committed: a rollback cannot take an entry back out of the replica.
    if storage is not None:
        durable = storage

        def catch_up() -> None:
            dictionary.apply(durable.dictionary.changes_since(dictionary.version))

        listeners.append(lambda _: durable.database.after_commit(catch_up))
    return FeedbackAggregator(
        store,
        target,
        k=settings.promotion_k,
        min_agreement=settings.promotion_min_agreement,
        listeners=listeners,
    )


def build_server(
    components: Components, *, reflection: bool = False
) -> tuple[grpc.aio.Server, health.HealthServicer]:
    """``reflection`` lets tools such as grpcurl list the RPCs. Not for production."""
    server = grpc.aio.server(
        interceptors=[RequestContextInterceptor(), TracingInterceptor()],
        options=[("grpc.max_receive_message_length", MAX_REQUEST_BYTES)],
    )
    classifier_pb2_grpc.add_ClassifierServiceServicer_to_server(
        ClassifierService(components.cascade, components.call_log), server
    )
    diagnostics_pb2_grpc.add_DiagnosticsServiceServicer_to_server(DiagnosticsService(), server)
    knowledge_pb2_grpc.add_KnowledgeServiceServicer_to_server(
        KnowledgeService(
            components.dictionary,
            components.search,
            components.assistant,
            components.interpreter,
        ),
        server,
    )
    knowledge_pb2_grpc.add_KnowledgeAdminServiceServicer_to_server(
        KnowledgeAdminService(components.aggregator), server
    )
    voice_pb2_grpc.add_VoiceLabelServiceServicer_to_server(
        VoiceLabelService(components.voice, components.dictionary), server
    )
    admin_pb2_grpc.add_TemplateInductionServiceServicer_to_server(
        TemplateInductionService(
            components.skeletons, min_devices=components.induction_min_devices
        ),
        server,
    )
    storage = components.storage
    admin_pb2_grpc.add_QualityServiceServicer_to_server(
        QualityService(
            storage.call_log if storage is not None else None, components.quality_targets
        ),
        server,
    )
    health_servicer = health.HealthServicer()
    health_pb2_grpc.add_HealthServicer_to_server(health_servicer, server)
    if reflection:
        enable_server_reflection((*SERVICE_NAMES, health.SERVICE_NAME, REFLECTION_NAME), server)
    return server, health_servicer


def set_serving(health_servicer: health.HealthServicer, serving: bool) -> None:
    status = (
        health_pb2.HealthCheckResponse.SERVING
        if serving
        else health_pb2.HealthCheckResponse.NOT_SERVING
    )
    for name in ("", *SERVICE_NAMES):
        health_servicer.set(name, status)


async def follow_dictionary(storage: Storage, replica: MerchantDictionary, every_s: float) -> None:
    """Keep the replica current. A failed poll only delays the next change."""
    while True:
        await asyncio.sleep(every_s)
        try:
            replica.apply(
                await asyncio.to_thread(storage.dictionary.changes_since, replica.version)
            )
            DICTIONARY_VERSION.set(replica.version)
        except Exception:
            logger.exception("dictionary refresh failed")


async def serve(settings: Settings, *, shutdown_grace_s: float = 10.0) -> None:
    """Run until SIGTERM/SIGINT, then drain: report NOT_SERVING, finish in-flight calls."""
    flush_traces = setup_tracing(settings, "ai-api")
    flush_errors = setup_error_tracking(settings, "ai-api")

    # Up before the model loads: alive from the start, ready only when calls are answered.
    serving = threading.Event()
    probes = HealthServer.for_port(settings.grpc_host, settings.health_port)
    if probes is not None:
        probes.add_check("grpc", serving.is_set)
        if settings.postgres_dsn is not None:
            probes.add_check("database", database_check(settings.postgres_dsn.get_secret_value()))
        probes.start()

    components = build_components(settings)
    if probes is not None and settings.retrieval_enabled:
        probes.add_check("model", lambda: components.retrieval is not None)
    server, health_servicer = build_server(
        components, reflection=settings.environment != "production"
    )
    address = f"{settings.grpc_host}:{settings.grpc_port}"
    server.add_insecure_port(address)  # TLS terminates at the mesh/ingress (§11.4)

    await server.start()
    set_serving(health_servicer, True)
    serving.set()
    start_metrics_server(settings.metrics_port)
    DICTIONARY_VERSION.set(components.dictionary.version)
    logger.info("grpc server started", extra={"listen": address})

    stop = asyncio.Event()
    loop = asyncio.get_running_loop()
    for sig in (signal.SIGTERM, signal.SIGINT):
        with contextlib.suppress(NotImplementedError):  # e.g. Windows
            loop.add_signal_handler(sig, stop.set)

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

    await stop.wait()
    logger.info("shutting down", extra={"grace_s": shutdown_grace_s})
    set_serving(health_servicer, False)
    serving.clear()
    await server.stop(shutdown_grace_s)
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
    if probes is not None:
        await asyncio.to_thread(probes.stop)
    await asyncio.to_thread(flush_traces)
    await asyncio.to_thread(flush_errors)
