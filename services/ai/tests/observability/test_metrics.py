import asyncio
import hashlib
import urllib.request

import pytest
from prometheus_client import REGISTRY

from smartfinance_ai.config import Settings
from smartfinance_ai.knowledge import load_taxonomy
from smartfinance_ai.learning import Feedback
from smartfinance_ai.llm import (
    CompletionRequest,
    LlmGateway,
    LlmUnavailableError,
    Message,
    Price,
    ProviderError,
    ScriptedProvider,
    TokenBudget,
)
from smartfinance_ai.observability.metrics import start_metrics_server
from smartfinance_ai.pipeline import Cascade, Direction, Item, Level, Thresholds
from smartfinance_ai.server.app import build_components
from smartfinance_ai.workers.app import build_handlers
from tests.retrieval.fakes import TrigramEmbedder

SETTINGS = Settings(_env_file=None, metrics_port=0)


def _value(name: str, **labels: str) -> float:
    return REGISTRY.get_sample_value(name, labels) or 0.0


def _request() -> CompletionRequest:
    return CompletionRequest((Message("user", "x"),), {"type": "object"}, "s")


async def test_cascade_counts_predictions_per_level_and_pii_hits() -> None:
    components = build_components(SETTINGS, embedder=TrigramEmbedder())
    dictionary = {"level": "dictionary", "decision": "auto_accept"}
    nobody = {"level": "none", "decision": "uncategorized"}
    before = _value("classify_predictions_total", **dictionary)
    before_none = _value("classify_predictions_total", **nobody)
    before_pii = _value("pii_gate_hits_total", stage="classify", kind="card_number")

    await components.cascade.classify(
        [
            Item("1", "SNAPP", Direction.DEBIT),
            Item("2", "SNAPP 6037 9912 3456 7893", Direction.DEBIT),
        ]
    )

    assert _value("classify_predictions_total", **dictionary) == before + 1
    assert _value("classify_predictions_total", **nobody) == before_none + 1
    assert _value("pii_gate_hits_total", stage="classify", kind="card_number") == before_pii + 1
    assert _value("prediction_confidence_count", level=str(Level.DICTIONARY)) >= 1


async def test_failed_level_is_counted() -> None:
    class Broken:
        level = Level.RETRIEVAL

        async def classify(self, items: object) -> dict[str, object]:
            raise RuntimeError("down")

    class Slow:
        level = Level.LLM

        async def classify(self, items: object) -> dict[str, object]:
            await asyncio.sleep(60)
            return {}

    cascade = Cascade(
        [Broken(), Slow()],  # type: ignore[list-item]
        load_taxonomy(1),
        Thresholds(0.9, 0.5),
        level_timeout_s=0.01,
    )
    error_before = _value("cascade_level_failures_total", level="retrieval", reason="error")
    timeout_before = _value("cascade_level_failures_total", level="llm", reason="timeout")

    await cascade.classify([Item("1", "x", Direction.DEBIT)])

    assert _value("cascade_level_failures_total", level="retrieval", reason="error") == (
        error_before + 1
    )
    assert _value("cascade_level_failures_total", level="llm", reason="timeout") == (
        timeout_before + 1
    )


async def test_gateway_accounts_tokens_cost_and_budget() -> None:
    gateway = LlmGateway(
        [ScriptedProvider([{"ok": 1}], name="metered")],  # 100 in, 10 out
        TokenBudget(1_000_000),
        backoff_s=0,
        prices={"metered": Price(input_per_1k=1.0, output_per_1k=2.0)},
    )
    cost_before = _value("llm_cost_usd_total", provider="metered")
    input_before = _value("llm_tokens_total", provider="metered", kind="input")
    calls_before = _value("llm_calls_total", provider="metered", outcome="success")

    await gateway.complete(_request())

    assert _value("llm_tokens_total", provider="metered", kind="input") == input_before + 100
    assert _value("llm_calls_total", provider="metered", outcome="success") == calls_before + 1
    assert _value("llm_cost_usd_total", provider="metered") == pytest.approx(cost_before + 0.12)
    assert _value("llm_budget_remaining_tokens") == 1_000_000 - 110


async def test_gateway_counts_failures_and_budget_rejections() -> None:
    failing = ScriptedProvider([ProviderError("x", retryable=False)], name="failing")
    before = _value("llm_calls_total", provider="failing", outcome="failure")
    with pytest.raises(LlmUnavailableError):
        await LlmGateway([failing], TokenBudget(1_000_000), backoff_s=0).complete(_request())
    assert _value("llm_calls_total", provider="failing", outcome="failure") == before + 1

    rejected = _value("llm_calls_total", provider="-", outcome="budget_exhausted")
    with pytest.raises(LlmUnavailableError):
        await LlmGateway([ScriptedProvider([])], TokenBudget(0), backoff_s=0).complete(_request())
    assert _value("llm_calls_total", provider="-", outcome="budget_exhausted") == rejected + 1


def test_feedback_outcomes_are_counted() -> None:
    handlers, _ = build_handlers(SETTINGS, embedder=TrigramEmbedder())
    before = _value("feedback_outcomes_total", outcome="recorded")

    handlers._aggregator.submit(Feedback("کافه", "food.cafe", hashlib.sha256(b"1").hexdigest()))

    assert _value("feedback_outcomes_total", outcome="recorded") == before + 1


def test_metrics_endpoint_serves_and_port_zero_is_off() -> None:
    start_metrics_server(0)  # no server, no error
    start_metrics_server(59_107)

    with urllib.request.urlopen("http://127.0.0.1:59107/metrics", timeout=3) as response:
        body = response.read().decode()

    assert "classify_predictions_total" in body
    assert "pii_gate_hits_total" in body


def test_no_label_can_carry_merchant_or_user_data() -> None:
    allowed = {"level", "decision", "kind", "stage", "provider", "outcome", "reason", "type", "le"}
    for metric in REGISTRY.collect():
        if metric.name.startswith(("python_", "process_")):
            continue
        for sample in metric.samples:
            assert set(sample.labels) <= allowed, metric.name
