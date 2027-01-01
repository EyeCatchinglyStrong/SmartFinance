"""SC-005: no personal data in a table, the cache, a prompt, or a log line.

Every red-team string goes in through every door the service has, over gRPC and as an event,
with everything behind them that keeps or sends a text: Postgres, Redis, the call log, the
outbox, and the LLM.
"""

import base64
import hashlib
import logging
import math
import uuid
from collections.abc import Iterator
from datetime import UTC, datetime
from typing import Any

import grpc
import pytest
import redis
from psycopg import sql
from pydantic import SecretStr

from smartfinance.ai.v1 import (
    admin_pb2,
    admin_pb2_grpc,
    classifier_pb2,
    classifier_pb2_grpc,
    knowledge_pb2,
    knowledge_pb2_grpc,
    types_pb2,
)
from smartfinance_ai.config import Settings
from smartfinance_ai.induction.cluster import cluster_id as skeleton_cluster
from smartfinance_ai.induction.cluster import shape_key
from smartfinance_ai.induction.store import Proposal, SkeletonStore
from smartfinance_ai.llm import LlmGateway, ScriptedProvider, TokenBudget
from smartfinance_ai.server.app import build_components, build_server
from smartfinance_ai.storage import Database
from smartfinance_ai.workers.app import build_handlers
from smartfinance_ai.workers.events import (
    CLASSIFY_JOB_REQUESTED,
    FEEDBACK_SUBMITTED,
    CloudEvent,
    uuid7,
)
from tests.induction.redteam import thousand_cases
from tests.privacy.redteam import red_team
from tests.retrieval.fakes import TrigramEmbedder

pytestmark = pytest.mark.integration

RED_TEAM = red_team()
SKELETONS = thousand_cases()
CLEAN = "کافه نادری"
CLEAN_SKELETON = "برداشت <AMOUNT> ریال"
CLEAN_REASON = "این قالب تکراری است"
BATCH = 50


@pytest.fixture
def cache(redis_url: str) -> Iterator[redis.Redis]:
    client = redis.Redis.from_url(redis_url)
    client.flushdb()
    yield client
    client.flushdb()
    client.close()


def _gateway() -> tuple[LlmGateway, ScriptedProvider]:
    """An LLM that knows every merchant, so the cache and the call log have much to keep."""
    sure = {"results": [{"ref": "0", "category_id": "food.cafe", "confidence": 1.0}]}
    provider = ScriptedProvider([sure] * 1000, model_id="model-x")
    return LlmGateway([provider], TokenBudget(10**9), backoff_s=0), provider


def _tables(database: Database) -> dict[str, list[str]]:
    """Every row of every table of the schema, as text."""
    with database.connection() as conn:
        names = conn.execute(
            "SELECT table_name FROM information_schema.tables WHERE table_schema = 'ai'"
        ).fetchall()
        return {
            name: [
                row[0]
                for row in conn.execute(
                    sql.SQL("SELECT t::text FROM ai.{} t").format(sql.Identifier(name))
                ).fetchall()
            ]
            for (name,) in names
        }


def _job(text: str) -> CloudEvent:
    item = {"itemId": "i", "merchantText": text, "direction": "DIRECTION_DEBIT"}
    data = {"jobId": "j", "items": [item], "allowLlm": True}
    return CloudEvent(str(uuid7()), "smartfinance/core", CLASSIFY_JOB_REQUESTED, data)


def _vote(text: str, voter: int) -> CloudEvent:
    hmac = base64.b64encode(hashlib.sha256(str(voter).encode()).digest()).decode()
    data = {
        "merchantText": text,
        "fromCategoryId": "food.cafe",
        "toCategoryId": "food.restaurant",
        "fromLevel": "llm",
        "contributorHmac": hmac,
    }
    return CloudEvent(str(uuid7()), "smartfinance/core", FEEDBACK_SUBMITTED, data)


def _skeleton(text: str, device: int, sender: str = "BankMellat") -> admin_pb2.Skeleton:
    return admin_pb2.Skeleton(
        bank_id="bank-mellat",
        sender_id=sender,
        skeleton_text=text,
        contributor_hmac=hashlib.sha256(str(device).encode()).digest(),
        skeleton_hash=hashlib.sha256(text.encode()).hexdigest(),
    )


def _proposal(skeletons: SkeletonStore) -> str:
    """An open proposal for the only format there is."""
    cluster = skeleton_cluster("bank-mellat", shape_key(CLEAN_SKELETON))
    made = Proposal(uuid.uuid4(), cluster, "pattern", "yaml", {}, datetime.now(UTC))
    assert skeletons.add_proposal(made)
    return str(made.proposal_id)


async def _refused(call: Any) -> bool:
    try:
        await call
    except grpc.aio.AioRpcError as exc:
        return exc.code() is grpc.StatusCode.INVALID_ARGUMENT
    return False


async def test_no_red_team_string_is_kept_sent_or_logged(
    database: Database,
    postgres_dsn: str,
    redis_url: str,
    cache: redis.Redis,
    caplog: pytest.LogCaptureFixture,
) -> None:
    settings = Settings(
        _env_file=None,
        postgres_dsn=SecretStr(postgres_dsn),
        redis_url=SecretStr(redis_url),
        assistant_min_score=-2.0,
    )
    gateway, provider = _gateway()
    api = build_components(settings, gateway, TrigramEmbedder(dim=384))
    handlers, worker = build_handlers(settings, gateway, TrigramEmbedder(dim=384))
    assert api.call_log is not None
    assert worker.call_log is not None
    before = _tables(database)
    server, _ = build_server(api)
    port = server.add_insecure_port("127.0.0.1:0")
    await server.start()

    with caplog.at_level(logging.DEBUG):
        async with grpc.aio.insecure_channel(f"127.0.0.1:{port}") as channel:
            classifier = classifier_pb2_grpc.ClassifierServiceStub(channel)
            knowledge = knowledge_pb2_grpc.KnowledgeServiceStub(channel)
            induction = admin_pb2_grpc.TemplateInductionServiceStub(channel)
            clean_skeleton = admin_pb2.SubmitSkeletonsRequest(
                skeletons=[_skeleton(CLEAN_SKELETON, 0)]
            )
            assert (await induction.SubmitSkeletons(clean_skeleton)).accepted == 1
            for start in range(0, len(RED_TEAM), BATCH):
                items = [
                    classifier_pb2.ClassifyItem(
                        item_id=str(n), merchant_text=case.text, direction=types_pb2.DIRECTION_DEBIT
                    )
                    for n, case in enumerate(RED_TEAM[start : start + BATCH])
                ]
                answer = await classifier.Classify(classifier_pb2.ClassifyRequest(items=items))
                assert all(p.pii_gate_blocked for p in answer.predictions)
            for voter, case in enumerate(RED_TEAM):
                search = knowledge_pb2.SemanticSearchRequest(query=case.text)
                assert await _refused(knowledge.SemanticSearch(search))
                query = knowledge_pb2.InterpretLedgerQueryRequest(
                    query=case.text, today_jalali="1405-08-15"
                )
                assert await _refused(knowledge.InterpretLedgerQuery(query))
                assert await _refused(
                    knowledge.Answer(knowledge_pb2.AnswerRequest(question=case.text))
                )
                assert await handlers.handle(_job(case.text))
                assert await handlers.handle(_vote(case.text, voter))
                skeletons = [
                    _skeleton(f"{CLEAN_SKELETON} {case.text}", voter),
                    _skeleton(CLEAN_SKELETON, voter, sender=case.text),
                ]
                sent = admin_pb2.SubmitSkeletonsRequest(skeletons=skeletons)
                assert (await induction.SubmitSkeletons(sent)).rejected_pii == 2
                await induction.RejectProposal(
                    admin_pb2.RejectProposalRequest(
                        proposal_id=_proposal(api.skeletons), reason=case.text, mute_days=1
                    )
                )

            # 018 SC-003: a thousand skeletons that each hold one value.
            for start in range(0, len(SKELETONS), 20):
                batch = [_skeleton(text, 0) for text in SKELETONS[start : start + 20]]
                sent = admin_pb2.SubmitSkeletonsRequest(skeletons=batch)
                assert (await induction.SubmitSkeletons(sent)).rejected_pii == 20

            # The same doors, open: this is what the test would see if something got through.
            clean = classifier_pb2.ClassifyItem(item_id="c", merchant_text=CLEAN)
            await classifier.Classify(classifier_pb2.ClassifyRequest(items=[clean]))
            assert await handlers.handle(_vote(CLEAN, 0))
            await induction.RejectProposal(
                admin_pb2.RejectProposalRequest(
                    proposal_id=_proposal(api.skeletons), reason=CLEAN_REASON, mute_days=1
                )
            )
    await server.stop(None)
    requests = math.ceil(len(RED_TEAM) / BATCH) + 1
    assert api.call_log.flush() == requests + 1
    assert worker.call_log.flush() == 1  # the LLM call: both roles share the gateway here

    after = _tables(database)
    grown = {name for name in after if len(after[name]) != len(before.get(name, []))}
    assert grown == {
        *("classification_log", "votes", "processed_events", "outbox_events"),
        *("classify_calls", "llm_calls", "feedback_outcomes"),
        *("skeleton_clusters", "template_skeletons", "template_proposals_ai"),
    }
    assert len(after["classify_calls"]) == requests
    for name in ("classification_log", "llm_calls", "votes", "feedback_outcomes"):
        assert len(after[name]) == 1, name
    for name in ("skeleton_clusters", "template_skeletons"):
        assert len(after[name]) == 1, name
    assert len(provider.requests) == 1
    assert cache.dbsize() == 1

    everything = "\n".join(
        [
            *(row for rows in after.values() for row in rows),
            *(str(key) + str(cache.get(key)) for key in cache.scan_iter()),
            *(message.content for request in provider.requests for message in request.messages),
            *(str(record.__dict__) for record in caplog.records),
        ]
    )
    assert CLEAN in everything
    assert CLEAN_REASON in everything
    assert [case for case in RED_TEAM if case.text in everything] == []
    assert [text for text in SKELETONS if text in everything] == []
    for components in (api, worker):
        assert components.storage is not None
        components.storage.close()
