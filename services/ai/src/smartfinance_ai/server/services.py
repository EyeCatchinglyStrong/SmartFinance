"""gRPC servicers. Thin: validate, convert, delegate, map errors to status codes."""

import asyncio
import logging
import time
from datetime import UTC, datetime, timedelta

import grpc
from google.protobuf.timestamp_pb2 import Timestamp
from opentelemetry import trace

from smartfinance.ai.v1 import (
    admin_pb2,
    admin_pb2_grpc,
    classifier_pb2,
    classifier_pb2_grpc,
    diagnostics_pb2,
    diagnostics_pb2_grpc,
    knowledge_pb2,
    knowledge_pb2_grpc,
    voice_pb2,
    voice_pb2_grpc,
)
from smartfinance_ai import __version__
from smartfinance_ai.knowledge.dictionary import MerchantDictionary
from smartfinance_ai.knowledge.taxonomy import TaxonomyError
from smartfinance_ai.learning import FeedbackAggregator
from smartfinance_ai.normalization import MerchantKey
from smartfinance_ai.observability.metrics import CLASSIFY_DURATION
from smartfinance_ai.pipeline import Cascade, InvalidBatchError
from smartfinance_ai.pipeline.call_log import CallLog, CallLogStore, hour_of
from smartfinance_ai.privacy import PersonalDataError
from smartfinance_ai.quality import (
    CONFIDENCE_BOUNDS,
    Targets,
    compute_operating_report,
    compute_quality_stats,
)
from smartfinance_ai.rag import HelpAssistant
from smartfinance_ai.search import LedgerQueryInterpreter, SemanticSearch, parse_jalali
from smartfinance_ai.server.convert import (
    answer_to_proto,
    candidate_from_proto,
    conflicts_to_proto,
    delta_to_proto,
    interpretation_to_proto,
    item_from_proto,
    prediction_to_proto,
    quality_to_proto,
    resolution_to_proto,
    revert_to_proto,
    search_to_proto,
    voice_result_to_proto,
)
from smartfinance_ai.voice.resolver import VoiceLabelError, VoiceLabelResolver
from smartfinance_ai.voice.transcribe import DEFAULT_LOCALE, AudioTooLargeError, SttError

logger = logging.getLogger(__name__)

DEFAULT_CONFLICT_PAGE = 50
MAX_CONFLICT_PAGE = 200
MAX_PING_MESSAGE_BYTES = 256
QUALITY_WINDOWS = {
    admin_pb2.QUALITY_WINDOW_24H: timedelta(hours=24),
    admin_pb2.QUALITY_WINDOW_7D: timedelta(days=7),
    admin_pb2.QUALITY_WINDOW_30D: timedelta(days=30),
}


class DiagnosticsService(diagnostics_pb2_grpc.DiagnosticsServiceServicer):
    """Echoes Ping requests with build version, server clock, and observed x-request-id."""

    async def Ping(  # noqa: N802 - name fixed by the generated base class
        self,
        request: diagnostics_pb2.PingRequest,
        context: grpc.aio.ServicerContext[
            diagnostics_pb2.PingRequest, diagnostics_pb2.PingResponse
        ],
    ) -> diagnostics_pb2.PingResponse:
        if len(request.message.encode("utf-8")) > MAX_PING_MESSAGE_BYTES:
            await context.abort(
                grpc.StatusCode.INVALID_ARGUMENT,
                f"message exceeds {MAX_PING_MESSAGE_BYTES} bytes",
            )

        observed_request_id = ""
        for key, value in context.invocation_metadata() or ():
            if key == "x-request-id" and isinstance(value, str):
                observed_request_id = value
                break

        if observed_request_id:
            _annotate_request(observed_request_id)

        now = Timestamp()
        now.GetCurrentTime()
        return diagnostics_pb2.PingResponse(
            message=request.message,
            service_version=__version__,
            server_time=now,
            observed_request_id=observed_request_id,
        )


def _annotate_request(request_id: str) -> None:
    """Core's correlation id on the RPC's span, so a trace can be found from it."""
    trace.get_current_span().set_attribute("smartfinance.request_id", request_id)


def _taxonomy_ok(requested: int, served: int) -> bool:
    """0 means the caller did not say; anything else must match what we serve."""
    return requested in (0, served)


class ClassifierService(classifier_pb2_grpc.ClassifierServiceServicer):
    def __init__(self, cascade: Cascade, call_log: CallLog | None = None) -> None:
        self._cascade = cascade
        self._call_log = call_log

    async def Classify(  # noqa: N802 - name fixed by the generated base class
        self,
        request: classifier_pb2.ClassifyRequest,
        context: grpc.aio.ServicerContext[
            classifier_pb2.ClassifyRequest, classifier_pb2.ClassifyResponse
        ],
    ) -> classifier_pb2.ClassifyResponse:
        _annotate_request(request.request_id)
        served = self._cascade.taxonomy.version
        if not _taxonomy_ok(request.taxonomy_version, served):
            await context.abort(
                grpc.StatusCode.FAILED_PRECONDITION,
                f"taxonomy v{request.taxonomy_version} not served (current v{served})",
            )

        started = time.monotonic()
        try:
            predictions = await self._cascade.classify(
                [item_from_proto(i) for i in request.items],
                allow_llm=request.allow_llm if request.HasField("allow_llm") else True,
            )
        except InvalidBatchError as exc:
            await context.abort(grpc.StatusCode.INVALID_ARGUMENT, str(exc))

        duration_s = time.monotonic() - started
        CLASSIFY_DURATION.observe(duration_s)
        if self._call_log is not None:
            self._call_log.record_request(duration_s)
        logger.info(
            "classified batch",
            extra={
                "request_id": request.request_id,
                "items": len(predictions),
                "levels": sorted({str(p.level) for p in predictions}),
                "duration_ms": round(duration_s * 1000, 1),
            },
        )
        return classifier_pb2.ClassifyResponse(
            predictions=[prediction_to_proto(p) for p in predictions],
            taxonomy_version=served,
        )


class KnowledgeService(knowledge_pb2_grpc.KnowledgeServiceServicer):
    def __init__(
        self,
        dictionary: MerchantDictionary,
        search: SemanticSearch | None = None,
        assistant: HelpAssistant | None = None,
        interpreter: LedgerQueryInterpreter | None = None,
    ) -> None:
        self._dictionary = dictionary
        self._search = search
        self._assistant = assistant
        self._interpreter = interpreter

    async def GetDictionaryDelta(  # noqa: N802 - name fixed by the generated base class
        self,
        request: knowledge_pb2.GetDictionaryDeltaRequest,
        context: grpc.aio.ServicerContext[
            knowledge_pb2.GetDictionaryDeltaRequest, knowledge_pb2.GetDictionaryDeltaResponse
        ],
    ) -> knowledge_pb2.GetDictionaryDeltaResponse:
        served = self._dictionary.taxonomy_version
        if not _taxonomy_ok(request.taxonomy_version, served):
            await context.abort(
                grpc.StatusCode.FAILED_PRECONDITION,
                f"taxonomy v{request.taxonomy_version} not served (current v{served})",
            )
        return delta_to_proto(self._dictionary.delta(request.since_version))

    async def SemanticSearch(  # noqa: N802 - name fixed by the generated base class
        self,
        request: knowledge_pb2.SemanticSearchRequest,
        context: grpc.aio.ServicerContext[
            knowledge_pb2.SemanticSearchRequest, knowledge_pb2.SemanticSearchResponse
        ],
    ) -> knowledge_pb2.SemanticSearchResponse:
        _annotate_request(request.request_id)
        served = self._dictionary.taxonomy_version
        if not _taxonomy_ok(request.taxonomy_version, served):
            await context.abort(
                grpc.StatusCode.FAILED_PRECONDITION,
                f"taxonomy v{request.taxonomy_version} not served (current v{served})",
            )
        if not request.query.strip():
            await context.abort(grpc.StatusCode.INVALID_ARGUMENT, "query must not be empty")
        if self._search is None:
            await context.abort(grpc.StatusCode.UNAVAILABLE, "embedding model not loaded")
            raise AssertionError("abort raises")  # for the type checker: search is set below

        try:
            result = await asyncio.to_thread(self._search.search, request.query, request.limit or 5)
        except PersonalDataError as exc:
            await context.abort(grpc.StatusCode.INVALID_ARGUMENT, str(exc))
        # Counts only: the query is user text and is never logged.
        logger.info(
            "semantic search",
            extra={
                "request_id": request.request_id,
                "categories": len(result.categories),
                "merchants": len(result.merchants),
            },
        )
        return search_to_proto(result)

    async def InterpretLedgerQuery(  # noqa: N802 - name fixed by the generated base class
        self,
        request: knowledge_pb2.InterpretLedgerQueryRequest,
        context: grpc.aio.ServicerContext[
            knowledge_pb2.InterpretLedgerQueryRequest, knowledge_pb2.InterpretLedgerQueryResponse
        ],
    ) -> knowledge_pb2.InterpretLedgerQueryResponse:
        _annotate_request(request.request_id)
        served = self._dictionary.taxonomy_version
        if not _taxonomy_ok(request.taxonomy_version, served):
            await context.abort(
                grpc.StatusCode.FAILED_PRECONDITION,
                f"taxonomy v{request.taxonomy_version} not served (current v{served})",
            )
        if not request.query.strip():
            await context.abort(grpc.StatusCode.INVALID_ARGUMENT, "query must not be empty")
        if self._interpreter is None:
            await context.abort(grpc.StatusCode.UNAVAILABLE, "embedding model not loaded")
            raise AssertionError("abort raises")  # for the type checker: interpreter is set below

        started = time.monotonic()
        try:
            result = await self._interpreter.interpret(
                request.query,
                parse_jalali(request.today_jalali),
                allow_llm=request.allow_llm if request.HasField("allow_llm") else True,
            )
        except ValueError as exc:  # not a Jalali date, or personal data in the query
            await context.abort(grpc.StatusCode.INVALID_ARGUMENT, str(exc))
        # Which parts the filter has, never what they are: the query is user text.
        logger.info(
            "ledger query interpreted",
            extra={
                "request_id": request.request_id,
                "model_id": result.model_id,
                "categories": len(result.filter.category_ids),
                "merchants": len(result.filter.merchants),
                "has_dates": result.filter.dates is not None,
                "has_amounts": result.filter.amounts is not None,
                "duration_ms": round((time.monotonic() - started) * 1000, 1),
            },
        )
        return interpretation_to_proto(result)

    async def Answer(  # noqa: N802 - name fixed by the generated base class
        self,
        request: knowledge_pb2.AnswerRequest,
        context: grpc.aio.ServicerContext[
            knowledge_pb2.AnswerRequest, knowledge_pb2.AnswerResponse
        ],
    ) -> knowledge_pb2.AnswerResponse:
        _annotate_request(request.request_id)
        if not request.question.strip():
            await context.abort(grpc.StatusCode.INVALID_ARGUMENT, "question must not be empty")
        if self._assistant is None:
            await context.abort(grpc.StatusCode.UNAVAILABLE, "embedding model not loaded")
            raise AssertionError("abort raises")  # for the type checker: assistant is set below

        try:
            answer = await self._assistant.answer(request.question)
        except PersonalDataError as exc:
            await context.abort(grpc.StatusCode.INVALID_ARGUMENT, str(exc))
        # Never the question or the answer text: counts and ids only.
        logger.info(
            "help question",
            extra={
                "request_id": request.request_id,
                "answered": answer.answered,
                "extractive": answer.extractive,
                "citations": [c.doc_id for c in answer.citations],
            },
        )
        return answer_to_proto(answer)


class QualityService(admin_pb2_grpc.QualityServiceServicer):
    """The quality dashboard (018). Aggregates only (INV-9)."""

    def __init__(self, log: CallLogStore | None, targets: Targets) -> None:
        self._log = log
        self._targets = targets

    async def GetQualityStats(  # noqa: N802 - name fixed by the generated base class
        self,
        request: admin_pb2.GetQualityStatsRequest,
        context: grpc.aio.ServicerContext[
            admin_pb2.GetQualityStatsRequest, admin_pb2.GetQualityStatsResponse
        ],
    ) -> admin_pb2.GetQualityStatsResponse:
        window = QUALITY_WINDOWS.get(request.window)
        if window is None:
            await context.abort(grpc.StatusCode.INVALID_ARGUMENT, "window must be 24H, 7D or 30D")
            raise AssertionError("abort raises")  # for the type checker
        if self._log is None:
            await context.abort(grpc.StatusCode.UNAVAILABLE, "no database, so nothing is logged")
            raise AssertionError("abort raises")

        # Rows keep only their hour. The one the window starts in counts as a whole, and so
        # does the current one, so that the dashboard shows what happens now.
        now = datetime.now(UTC)
        since = hour_of(now - window)
        tallies = await asyncio.to_thread(self._log.tally, since, now)
        usage = await asyncio.to_thread(self._log.usage, since, now, CONFIDENCE_BOUNDS)
        stats = compute_quality_stats(
            compute_operating_report(tallies, since, now), usage, self._targets
        )
        if stats.failing:
            logger.warning("quality gate failing", extra={"gates": list(stats.failing)})
        return quality_to_proto(stats, now)


class KnowledgeAdminService(knowledge_pb2_grpc.KnowledgeAdminServiceServicer):
    """Aggregates only (INV-9). Logs never name a merchant: ids, counts, versions."""

    def __init__(self, aggregator: FeedbackAggregator) -> None:
        self._aggregator = aggregator

    async def ListConflicts(  # noqa: N802 - name fixed by the generated base class
        self,
        request: knowledge_pb2.ListConflictsRequest,
        context: grpc.aio.ServicerContext[
            knowledge_pb2.ListConflictsRequest, knowledge_pb2.ListConflictsResponse
        ],
    ) -> knowledge_pb2.ListConflictsResponse:
        _annotate_request(request.request_id)
        limit = max(1, min(request.limit or DEFAULT_CONFLICT_PAGE, MAX_CONFLICT_PAGE))
        queue = await asyncio.to_thread(self._aggregator.conflict_queue, limit)
        return conflicts_to_proto(queue)

    async def ResolveConflict(  # noqa: N802 - name fixed by the generated base class
        self,
        request: knowledge_pb2.ResolveConflictRequest,
        context: grpc.aio.ServicerContext[
            knowledge_pb2.ResolveConflictRequest, knowledge_pb2.ResolveConflictResponse
        ],
    ) -> knowledge_pb2.ResolveConflictResponse:
        _annotate_request(request.request_id)
        if not request.merchant_key:
            await context.abort(grpc.StatusCode.INVALID_ARGUMENT, "merchant_key must not be empty")
        if bool(request.category_id) == request.dismiss:
            await context.abort(
                grpc.StatusCode.INVALID_ARGUMENT, "need exactly one of category_id and dismiss"
            )
        try:
            resolution = await asyncio.to_thread(
                self._aggregator.resolve_conflict,
                MerchantKey(request.merchant_key),
                None if request.dismiss else request.category_id,
            )
        except TaxonomyError as exc:
            await context.abort(grpc.StatusCode.INVALID_ARGUMENT, str(exc))
        logger.info(
            "conflict resolved",
            extra={
                "request_id": request.request_id,
                "resolved": resolution.resolved,
                "dismissed": request.dismiss,
                "version": resolution.change.entry.version if resolution.change else None,
            },
        )
        return resolution_to_proto(resolution)

    async def RevertPromotion(  # noqa: N802 - name fixed by the generated base class
        self,
        request: knowledge_pb2.RevertPromotionRequest,
        context: grpc.aio.ServicerContext[
            knowledge_pb2.RevertPromotionRequest, knowledge_pb2.RevertPromotionResponse
        ],
    ) -> knowledge_pb2.RevertPromotionResponse:
        _annotate_request(request.request_id)
        if not request.merchant_key:
            await context.abort(grpc.StatusCode.INVALID_ARGUMENT, "merchant_key must not be empty")
        change = await asyncio.to_thread(self._aggregator.revert, MerchantKey(request.merchant_key))
        logger.info(
            "promotion revert",
            extra={
                "request_id": request.request_id,
                "reverted": change is not None,
                "version": change.entry.version if change else None,
            },
        )
        return revert_to_proto(change)


class VoiceLabelService(voice_pb2_grpc.VoiceLabelServiceServicer):
    """Spoken Persian phrase → a proposal to label an existing transaction (022).

    Nothing is written here and nothing is kept: the candidate rows the device sends
    live for the length of the call. A missing resolver means the feature is not
    configured on this replica, which is UNAVAILABLE, not an error in the request.
    """

    def __init__(self, resolver: VoiceLabelResolver | None, dictionary: MerchantDictionary) -> None:
        self._resolver = resolver
        self._dictionary = dictionary

    async def ResolveVoiceLabel(  # noqa: N802 - name fixed by the generated base class
        self,
        request: voice_pb2.ResolveVoiceLabelRequest,
        context: grpc.aio.ServicerContext[
            voice_pb2.ResolveVoiceLabelRequest, voice_pb2.ResolveVoiceLabelResponse
        ],
    ) -> voice_pb2.ResolveVoiceLabelResponse:
        _annotate_request(request.request_id)
        served = self._dictionary.taxonomy_version
        if not _taxonomy_ok(request.taxonomy_version, served):
            await context.abort(
                grpc.StatusCode.FAILED_PRECONDITION,
                f"taxonomy v{request.taxonomy_version} not served (current v{served})",
            )
        if self._resolver is None:
            await context.abort(grpc.StatusCode.UNAVAILABLE, "voice labelling is not configured")
            raise AssertionError("abort raises")  # for the type checker

        now = (
            request.now.ToDatetime(tzinfo=UTC) if request.HasField("now") else datetime.now(tz=UTC)
        )
        audio = request.audio.content if request.WhichOneof("input") == "audio" else None
        try:
            result = await self._resolver.resolve(
                candidates=[candidate_from_proto(c) for c in request.candidates],
                now=now,
                audio=audio,
                mime_type=request.audio.mime_type if audio is not None else "",
                locale=request.audio.locale if audio is not None else DEFAULT_LOCALE,
                transcript=request.transcript if audio is None else "",
            )
        except (VoiceLabelError, AudioTooLargeError) as exc:
            await context.abort(grpc.StatusCode.INVALID_ARGUMENT, str(exc))
            raise AssertionError("abort raises") from exc  # for the type checker
        except SttError as exc:
            await context.abort(grpc.StatusCode.UNAVAILABLE, str(exc))
            raise AssertionError("abort raises") from exc  # for the type checker

        # Counts and ids only: the transcript and the rows are user content.
        logger.info(
            "voice label",
            extra={
                "request_id": request.request_id,
                "outcome": str(result.outcome),
                "candidates": len(request.candidates),
                "proposals": len(result.proposals),
                "cascade_level": result.level,
                "stt_model_id": result.stt_model_id,
            },
        )
        return voice_result_to_proto(result)
