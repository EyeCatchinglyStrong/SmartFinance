"""End-to-end over a real in-process gRPC server on an ephemeral port."""

from collections.abc import AsyncIterator
from dataclasses import dataclass

import grpc
import pytest
from grpc_health.v1 import health_pb2, health_pb2_grpc

from smartfinance.ai.v1 import (
    classifier_pb2,
    classifier_pb2_grpc,
    knowledge_pb2,
    knowledge_pb2_grpc,
    types_pb2,
)
from smartfinance_ai.config import Settings
from smartfinance_ai.llm import LlmGateway, ScriptedProvider, TokenBudget
from smartfinance_ai.server.app import build_components, build_server, set_serving


@dataclass
class Client:
    # The async stub types exist only in the generated .pyi, hence the string form.
    classifier: "classifier_pb2_grpc.ClassifierServiceAsyncStub"
    knowledge: "knowledge_pb2_grpc.KnowledgeServiceAsyncStub"
    health: health_pb2_grpc.HealthStub


def _llm_answer(category_id: str, confidence: float) -> dict[str, object]:
    return {"results": [{"ref": "0", "category_id": category_id, "confidence": confidence}]}


@pytest.fixture
async def client() -> AsyncIterator[Client]:
    llm = ScriptedProvider([_llm_answer("food.cafe", 1.0)], model_id="model-x")
    gateway = LlmGateway([llm], TokenBudget(1_000_000), backoff_s=0)
    # Retrieval off: these tests pin which level answers, independent of model files.
    settings = Settings(_env_file=None, retrieval_enabled=False)
    components = build_components(settings, gateway=gateway)
    server, health_servicer = build_server(components)
    port = server.add_insecure_port("127.0.0.1:0")
    await server.start()
    set_serving(health_servicer, True)
    async with grpc.aio.insecure_channel(f"127.0.0.1:{port}") as channel:
        yield Client(
            classifier_pb2_grpc.ClassifierServiceStub(channel),
            knowledge_pb2_grpc.KnowledgeServiceStub(channel),
            health_pb2_grpc.HealthStub(channel),
        )
    await server.stop(None)


def _item(item_id: str, text: str) -> classifier_pb2.ClassifyItem:
    return classifier_pb2.ClassifyItem(
        item_id=item_id, merchant_text=text, direction=types_pb2.DIRECTION_DEBIT
    )


async def test_classify_end_to_end(client: Client) -> None:
    response = await client.classifier.Classify(
        classifier_pb2.ClassifyRequest(
            items=[_item("known", "SNAPP"), _item("new", "کافه لمیز")],
            taxonomy_version=1,
            request_id="r1",
        )
    )

    known, new = response.predictions
    assert response.taxonomy_version == 1
    assert (known.item_id, known.category_id) == ("known", "transport.ride_hailing")
    assert known.level == types_pb2.LEVEL_DICTIONARY
    assert known.decision == types_pb2.DECISION_AUTO_ACCEPT
    assert (new.category_id, new.level) == ("food.cafe", types_pb2.LEVEL_LLM)
    assert new.model_id == "model-x"
    assert new.prompt_version == "classify@1.1.0"
    assert new.merchant_key == "کافهلمیز"


async def test_second_request_is_served_from_cache(client: Client) -> None:
    request = classifier_pb2.ClassifyRequest(items=[_item("a", "کافه لمیز")])
    await client.classifier.Classify(request)

    response = await client.classifier.Classify(request)

    assert response.predictions[0].level == types_pb2.LEVEL_CACHE


async def test_personal_data_is_refused_and_not_repeated(client: Client) -> None:
    leak = _item("leak", "SNAPP 6037 9912 3456 7893")

    response = await client.classifier.Classify(
        classifier_pb2.ClassifyRequest(items=[leak, _item("known", "SNAPP")])
    )

    blocked, known = response.predictions
    assert blocked == classifier_pb2.Prediction(
        item_id="leak",
        decision=types_pb2.DECISION_UNCATEGORIZED,
        level=types_pb2.LEVEL_NONE,
        pii_gate_blocked=True,
    )
    assert known.category_id == "transport.ride_hailing"
    assert not known.pii_gate_blocked


async def test_a_key_answers_for_an_item_without_a_text(client: Client) -> None:
    item = classifier_pb2.ClassifyItem(
        item_id="a", merchant_key="snapp", direction=types_pb2.DIRECTION_DEBIT
    )

    response = await client.classifier.Classify(classifier_pb2.ClassifyRequest(items=[item]))

    assert response.predictions[0].category_id == "transport.ride_hailing"


@pytest.mark.parametrize(
    ("allow_llm", "answered"),
    [(None, True), (True, True), (False, False)],
    ids=["a caller from before the field", "allowed", "budget spent"],
)
async def test_the_caller_decides_whether_the_llm_may_answer(
    client: Client, allow_llm: bool | None, answered: bool
) -> None:
    request = classifier_pb2.ClassifyRequest(items=[_item("new", "کافه لمیز")], allow_llm=allow_llm)

    response = await client.classifier.Classify(request)

    assert (response.predictions[0].level == types_pb2.LEVEL_LLM) is answered


async def test_invalid_batch_is_invalid_argument(client: Client) -> None:
    request = classifier_pb2.ClassifyRequest(items=[_item("dup", "a"), _item("dup", "b")])

    with pytest.raises(grpc.aio.AioRpcError) as exc:
        await client.classifier.Classify(request)
    assert exc.value.code() == grpc.StatusCode.INVALID_ARGUMENT


async def test_unknown_taxonomy_is_failed_precondition(client: Client) -> None:
    request = classifier_pb2.ClassifyRequest(items=[_item("a", "x")], taxonomy_version=7)

    with pytest.raises(grpc.aio.AioRpcError) as exc:
        await client.classifier.Classify(request)
    assert exc.value.code() == grpc.StatusCode.FAILED_PRECONDITION


async def test_dictionary_delta(client: Client) -> None:
    snapshot = await client.knowledge.GetDictionaryDelta(
        knowledge_pb2.GetDictionaryDeltaRequest(since_version=0, taxonomy_version=1)
    )
    up_to_date = await client.knowledge.GetDictionaryDelta(
        knowledge_pb2.GetDictionaryDeltaRequest(since_version=snapshot.current_version)
    )

    assert snapshot.full_snapshot
    assert len(snapshot.entries) > 20
    assert not up_to_date.full_snapshot
    assert list(up_to_date.entries) == []


async def test_health_reports_serving(client: Client) -> None:
    for service in ("", "smartfinance.ai.v1.ClassifierService"):
        response = await client.health.Check(health_pb2.HealthCheckRequest(service=service))
        assert response.status == health_pb2.HealthCheckResponse.SERVING
