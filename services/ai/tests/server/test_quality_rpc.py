"""QualityService over a real in-process gRPC server (018 T023)."""

import logging
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager
from datetime import UTC, datetime, timedelta

import grpc
import pytest

from smartfinance.ai.v1 import admin_pb2, admin_pb2_grpc, types_pb2
from smartfinance_ai.pipeline.call_log import (
    CallLogStore,
    FeedbackEntry,
    InMemoryCallLogStore,
    LlmCallEntry,
    RequestEntry,
    hour_of,
)
from smartfinance_ai.quality import Targets
from smartfinance_ai.server.services import QualityService
from tests.quality.usage_contract import answer

DAY = admin_pb2.QUALITY_WINDOW_24H
WEEK = admin_pb2.QUALITY_WINDOW_7D
MONTH = admin_pb2.QUALITY_WINDOW_30D


@asynccontextmanager
async def _serving(
    log: CallLogStore | None, targets: Targets | None = None
) -> AsyncIterator["admin_pb2_grpc.QualityServiceAsyncStub"]:
    server = grpc.aio.server()
    admin_pb2_grpc.add_QualityServiceServicer_to_server(
        QualityService(log, targets or Targets()), server
    )
    port = server.add_insecure_port("127.0.0.1:0")
    await server.start()
    async with grpc.aio.insecure_channel(f"127.0.0.1:{port}") as channel:
        yield admin_pb2_grpc.QualityServiceStub(channel)
    await server.stop(None)


async def _ask(
    log: CallLogStore,
    window: admin_pb2.QualityWindow.ValueType = DAY,
    targets: Targets | None = None,
) -> admin_pb2.GetQualityStatsResponse:
    async with _serving(log, targets) as service:
        return await service.GetQualityStats(admin_pb2.GetQualityStatsRequest(window=window))


async def test_the_dashboard_gets_its_numbers() -> None:
    log, now = InMemoryCallLogStore(), hour_of(datetime.now(UTC))
    log.write(
        [
            *[answer("dictionary", 0.97, at=now)] * 5,
            *[answer("cache", 0.96, at=now)] * 2,
            answer("retrieval", 0.85, decision="suggest", at=now),
            answer("llm", 0.90, at=now),
            answer("none", 0.0, decision="uncategorized", at=now),
            *[RequestEntry(now, ms) for ms in (12, 24, 9)],
            *[LlmCallEntry(now, "transaction_categories", "model-x", 900, 50, 71_000_000)] * 2,
            *[FeedbackEntry(now, "llm", confirmed=True)] * 3,
            FeedbackEntry(now, "dictionary", confirmed=False),
        ]
    )
    asked = datetime.now(UTC)

    stats = await _ask(log)

    assert stats.healthy
    assert stats.predictions_total == 10
    assert {share.level: share.share_bp for share in stats.levels} == {
        types_pb2.LEVEL_CACHE: 2_000,
        types_pb2.LEVEL_DICTIONARY: 5_000,
        types_pb2.LEVEL_RETRIEVAL: 1_000,
        types_pb2.LEVEL_LLM: 1_000,
        types_pb2.LEVEL_NONE: 1_000,
    }
    assert (stats.offline_resolved_bp, stats.llm_share_bp) == (8_000, 1_000)
    assert [(b.min_bp, b.max_bp, b.share_bp) for b in stats.buckets] == [
        (9_500, 10_000, 7_000),
        (8_000, 9_500, 2_000),
        (0, 8_000, 1_000),
    ]
    assert stats.calibrated_accuracy_bp == 7_500
    assert stats.p95_latency_ms == 24
    assert stats.llm_cost_usd_cents == 142
    assert abs(stats.generated_at.ToDatetime(UTC) - asked) < timedelta(seconds=30)


@pytest.mark.parametrize(("window", "seen"), [(DAY, 2), (WEEK, 3), (MONTH, 4)])
async def test_a_window_reaches_back_as_far_as_its_name(
    window: admin_pb2.QualityWindow.ValueType, seen: int
) -> None:
    log, now = InMemoryCallLogStore(), hour_of(datetime.now(UTC))
    hours = (0, 24, 7 * 24, 30 * 24, 30 * 24 + 1)
    log.write([answer(at=now - timedelta(hours=age)) for age in hours])

    assert (await _ask(log, window)).predictions_total == seen


async def test_an_empty_log_is_all_zeros_and_healthy() -> None:
    stats = await _ask(InMemoryCallLogStore(), targets=Targets(0.1, 0.1, 0.9))

    assert stats.healthy
    assert stats.predictions_total == stats.p95_latency_ms == stats.llm_cost_usd_cents == 0
    assert stats.calibrated_accuracy_bp == 0
    assert len(stats.levels) == 5
    assert len(stats.buckets) == 3


async def test_a_failing_gate_is_named_in_the_log(caplog: pytest.LogCaptureFixture) -> None:
    log = InMemoryCallLogStore()
    log.write([answer("llm", at=hour_of(datetime.now(UTC)))])

    with caplog.at_level(logging.WARNING):
        stats = await _ask(log, targets=Targets(max_llm_share=0.1))

    assert not stats.healthy
    (record,) = [r for r in caplog.records if r.message == "quality gate failing"]
    assert record.__dict__["gates"] == ["llm_share 1.000 vs target 0.100"]


@pytest.mark.parametrize("window", [admin_pb2.QUALITY_WINDOW_UNSPECIFIED, 99])
async def test_a_window_nobody_defined_is_refused(
    window: admin_pb2.QualityWindow.ValueType,
) -> None:
    with pytest.raises(grpc.aio.AioRpcError) as error:
        await _ask(InMemoryCallLogStore(), window)

    assert error.value.code() == grpc.StatusCode.INVALID_ARGUMENT


async def test_without_a_database_there_is_no_log_to_read() -> None:
    async with _serving(None) as service:
        with pytest.raises(grpc.aio.AioRpcError) as error:
            await service.GetQualityStats(admin_pb2.GetQualityStatsRequest(window=DAY))

    assert error.value.code() == grpc.StatusCode.UNAVAILABLE
