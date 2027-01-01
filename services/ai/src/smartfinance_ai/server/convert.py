"""Mapping between wire types (protobuf) and pipeline domain types.

The only module that knows both. Unknown enum values from newer clients map to
UNSPECIFIED instead of failing, which keeps additive proto changes compatible.
"""

from datetime import UTC, datetime

from google.protobuf.timestamp_pb2 import Timestamp

from smartfinance.ai.v1 import admin_pb2, classifier_pb2, knowledge_pb2, types_pb2, voice_pb2
from smartfinance_ai.knowledge.dictionary import DictionaryDelta
from smartfinance_ai.learning import ConflictQueue, DictionaryChange, Resolution
from smartfinance_ai.pipeline import Channel, Decision, Direction, Item, Level, Prediction
from smartfinance_ai.pipeline import TransactionType as TxType
from smartfinance_ai.quality import QualityStats
from smartfinance_ai.rag import Answer
from smartfinance_ai.search import Interpretation, MerchantMatch, SearchResult
from smartfinance_ai.voice.types import Candidate as VoiceCandidate
from smartfinance_ai.voice.types import Direction as VoiceDirection
from smartfinance_ai.voice.types import LabelSource, VoiceLabelResult, VoiceOutcome

_DIRECTION = {
    types_pb2.DIRECTION_DEBIT: Direction.DEBIT,
    types_pb2.DIRECTION_CREDIT: Direction.CREDIT,
}
_TX_TYPE = {
    types_pb2.TRANSACTION_TYPE_PURCHASE: TxType.PURCHASE,
    types_pb2.TRANSACTION_TYPE_TRANSFER: TxType.TRANSFER,
    types_pb2.TRANSACTION_TYPE_ATM_WITHDRAWAL: TxType.ATM_WITHDRAWAL,
    types_pb2.TRANSACTION_TYPE_FEE: TxType.FEE,
    types_pb2.TRANSACTION_TYPE_SALARY: TxType.SALARY,
    types_pb2.TRANSACTION_TYPE_BILL_PAYMENT: TxType.BILL_PAYMENT,
    types_pb2.TRANSACTION_TYPE_OTHER: TxType.OTHER,
}
_CHANNEL = {
    types_pb2.CHANNEL_SMS: Channel.SMS,
    types_pb2.CHANNEL_NOTIFICATION: Channel.NOTIFICATION,
    types_pb2.CHANNEL_MANUAL: Channel.MANUAL,
}
_LEVEL = {
    Level.CACHE: types_pb2.LEVEL_CACHE,
    Level.DICTIONARY: types_pb2.LEVEL_DICTIONARY,
    Level.RETRIEVAL: types_pb2.LEVEL_RETRIEVAL,
    Level.LLM: types_pb2.LEVEL_LLM,
    Level.NONE: types_pb2.LEVEL_NONE,
}
_DECISION = {
    Decision.AUTO_ACCEPT: types_pb2.DECISION_AUTO_ACCEPT,
    Decision.SUGGEST: types_pb2.DECISION_SUGGEST,
    Decision.UNCATEGORIZED: types_pb2.DECISION_UNCATEGORIZED,
}


def item_from_proto(msg: classifier_pb2.ClassifyItem) -> Item:
    return Item(
        item_id=msg.item_id,
        merchant_text=msg.merchant_text,
        direction=_DIRECTION.get(msg.direction, Direction.UNSPECIFIED),
        amount_bucket=msg.amount_bucket if msg.HasField("amount_bucket") else None,
        bank_id=msg.bank_id,
        transaction_type=_TX_TYPE.get(msg.transaction_type, TxType.UNSPECIFIED),
        channel=_CHANNEL.get(msg.channel, Channel.UNSPECIFIED),
        locale=msg.locale,
        merchant_key=msg.merchant_key,
    )


def prediction_to_proto(prediction: Prediction) -> classifier_pb2.Prediction:
    return classifier_pb2.Prediction(
        item_id=prediction.item_id,
        category_id=prediction.category_id,
        confidence=prediction.confidence,
        decision=_DECISION[prediction.decision],
        level=_LEVEL[prediction.level],
        model_id=prediction.model_id,
        prompt_version=prediction.prompt_version,
        merchant_key=prediction.merchant_key,
        alternatives=[
            classifier_pb2.Alternative(category_id=a.category_id, confidence=a.confidence)
            for a in prediction.alternatives
        ],
        pii_gate_blocked=prediction.pii_gate_blocked,
    )


def delta_to_proto(delta: DictionaryDelta) -> knowledge_pb2.GetDictionaryDeltaResponse:
    return knowledge_pb2.GetDictionaryDeltaResponse(
        entries=[
            knowledge_pb2.DictionaryEntry(
                merchant_key=e.merchant_key,
                category_id=e.category_id,
                version=e.version,
                deleted=e.deleted,
            )
            for e in delta.entries
        ],
        current_version=delta.current_version,
        full_snapshot=delta.full_snapshot,
    )


def search_to_proto(result: SearchResult) -> knowledge_pb2.SemanticSearchResponse:
    return knowledge_pb2.SemanticSearchResponse(
        categories=[
            knowledge_pb2.CategoryMatch(category_id=c.category_id, score=c.score)
            for c in result.categories
        ],
        merchants=[_merchant_to_proto(m) for m in result.merchants],
        model_id=result.model_id,
    )


def _merchant_to_proto(merchant: MerchantMatch) -> knowledge_pb2.MerchantMatch:
    return knowledge_pb2.MerchantMatch(
        merchant_key=merchant.merchant_key,
        text=merchant.text,
        category_id=merchant.category_id,
        score=merchant.score,
    )


def interpretation_to_proto(result: Interpretation) -> knowledge_pb2.InterpretLedgerQueryResponse:
    found, dates, amounts = result.filter, result.filter.dates, result.filter.amounts
    return knowledge_pb2.InterpretLedgerQueryResponse(
        filter=knowledge_pb2.LedgerFilter(
            category_ids=found.category_ids,
            merchants=[_merchant_to_proto(m) for m in found.merchants],
            direction=found.direction,
            jalali_from=str(dates.first) if dates and dates.first else "",
            jalali_to=str(dates.last) if dates else "",
            amount_min_minor=amounts.min_minor if amounts else 0,
            amount_max_minor=amounts.max_minor if amounts else 0,
            text_terms=found.text_terms,
        ),
        explanation_fa=result.explanation_fa,
        confidence=result.confidence,
        model_id=result.model_id,
        prompt_version=result.prompt_version,
        retrieved_ids=result.retrieved_ids,
    )


def conflicts_to_proto(queue: ConflictQueue) -> knowledge_pb2.ListConflictsResponse:
    conflicts = []
    for conflict in queue.conflicts:
        queued_at = Timestamp()
        queued_at.FromDatetime(conflict.at)
        conflicts.append(
            knowledge_pb2.MerchantConflict(
                merchant_key=conflict.merchant_key,
                votes=[
                    knowledge_pb2.CategoryVotes(category_id=category, votes=count)
                    for category, count in sorted(
                        conflict.tally.items(), key=lambda kv: (-kv[1], kv[0])
                    )
                ],
                current_category_id=conflict.current_category or "",
                queued_at=queued_at,
            )
        )
    return knowledge_pb2.ListConflictsResponse(conflicts=conflicts, has_more=queue.has_more)


def quality_to_proto(stats: QualityStats, at: datetime) -> admin_pb2.GetQualityStatsResponse:
    generated_at = Timestamp()
    generated_at.FromDatetime(at)
    return admin_pb2.GetQualityStatsResponse(
        healthy=not stats.failing,
        calibrated_accuracy_bp=stats.accuracy_bp,
        p95_latency_ms=stats.p95_latency_ms,
        offline_resolved_bp=stats.offline_bp,
        llm_cost_usd_cents=stats.llm_cost_cents,
        llm_share_bp=stats.levels_bp[Level.LLM],
        levels=[
            admin_pb2.LevelShare(level=_LEVEL[level], share_bp=share)
            for level, share in stats.levels_bp.items()
        ],
        buckets=[
            admin_pb2.ConfidenceBucket(min_bp=b.min_bp, max_bp=b.max_bp, share_bp=b.share_bp)
            for b in stats.buckets
        ],
        predictions_total=stats.predictions,
        generated_at=generated_at,
    )


def resolution_to_proto(resolution: Resolution) -> knowledge_pb2.ResolveConflictResponse:
    change = resolution.change
    return knowledge_pb2.ResolveConflictResponse(
        resolved=resolution.resolved,
        dictionary_version=change.entry.version if change else 0,
    )


def revert_to_proto(change: DictionaryChange | None) -> knowledge_pb2.RevertPromotionResponse:
    if change is None:
        return knowledge_pb2.RevertPromotionResponse(reverted=False)
    return knowledge_pb2.RevertPromotionResponse(
        reverted=True,
        category_id="" if change.entry.deleted else change.entry.category_id,
        dictionary_version=change.entry.version,
    )


def answer_to_proto(answer: Answer) -> knowledge_pb2.AnswerResponse:
    return knowledge_pb2.AnswerResponse(
        answer=answer.text,
        answered=answer.answered,
        citations=[
            knowledge_pb2.Citation(doc_id=c.doc_id, title=c.title, score=c.score)
            for c in answer.citations
        ],
        model_id=answer.model_id,
        prompt_version=answer.prompt_version,
        extractive=answer.extractive,
    )


_LABEL_SOURCE_FROM_PROTO = {
    voice_pb2.LABEL_SOURCE_UNSPECIFIED: LabelSource.NONE,
    voice_pb2.LABEL_SOURCE_NONE: LabelSource.NONE,
    voice_pb2.LABEL_SOURCE_AI: LabelSource.AI,
    voice_pb2.LABEL_SOURCE_USER: LabelSource.USER,
}

_DIRECTION_FROM_PROTO = {
    types_pb2.DIRECTION_UNSPECIFIED: VoiceDirection.UNSPECIFIED,
    types_pb2.DIRECTION_DEBIT: VoiceDirection.DEBIT,
    types_pb2.DIRECTION_CREDIT: VoiceDirection.CREDIT,
}

_OUTCOME_TO_PROTO = {
    VoiceOutcome.MATCHED: voice_pb2.VOICE_OUTCOME_MATCHED,
    VoiceOutcome.AMBIGUOUS: voice_pb2.VOICE_OUTCOME_AMBIGUOUS,
    VoiceOutcome.NOT_FOUND: voice_pb2.VOICE_OUTCOME_NOT_FOUND,
    VoiceOutcome.NOT_UNDERSTOOD: voice_pb2.VOICE_OUTCOME_NOT_UNDERSTOOD,
}

_VOICE_LEVEL_TO_PROTO = {
    "cache": types_pb2.LEVEL_CACHE,
    "llm": types_pb2.LEVEL_LLM,
    "dictionary": types_pb2.LEVEL_DICTIONARY,
    "retrieval": types_pb2.LEVEL_RETRIEVAL,
    "none": types_pb2.LEVEL_NONE,
}


def candidate_from_proto(p: voice_pb2.CandidateTransaction) -> VoiceCandidate:
    """Scrubbed on the device; held only for the length of the request (INV-1, INV-3)."""
    return VoiceCandidate(
        row_id=p.row_id,
        amount_minor=p.amount_minor,
        occurred_at=p.occurred_at.ToDatetime(tzinfo=UTC),
        currency=p.currency or "IRR",
        direction=_DIRECTION_FROM_PROTO.get(p.direction, VoiceDirection.UNSPECIFIED),
        merchant_display=p.merchant_display,
        category_id=p.category_id,
        label_source=_LABEL_SOURCE_FROM_PROTO.get(p.label_source, LabelSource.NONE),
        note=p.note,
    )


def voice_result_to_proto(result: VoiceLabelResult) -> voice_pb2.ResolveVoiceLabelResponse:
    response = voice_pb2.ResolveVoiceLabelResponse(
        transcript=result.transcript,
        outcome=_OUTCOME_TO_PROTO.get(result.outcome, voice_pb2.VOICE_OUTCOME_UNSPECIFIED),
        proposals=[
            voice_pb2.VoiceLabelProposal(
                row_id=p.row_id,
                merchant_key=p.merchant_key,
                merchant_display_fa=p.merchant_display_fa,
                category_id=p.category_id,
                confidence=p.confidence,
                replaces_user_label=p.replaces_user_label,
                reason_fa=p.reason_fa,
            )
            for p in result.proposals
        ],
        spoken_merchant_text=result.spoken_merchant_text,
        level=_VOICE_LEVEL_TO_PROTO.get(result.level, types_pb2.LEVEL_UNSPECIFIED),
        stt_model_id=result.stt_model_id,
        model_id=result.model_id,
        prompt_version=result.prompt_version,
    )
    if result.spoken_amount_minor is not None:
        response.spoken_amount_minor = result.spoken_amount_minor
    return response
