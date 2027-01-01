"""TemplateInductionService over a real in-process gRPC server (018 T018, T019)."""

import hashlib
import uuid
from collections.abc import AsyncIterator, Awaitable, Iterable, Mapping
from dataclasses import dataclass
from datetime import UTC, datetime, timedelta

import grpc
import pytest
from grpc_health.v1 import health_pb2, health_pb2_grpc
from prometheus_client import REGISTRY

from smartfinance.ai.v1 import admin_pb2, admin_pb2_grpc
from smartfinance_ai.config import Settings
from smartfinance_ai.induction.store import Proposal
from smartfinance_ai.server.app import Components, build_components, build_server, set_serving
from tests.induction.catalog_messages import catalog_messages
from tests.induction.redteam import thousand_cases
from tests.induction.store_contract import due
from tests.induction.test_device import VECTORS

FORMAT = "بانک ملت\nبرداشت از حساب ****<NUM>\nمبلغ: <AMT> ریال\nفروشگاه {}\nمانده: <AMT> ریال"
TEXT = FORMAT.format("لمیز")
SHOWN = (
    "بانک ملت\nبرداشت از حساب ****<ACCOUNT>\nمبلغ: <AMOUNT> ریال\n"
    "فروشگاه <TEXT>\nمانده: <BALANCE> ریال"
)


def _hmac(device: int) -> bytes:
    return hashlib.sha256(f"device {device}".encode()).digest()


def _skeleton(
    text: str = TEXT, device: int = 1, changes: Mapping[str, str | bytes] | None = None
) -> admin_pb2.Skeleton:
    skeleton = admin_pb2.Skeleton(
        bank_id="bank-mellat",
        sender_id="BankMellat",
        skeleton_text=text,
        contributor_hmac=_hmac(device),
        bundle_version=3,
        skeleton_hash=hashlib.sha256(text.encode()).hexdigest(),
    )
    for name, value in (changes or {}).items():
        setattr(skeleton, name, value)
    return skeleton


@dataclass
class Rig:
    components: Components
    induction: "admin_pb2_grpc.TemplateInductionServiceAsyncStub"
    channel: grpc.aio.Channel

    async def submit(
        self, skeletons: Iterable[admin_pb2.Skeleton]
    ) -> admin_pb2.SubmitSkeletonsResponse:
        return await self.induction.SubmitSkeletons(
            admin_pb2.SubmitSkeletonsRequest(skeletons=list(skeletons))
        )

    async def samples(self, cluster: str, limit: int = 0) -> list[admin_pb2.ClusterSample]:
        response = await self.induction.ListClusterSamples(
            admin_pb2.ListClusterSamplesRequest(cluster_id=cluster, limit=limit)
        )
        return list(response.samples)

    def cluster(self) -> str:
        (cluster,) = due(self.components.skeletons, datetime.now(UTC), k=1)
        return cluster

    def proposal(self, cluster: str) -> str:
        made = Proposal(uuid.uuid4(), cluster, "p", "y", {}, datetime.now(UTC))
        assert self.components.skeletons.add_proposal(made)
        return str(made.proposal_id)


@pytest.fixture
async def rig() -> AsyncIterator[Rig]:
    components = build_components(Settings(_env_file=None, retrieval_enabled=False))
    server, health_servicer = build_server(components)
    port = server.add_insecure_port("127.0.0.1:0")
    await server.start()
    set_serving(health_servicer, True)
    async with grpc.aio.insecure_channel(f"127.0.0.1:{port}") as channel:
        yield Rig(components, admin_pb2_grpc.TemplateInductionServiceStub(channel), channel)
    await server.stop(None)


async def _fails(call: Awaitable[object]) -> grpc.StatusCode:
    with pytest.raises(grpc.aio.AioRpcError) as error:
        await call
    return error.value.code()


async def test_the_service_reports_its_health(rig: Rig) -> None:
    response = await health_pb2_grpc.HealthStub(rig.channel).Check(
        health_pb2.HealthCheckRequest(service="smartfinance.ai.v1.TemplateInductionService")
    )

    assert response.status == health_pb2.HealthCheckResponse.SERVING


class TestSubmitSkeletons:
    async def test_counts_what_is_new_refused_and_known(self, rig: Rig) -> None:
        good, pii = _skeleton(), _skeleton(f"{TEXT} 6037990000000006")

        first = await rig.submit([good, pii, good])
        again = await rig.submit([good, pii])

        assert (first.accepted, first.rejected_pii, first.duplicates) == (1, 1, 1)
        assert (again.accepted, again.rejected_pii, again.duplicates) == (0, 1, 1)

    async def test_everything_the_device_may_send(self, rig: Rig) -> None:
        texts = sorted({v["expected"] for v in VECTORS if v["expected"] != "drop"})
        batches = [texts[start : start + 20] for start in range(0, len(texts), 20)]

        answers = [await rig.submit(_skeleton(text) for text in batch) for batch in batches]

        assert sum(a.accepted for a in answers) == len(texts)
        assert sum(a.rejected_pii for a in answers) == 0

    async def test_messages_of_one_format_make_one_cluster(self, rig: Rig) -> None:
        for device, merchant in enumerate(["کافه لمیز", "اسنپ فود", "رستوران شماره <NUM>"]):
            await rig.submit([_skeleton(FORMAT.format(merchant), device)])

        assert len(due(rig.components.skeletons, datetime.now(UTC), k=3)) == 1

    async def test_a_thousand_skeletons_with_values_and_none_is_kept(self, rig: Rig) -> None:
        """SC-003."""
        cases = thousand_cases()
        refused = 0
        for start in range(0, len(cases), 20):
            answer = await rig.submit(_skeleton(text) for text in cases[start : start + 20])
            refused += answer.rejected_pii

        assert refused == len(set(cases)) == 1000
        assert due(rig.components.skeletons, datetime.now(UTC), k=1) == []

    @pytest.mark.parametrize(
        ("field", "value"),
        [("sender_id", "09120000000"), ("bank_id", "6037990000000006"), ("bank_id", "سارا")],
    )
    async def test_a_value_next_to_the_text_is_refused_like_one_in_it(
        self, rig: Rig, field: str, value: str
    ) -> None:
        answer = await rig.submit([_skeleton(changes={field: value}), _skeleton(device=2)])

        assert (answer.accepted, answer.rejected_pii) == (1, 1)

    @pytest.mark.parametrize(
        "changes",
        [
            {"bank_id": ""},
            {"sender_id": ""},
            {"skeleton_text": ""},
            {"contributor_hmac": b""},
            {"contributor_hmac": b"short"},
            {"skeleton_hash": ""},
            {"skeleton_hash": "0" * 64},  # of some other text
        ],
        ids=str,
    )
    async def test_an_incomplete_skeleton_stores_nothing(
        self, rig: Rig, changes: dict[str, str | bytes]
    ) -> None:
        request = admin_pb2.SubmitSkeletonsRequest(
            skeletons=[_skeleton(), _skeleton(changes=changes)]
        )

        code = await _fails(rig.induction.SubmitSkeletons(request))

        assert code == grpc.StatusCode.INVALID_ARGUMENT
        assert due(rig.components.skeletons, datetime.now(UTC), k=1) == []

    @pytest.mark.parametrize("count", [0, 21])
    async def test_between_one_and_twenty(self, rig: Rig, count: int) -> None:
        skeletons = [_skeleton(device=n) for n in range(count)]
        request = admin_pb2.SubmitSkeletonsRequest(skeletons=skeletons)

        assert (
            await _fails(rig.induction.SubmitSkeletons(request)) == grpc.StatusCode.INVALID_ARGUMENT
        )

    async def test_as_long_as_the_public_api_allows(self, rig: Rig) -> None:
        longest = "<AMT> " + "ا" * 1018
        assert len(longest) == 1024

        assert (await rig.submit([_skeleton(longest)])).accepted == 1

        request = admin_pb2.SubmitSkeletonsRequest(skeletons=[_skeleton(longest + "ا")])
        assert (
            await _fails(rig.induction.SubmitSkeletons(request)) == grpc.StatusCode.INVALID_ARGUMENT
        )

    async def test_a_refusal_is_counted(self, rig: Rig) -> None:
        labels = {"stage": "skeleton", "kind": "digit_run"}
        before = REGISTRY.get_sample_value("pii_gate_hits_total", labels) or 0.0

        await rig.submit([_skeleton("<AMT> ۱۲")])

        assert REGISTRY.get_sample_value("pii_gate_hits_total", labels) == before + 1


class TestListClusterSamples:
    async def test_the_third_device_makes_a_cluster_visible(self, rig: Rig) -> None:
        await rig.submit([_skeleton(FORMAT.format(name), 1) for name in ("لمیز", "ویونا", "رئال")])
        await rig.submit([_skeleton(FORMAT.format("بهار رستوران"), 2)])
        cluster = rig.cluster()
        request = admin_pb2.ListClusterSamplesRequest(cluster_id=cluster)
        assert await _fails(rig.induction.ListClusterSamples(request)) == grpc.StatusCode.NOT_FOUND

        await rig.submit([_skeleton(FORMAT.format("اسنپ فود"), 3)])

        (sample,) = await rig.samples(cluster)
        assert sample.skeleton_text == SHOWN
        assert sample.device_count == 3

    async def test_no_more_than_asked_for(self, rig: Rig) -> None:
        between = [" ", "، ", ". ", " - ", " / ", " ... ", "! ", "; ", " _ ", "؛ ", "؟ ", "* "]
        variants = [f"برداشت{mark}مبلغ <AMT> ریال" for mark in between]
        for number, text in enumerate(variants):
            await rig.submit([_skeleton(text, device=number * 3 + n) for n in range(3)])
        cluster = rig.cluster()

        assert len(await rig.samples(cluster)) == 5
        assert len(await rig.samples(cluster, 2)) == 2
        assert len(await rig.samples(cluster, 10)) == 10

    @pytest.mark.parametrize(
        ("cluster", "limit"), [("", 0), ("", 5), ("abc", 11), ("abc", -1)], ids=str
    )
    async def test_invalid(self, rig: Rig, cluster: str, limit: int) -> None:
        request = admin_pb2.ListClusterSamplesRequest(cluster_id=cluster, limit=limit)

        code = await _fails(rig.induction.ListClusterSamples(request))

        assert code == grpc.StatusCode.INVALID_ARGUMENT

    async def test_an_unknown_cluster(self, rig: Rig) -> None:
        request = admin_pb2.ListClusterSamplesRequest(cluster_id="abc")

        code = await _fails(rig.induction.ListClusterSamples(request))

        assert code == grpc.StatusCode.NOT_FOUND

    async def test_no_device_reaches_the_wire(self, rig: Rig) -> None:
        """INV-9: text that devices share and a count, for every message of the catalog."""
        for sample in catalog_messages():
            for device in range(3):
                await rig.submit([_skeleton(sample.skeleton, device, {"bank_id": sample.bank_id})])

        for cluster in due(rig.components.skeletons, datetime.now(UTC), k=3):
            request = admin_pb2.ListClusterSamplesRequest(cluster_id=cluster)
            wire = (await rig.induction.ListClusterSamples(request)).SerializeToString()
            for device in range(3):
                assert _hmac(device) not in wire
                assert _hmac(device).hex().encode() not in wire

        fields = set(admin_pb2.ClusterSample.DESCRIPTOR.fields_by_name)
        # Adding a field here means showing it does not carry per-user content (INV-9).
        assert fields == {"skeleton_text", "device_count"}


class TestRejectProposal:
    async def _proposed(self, rig: Rig) -> tuple[str, str]:
        await rig.submit([_skeleton(device=n) for n in range(3)])
        cluster = rig.cluster()
        return cluster, rig.proposal(cluster)

    async def test_closes_it_and_mutes_the_format(self, rig: Rig) -> None:
        cluster, proposal = await self._proposed(rig)

        await rig.induction.RejectProposal(
            admin_pb2.RejectProposalRequest(proposal_id=proposal, reason="تکراری", mute_days=30)
        )

        now = datetime.now(UTC)
        assert due(rig.components.skeletons, now + timedelta(days=29)) == []
        assert due(rig.components.skeletons, now + timedelta(days=31)) == [cluster]

    async def test_a_second_call_changes_nothing(self, rig: Rig) -> None:
        cluster, proposal = await self._proposed(rig)
        for days in (1, 300):
            await rig.induction.RejectProposal(
                admin_pb2.RejectProposalRequest(proposal_id=proposal, mute_days=days)
            )

        soon = datetime.now(UTC) + timedelta(days=2)
        assert due(rig.components.skeletons, soon) == [cluster]

    @pytest.mark.parametrize("proposal", [str(uuid.uuid4()), "not an id", "1"])
    async def test_an_unknown_proposal(self, rig: Rig, proposal: str) -> None:
        request = admin_pb2.RejectProposalRequest(proposal_id=proposal, mute_days=30)

        assert await _fails(rig.induction.RejectProposal(request)) == grpc.StatusCode.NOT_FOUND

    @pytest.mark.parametrize(
        ("proposal", "days"), [("", 30), (str(uuid.uuid4()), 0), (str(uuid.uuid4()), 366)], ids=str
    )
    async def test_invalid(self, rig: Rig, proposal: str, days: int) -> None:
        request = admin_pb2.RejectProposalRequest(proposal_id=proposal, mute_days=days)

        code = await _fails(rig.induction.RejectProposal(request))

        assert code == grpc.StatusCode.INVALID_ARGUMENT
