"""KnowledgeAdminService over a real in-process gRPC server."""

import hashlib
import re
from collections.abc import AsyncIterator
from dataclasses import dataclass
from datetime import UTC, datetime

import grpc
import pytest
from google.protobuf.descriptor import Descriptor
from grpc_health.v1 import health_pb2, health_pb2_grpc

from smartfinance.ai.v1 import knowledge_pb2, knowledge_pb2_grpc
from smartfinance_ai.config import Settings
from smartfinance_ai.knowledge import load_taxonomy
from smartfinance_ai.knowledge.dictionary import EntrySource, MerchantDictionary, load_seed
from smartfinance_ai.learning import Feedback
from smartfinance_ai.normalization import merchant_key
from smartfinance_ai.server.app import (
    Components,
    build_components,
    build_retrieval_level,
    build_server,
    set_serving,
)
from tests.retrieval.fakes import TrigramEmbedder

KEY = merchant_key("کافه نادری")


def _who(n: int) -> str:
    return hashlib.sha256(str(n).encode()).hexdigest()


@dataclass
class Rig:
    components: Components
    admin: "knowledge_pb2_grpc.KnowledgeAdminServiceAsyncStub"
    channel: grpc.aio.Channel

    def votes(self, count: int, category: str, start: int = 0) -> None:
        for n in range(start, start + count):
            self.components.aggregator.submit(Feedback("کافه نادری", category, _who(n)))

    def queue_one(self) -> None:
        self.votes(3, "food.cafe")
        self.votes(3, "food.restaurant", start=3)


@pytest.fixture
async def rig() -> AsyncIterator[Rig]:
    components = build_components(Settings(_env_file=None, retrieval_enabled=False))
    server, health_servicer = build_server(components)
    port = server.add_insecure_port("127.0.0.1:0")
    await server.start()
    set_serving(health_servicer, True)
    async with grpc.aio.insecure_channel(f"127.0.0.1:{port}") as channel:
        yield Rig(components, knowledge_pb2_grpc.KnowledgeAdminServiceStub(channel), channel)
    await server.stop(None)


class TestListConflicts:
    async def test_lists_counts_most_votes_first(self, rig: Rig) -> None:
        rig.queue_one()
        rig.votes(1, "food.restaurant", start=6)

        response = await rig.admin.ListConflicts(knowledge_pb2.ListConflictsRequest())

        (conflict,) = response.conflicts
        assert conflict.merchant_key == KEY
        assert [(v.category_id, v.votes) for v in conflict.votes] == [
            ("food.restaurant", 4),
            ("food.cafe", 3),
        ]
        assert conflict.current_category_id == ""
        assert conflict.queued_at.ToDatetime(UTC) <= datetime.now(UTC)
        assert not response.has_more

    async def test_curated_conflict_shows_the_current_answer(self, rig: Rig) -> None:
        for n in range(5):
            rig.components.aggregator.submit(Feedback("اسنپ", "food.cafe", _who(n)))

        (conflict,) = (
            await rig.admin.ListConflicts(knowledge_pb2.ListConflictsRequest())
        ).conflicts

        assert conflict.current_category_id == "transport.ride_hailing"

    async def test_limit(self, rig: Rig) -> None:
        for merchant in range(3):
            for n in range(6):
                rig.components.aggregator.submit(
                    Feedback(
                        f"کافه {['الف', 'ب', 'پ'][merchant]}",
                        "food.cafe" if n < 3 else "food.restaurant",
                        _who(100 * merchant + n),
                    )
                )

        page = await rig.admin.ListConflicts(knowledge_pb2.ListConflictsRequest(limit=2))

        assert len(page.conflicts) == 2
        assert page.has_more

    @pytest.mark.parametrize("limit", [-1, 100_000])
    async def test_out_of_range_limit_is_clamped(self, rig: Rig, limit: int) -> None:
        rig.queue_one()

        response = await rig.admin.ListConflicts(knowledge_pb2.ListConflictsRequest(limit=limit))

        assert len(response.conflicts) == 1

    async def test_merchant_below_k_is_not_shown(self, rig: Rig) -> None:
        rig.queue_one()
        rig.components.aggregator.forget_contributor(_who(0))
        rig.components.aggregator.forget_contributor(_who(1))

        response = await rig.admin.ListConflicts(knowledge_pb2.ListConflictsRequest())

        assert list(response.conflicts) == []


class TestInv9:
    @staticmethod
    def _fields(message: Descriptor, seen: set[str]) -> set[str]:
        if message.full_name in seen:
            return set()
        seen.add(message.full_name)
        names = {f.name for f in message.fields}
        for field in message.fields:
            if field.message_type is not None:
                names |= TestInv9._fields(field.message_type, seen)
        return names

    def test_responses_cannot_hold_anything_but_aggregates(self) -> None:
        service = knowledge_pb2.DESCRIPTOR.services_by_name["KnowledgeAdminService"]
        fields: set[str] = set()
        for method in service.methods:
            fields |= self._fields(method.output_type, set())

        # Adding a field here means showing it does not carry per-user content (INV-9).
        assert fields == {
            "conflicts",
            "has_more",
            "merchant_key",
            "votes",
            "category_id",
            "current_category_id",
            "queued_at",
            "seconds",
            "nanos",
            "resolved",
            "reverted",
            "dictionary_version",
        }

    async def test_no_contributor_reaches_the_wire(self, rig: Rig) -> None:
        rig.queue_one()

        response = await rig.admin.ListConflicts(knowledge_pb2.ListConflictsRequest())

        wire = response.SerializeToString()
        assert response.conflicts
        for n in range(6):
            assert _who(n).encode() not in wire
        assert not re.search(rb"[0-9a-f]{32}", wire)


class TestResolveConflict:
    async def test_category_decides_and_is_served_as_curated(self, rig: Rig) -> None:
        rig.queue_one()

        response = await rig.admin.ResolveConflict(
            knowledge_pb2.ResolveConflictRequest(merchant_key=KEY, category_id="food.groceries")
        )

        entry = rig.components.dictionary.entry(KEY)
        assert entry is not None
        assert (entry.category_id, entry.source) == ("food.groceries", EntrySource.CURATED)
        assert response.resolved
        assert response.dictionary_version == entry.version
        listed = await rig.admin.ListConflicts(knowledge_pb2.ListConflictsRequest())
        assert list(listed.conflicts) == []

    async def test_dismiss_changes_no_dictionary_version(self, rig: Rig) -> None:
        rig.queue_one()

        response = await rig.admin.ResolveConflict(
            knowledge_pb2.ResolveConflictRequest(merchant_key=KEY, dismiss=True)
        )

        assert response.resolved
        assert response.dictionary_version == 0
        assert rig.components.dictionary.entry(KEY) is None

    async def test_unknown_merchant_is_not_resolved(self, rig: Rig) -> None:
        response = await rig.admin.ResolveConflict(
            knowledge_pb2.ResolveConflictRequest(merchant_key="nothing", dismiss=True)
        )

        assert not response.resolved

    @pytest.mark.parametrize(
        "request_",
        [
            knowledge_pb2.ResolveConflictRequest(dismiss=True),
            knowledge_pb2.ResolveConflictRequest(merchant_key=KEY),
            knowledge_pb2.ResolveConflictRequest(
                merchant_key=KEY, category_id="food.cafe", dismiss=True
            ),
            knowledge_pb2.ResolveConflictRequest(merchant_key=KEY, category_id="no.such"),
            knowledge_pb2.ResolveConflictRequest(merchant_key=KEY, category_id="other"),
        ],
    )
    async def test_invalid_requests_change_nothing(
        self, rig: Rig, request_: knowledge_pb2.ResolveConflictRequest
    ) -> None:
        rig.queue_one()

        with pytest.raises(grpc.aio.AioRpcError) as exc:
            await rig.admin.ResolveConflict(request_)

        assert exc.value.code() == grpc.StatusCode.INVALID_ARGUMENT
        listed = await rig.admin.ListConflicts(knowledge_pb2.ListConflictsRequest())
        assert len(listed.conflicts) == 1


class TestRevertPromotion:
    async def test_first_promotion_reverts_to_nothing(self, rig: Rig) -> None:
        rig.votes(5, "food.cafe")
        assert rig.components.dictionary.lookup(KEY) == "food.cafe"

        response = await rig.admin.RevertPromotion(
            knowledge_pb2.RevertPromotionRequest(merchant_key=KEY, request_id="r1")
        )

        assert response.reverted
        assert response.category_id == ""
        assert response.dictionary_version == rig.components.dictionary.version
        assert rig.components.dictionary.lookup(KEY) is None

    async def test_replacement_reverts_to_what_it_replaced_and_a_retry_is_safe(
        self, rig: Rig
    ) -> None:
        rig.votes(5, "food.cafe")
        rig.components.aggregator.purge_before(datetime.now(UTC))  # the old votes age out
        rig.votes(5, "food.restaurant", start=5)
        assert rig.components.dictionary.lookup(KEY) == "food.restaurant"
        request = knowledge_pb2.RevertPromotionRequest(merchant_key=KEY)

        first = await rig.admin.RevertPromotion(request)
        second = await rig.admin.RevertPromotion(request)

        assert (first.reverted, first.category_id) == (True, "food.cafe")
        assert (second.reverted, second.dictionary_version) == (False, 0)
        assert rig.components.dictionary.lookup(KEY) == "food.cafe"

    async def test_curated_entry_is_not_reverted(self, rig: Rig) -> None:
        response = await rig.admin.RevertPromotion(
            knowledge_pb2.RevertPromotionRequest(merchant_key=merchant_key("اسنپ"))
        )

        assert not response.reverted
        assert rig.components.dictionary.lookup(merchant_key("اسنپ")) == "transport.ride_hailing"

    async def test_empty_key_is_invalid(self, rig: Rig) -> None:
        with pytest.raises(grpc.aio.AioRpcError) as exc:
            await rig.admin.RevertPromotion(knowledge_pb2.RevertPromotionRequest())

        assert exc.value.code() == grpc.StatusCode.INVALID_ARGUMENT


async def test_health_covers_the_admin_service(rig: Rig) -> None:
    response = await health_pb2_grpc.HealthStub(rig.channel).Check(
        health_pb2.HealthCheckRequest(service="smartfinance.ai.v1.KnowledgeAdminService")
    )

    assert response.status == health_pb2.HealthCheckResponse.SERVING


def test_index_rebuild_keeps_an_admin_decision_on_a_seed_merchant() -> None:
    taxonomy = load_taxonomy(1)
    dictionary = MerchantDictionary(taxonomy)
    load_seed(dictionary)
    snapp = merchant_key("اسنپ")
    dictionary.upsert(snapp, "food.cafe")
    settings = Settings(_env_file=None, retrieval_label_anchors=False)

    level = build_retrieval_level(settings, taxonomy, TrigramEmbedder(), dictionary=dictionary)

    assert level is not None
    embedder = level.embedder
    (neighbours,) = level.index.search(embedder.embed(["اسنپ"]), 1)
    assert (neighbours[0].entry.merchant_key, neighbours[0].entry.category_id) == (
        snapp,
        "food.cafe",
    )
