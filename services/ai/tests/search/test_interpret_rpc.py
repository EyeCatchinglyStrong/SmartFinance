"""InterpretLedgerQuery over a real in-process gRPC server."""

from collections.abc import AsyncIterator
from contextlib import asynccontextmanager
from typing import Any

import grpc
import pytest

from smartfinance.ai.v1 import knowledge_pb2, knowledge_pb2_grpc
from smartfinance_ai.config import Settings
from smartfinance_ai.llm import LlmGateway, ScriptedProvider, TokenBudget
from smartfinance_ai.server.app import build_components, build_server
from tests.retrieval.fakes import TrigramEmbedder

ANSWER = {
    "about_transactions": True,
    "category_ids": ["entertainment.events"],
    "merchants": [],
    "direction": "any",
    "text_terms": [],
}


@asynccontextmanager
async def _serving(
    provider: ScriptedProvider, *, model: bool = True
) -> "AsyncIterator[knowledge_pb2_grpc.KnowledgeServiceAsyncStub]":
    components = build_components(
        Settings(_env_file=None, retrieval_enabled=model),
        gateway=LlmGateway([provider], TokenBudget(1_000_000), backoff_s=0),
        embedder=TrigramEmbedder(),
    )
    server, _ = build_server(components)
    port = server.add_insecure_port("127.0.0.1:0")
    await server.start()
    try:
        async with grpc.aio.insecure_channel(f"127.0.0.1:{port}") as channel:
            yield knowledge_pb2_grpc.KnowledgeServiceStub(channel)
    finally:
        await server.stop(0)


def _request(query: str, **fields: Any) -> knowledge_pb2.InterpretLedgerQueryRequest:
    fields = {"today_jalali": "1405-08-15", "taxonomy_version": 1, "locale": "fa", **fields}
    return knowledge_pb2.InterpretLedgerQueryRequest(query=query, **fields)


async def test_every_part_of_the_filter_is_on_the_wire() -> None:
    async with _serving(ScriptedProvider([])) as stub:
        coffee = await stub.InterpretLedgerQuery(
            _request("قهوه‌های ماه پیش بین ۲۰۰ تا ۵۰۰ هزار تومان")
        )
        shop = await stub.InterpretLedgerQuery(_request("دیجی کالا"))

    assert list(coffee.filter.category_ids) == ["food.cafe"]
    assert coffee.filter.direction == "debit"
    assert (coffee.filter.jalali_from, coffee.filter.jalali_to) == ("1405-07-01", "1405-07-30")
    assert coffee.filter.amount_min_minor == 2_000_000
    assert coffee.filter.amount_max_minor == 5_000_000
    assert coffee.explanation_fa == "کافه و کافی‌شاپ، مهر ۱۴۰۵، از ۲۰۰ هزار تا ۵۰۰ هزار تومان"
    assert coffee.confidence == pytest.approx(0.95)
    assert (coffee.model_id, coffee.prompt_version) == ("rules", "")

    assert shop.filter.merchants[0].merchant_key == "دیجیکالا"
    assert shop.filter.merchants[0].text == "دیجی کالا"
    assert shop.filter.merchants[0].category_id == "shopping.online"
    assert shop.filter.merchants[0].score == pytest.approx(1.0)
    assert (shop.filter.jalali_from, shop.filter.jalali_to) == ("", "")
    assert (shop.filter.amount_min_minor, shop.filter.amount_max_minor) == (0, 0)


@pytest.mark.parametrize(
    ("fields", "calls"), [({}, 1), ({"allow_llm": True}, 1), ({"allow_llm": False}, 0)]
)
async def test_the_llm_is_used_unless_the_caller_says_no(
    fields: dict[str, Any], calls: int
) -> None:
    provider = ScriptedProvider([ANSWER], model_id="model-x")

    async with _serving(provider) as stub:
        response = await stub.InterpretLedgerQuery(_request("سینما با بچه‌ها", **fields))

    assert len(provider.requests) == calls
    assert list(response.filter.category_ids) == ["entertainment.events"]
    assert response.model_id == ("model-x" if calls else "fake/trigram@0")
    assert response.prompt_version == ("search@1.0.0" if calls else "")
    assert "entertainment.events" in response.retrieved_ids


@pytest.mark.parametrize(
    ("request_", "code"),
    [
        (_request("   "), grpc.StatusCode.INVALID_ARGUMENT),
        (_request("قهوه", today_jalali=""), grpc.StatusCode.INVALID_ARGUMENT),
        (_request("قهوه", today_jalali="2026-11-06"), grpc.StatusCode.INVALID_ARGUMENT),
        (_request("قهوه", today_jalali="1405-13-01"), grpc.StatusCode.INVALID_ARGUMENT),
        (_request("کارت 6037 9912 3456 7893"), grpc.StatusCode.INVALID_ARGUMENT),
        (_request("قهوه", taxonomy_version=99), grpc.StatusCode.FAILED_PRECONDITION),
    ],
)
async def test_a_bad_request_is_refused(
    request_: knowledge_pb2.InterpretLedgerQueryRequest, code: grpc.StatusCode
) -> None:
    async with _serving(ScriptedProvider([])) as stub:
        with pytest.raises(grpc.aio.AioRpcError) as refused:
            await stub.InterpretLedgerQuery(request_)

    assert refused.value.code() is code
    assert "6037" not in (refused.value.details() or "")


async def test_without_the_embedding_model_it_is_unavailable() -> None:
    async with _serving(ScriptedProvider([]), model=False) as stub:
        with pytest.raises(grpc.aio.AioRpcError) as refused:
            await stub.InterpretLedgerQuery(_request("قهوه"))

    assert refused.value.code() is grpc.StatusCode.UNAVAILABLE
