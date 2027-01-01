"""TemplateInductionService (018 T019). Logs hold counts and ids, never a skeleton."""

import asyncio
import hashlib
import logging
import uuid
from datetime import UTC, datetime, timedelta

import grpc

from smartfinance.ai.v1 import admin_pb2, admin_pb2_grpc
from smartfinance_ai.induction import pii_gate_skeleton
from smartfinance_ai.induction.cluster import Sample, representative, shape_key
from smartfinance_ai.induction.store import Skeleton, SkeletonStore
from smartfinance_ai.privacy import pii_gate

logger = logging.getLogger(__name__)

MAX_SKELETONS = 20
MAX_SKELETON_CHARS = 1024  # what POST /v1/catalog/skeletons allows
DEFAULT_SAMPLES = 5
MAX_SAMPLES = 10
MAX_MUTE_DAYS = 365


class TemplateInductionService(admin_pb2_grpc.TemplateInductionServiceServicer):
    """``min_devices`` is k: how many devices have to send a format before anybody sees it."""

    def __init__(self, store: SkeletonStore, *, min_devices: int) -> None:
        self._store = store
        self._min_devices = min_devices

    async def SubmitSkeletons(  # noqa: N802 - name fixed by the generated base class
        self,
        request: admin_pb2.SubmitSkeletonsRequest,
        context: grpc.aio.ServicerContext[
            admin_pb2.SubmitSkeletonsRequest, admin_pb2.SubmitSkeletonsResponse
        ],
    ) -> admin_pb2.SubmitSkeletonsResponse:
        if not 1 <= len(request.skeletons) <= MAX_SKELETONS:
            await context.abort(
                grpc.StatusCode.INVALID_ARGUMENT, f"between 1 and {MAX_SKELETONS} skeletons"
            )
        for number, sent in enumerate(request.skeletons):
            problem = _problem(sent)
            if problem:
                await context.abort(
                    grpc.StatusCode.INVALID_ARGUMENT, f"skeletons[{number}]: {problem}"
                )

        now = datetime.now(UTC)
        admitted = [s for s in (_admit(sent, now) for sent in request.skeletons) if s is not None]
        new = await asyncio.to_thread(self._store.submit, admitted) if admitted else 0
        response = admin_pb2.SubmitSkeletonsResponse(
            accepted=new,
            rejected_pii=len(request.skeletons) - len(admitted),
            duplicates=len(admitted) - new,
        )
        logger.info(
            "skeletons submitted",
            extra={
                "accepted": response.accepted,
                "rejected_pii": response.rejected_pii,
                "duplicates": response.duplicates,
            },
        )
        return response

    async def ListClusterSamples(  # noqa: N802 - name fixed by the generated base class
        self,
        request: admin_pb2.ListClusterSamplesRequest,
        context: grpc.aio.ServicerContext[
            admin_pb2.ListClusterSamplesRequest, admin_pb2.ListClusterSamplesResponse
        ],
    ) -> admin_pb2.ListClusterSamplesResponse:
        if not request.cluster_id:
            await context.abort(grpc.StatusCode.INVALID_ARGUMENT, "cluster_id is required")
        if not 0 <= request.limit <= MAX_SAMPLES:
            await context.abort(grpc.StatusCode.INVALID_ARGUMENT, f"limit is at most {MAX_SAMPLES}")
        samples = await asyncio.to_thread(
            self._samples, request.cluster_id, request.limit or DEFAULT_SAMPLES
        )
        if not samples:
            # The same answer for both, so nobody can ask which formats few devices sent.
            await context.abort(grpc.StatusCode.NOT_FOUND, "no such cluster")
        return admin_pb2.ListClusterSamplesResponse(
            samples=[
                admin_pb2.ClusterSample(skeleton_text=s.text, device_count=s.device_count)
                for s in samples
            ]
        )

    async def RejectProposal(  # noqa: N802 - name fixed by the generated base class
        self,
        request: admin_pb2.RejectProposalRequest,
        context: grpc.aio.ServicerContext[
            admin_pb2.RejectProposalRequest, admin_pb2.RejectProposalResponse
        ],
    ) -> admin_pb2.RejectProposalResponse:
        if not request.proposal_id:
            await context.abort(grpc.StatusCode.INVALID_ARGUMENT, "proposal_id is required")
        if not 1 <= request.mute_days <= MAX_MUTE_DAYS:
            await context.abort(
                grpc.StatusCode.INVALID_ARGUMENT, f"mute_days is between 1 and {MAX_MUTE_DAYS}"
            )
        if not await asyncio.to_thread(
            self._reject, request.proposal_id, request.reason, request.mute_days
        ):
            await context.abort(grpc.StatusCode.NOT_FOUND, "no such proposal")
        logger.info("proposal rejected", extra={"mute_days": request.mute_days})
        return admin_pb2.RejectProposalResponse()

    def _samples(self, cluster: str, limit: int) -> list[Sample]:
        members = self._store.members(cluster)
        if len({member.contributor for member in members}) < self._min_devices:
            return []
        return representative(members, self._min_devices, limit)

    def _reject(self, proposal_id: str, reason: str, mute_days: int) -> bool:
        try:
            parsed = uuid.UUID(proposal_id)
        except ValueError:
            return False
        if pii_gate.findings(reason):
            reason = ""  # core keeps what the admin wrote, and nothing here depends on it
        now = datetime.now(UTC)
        muted_until = now + timedelta(days=mute_days)
        return self._store.reject(parsed, reason, muted_until=muted_until, at=now)


def _problem(sent: admin_pb2.Skeleton) -> str:
    """Why a skeleton cannot be used at all, or nothing. Never quotes what was sent."""
    for name in ("bank_id", "sender_id", "skeleton_text"):
        if not getattr(sent, name):
            return f"{name} is required"
    if not 16 <= len(sent.contributor_hmac) <= 64:
        return "contributor_hmac must be 16 to 64 bytes"
    if len(sent.skeleton_text) > MAX_SKELETON_CHARS:
        return f"skeleton_text is longer than {MAX_SKELETON_CHARS} characters"
    if sent.skeleton_hash != hashlib.sha256(sent.skeleton_text.encode()).hexdigest():
        return "skeleton_hash is not the SHA-256 of skeleton_text"
    return ""


def _admit(sent: admin_pb2.Skeleton, now: datetime) -> Skeleton | None:
    if not pii_gate_skeleton.admit_source(sent.bank_id, sent.sender_id):
        return None
    text = pii_gate_skeleton.admit(sent.skeleton_text)
    if text is None:
        return None
    return Skeleton(
        bank_id=sent.bank_id,
        sender_id=sent.sender_id,
        text=text,
        text_hash=sent.skeleton_hash,
        shape_key=shape_key(text),
        contributor=sent.contributor_hmac.hex(),
        bundle_version=sent.bundle_version,
        at=now,
    )
