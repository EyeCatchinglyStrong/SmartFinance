"""Mapping between wire types (protobuf) and pipeline domain types.

The only module that knows both. Unknown enum values from newer clients map to
UNSPECIFIED instead of failing, which keeps additive proto changes compatible.
"""

from smartfinance.ai.v1 import classifier_pb2, knowledge_pb2, types_pb2
from smartfinance_ai.knowledge.dictionary import DictionaryDelta
from smartfinance_ai.pipeline import Channel, Decision, Direction, Item, Level, Prediction
from smartfinance_ai.pipeline import TransactionType as TxType
from smartfinance_ai.rag import Answer
from smartfinance_ai.search import SearchResult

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
        merchants=[
            knowledge_pb2.MerchantMatch(
                merchant_key=m.merchant_key,
                text=m.text,
                category_id=m.category_id,
                score=m.score,
            )
            for m in result.merchants
        ],
        model_id=result.model_id,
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
