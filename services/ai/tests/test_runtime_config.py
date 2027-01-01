"""Thresholds and routing changing under a running service."""

import asyncio
import json
import logging
from collections.abc import AsyncIterator
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any

import grpc
import pytest
from prometheus_client import REGISTRY

from smartfinance.ai.v1 import classifier_pb2, classifier_pb2_grpc, types_pb2
from smartfinance_ai import runtime_config as runtime_module
from smartfinance_ai.__main__ import main
from smartfinance_ai.config import Settings
from smartfinance_ai.knowledge import load_taxonomy
from smartfinance_ai.llm import (
    CompletionRequest,
    LlmGateway,
    Message,
    OpenAICompatibleProvider,
    Price,
    ProviderError,
    ScriptedProvider,
    TokenBudget,
    build_gateway,
    gateway_prices,
)
from smartfinance_ai.llm.resilience import BreakerState
from smartfinance_ai.pipeline import Cascade, Decision, Direction, Item, Level, Thresholds
from smartfinance_ai.pipeline.types import Candidate, PreparedItem
from smartfinance_ai.runtime_config import (
    RuntimeConfig,
    RuntimeConfigError,
    follow_runtime_config,
    overlay,
    read_effective_settings,
)
from smartfinance_ai.server.app import Components, build_components, build_server
from smartfinance_ai.workers.app import build_handlers
from tests.retrieval.fakes import TrigramEmbedder

CAFE = Item("1", "کافه لمیز", Direction.DEBIT)


def _runtime(components: Components) -> RuntimeConfig:
    assert components.runtime is not None
    return components.runtime


def _reloads(outcome: str) -> float:
    return REGISTRY.get_sample_value("runtime_config_reloads_total", {"outcome": outcome}) or 0.0


@dataclass
class FakeLlm:
    """A real OpenAI-compatible HTTP endpoint on localhost, recording who asked what."""

    category_id: str = "food.cafe"
    models: list[str] = field(default_factory=list)
    keys: list[str] = field(default_factory=list)
    port: int = 0
    delay_s: float = 0.0

    @property
    def url(self) -> str:
        return f"http://127.0.0.1:{self.port}/v1"

    async def _serve(self, reader: asyncio.StreamReader, writer: asyncio.StreamWriter) -> None:
        head = (await reader.readuntil(b"\r\n\r\n")).decode().lower()
        length = int(head.split("content-length: ")[1].split("\r\n")[0])
        body = json.loads(await reader.readexactly(length))
        self.models.append(body["model"])
        if "authorization: " in head:
            self.keys.append(head.split("authorization: ")[1].split("\r\n")[0])
        await asyncio.sleep(self.delay_s)
        answer = {"results": [{"ref": "0", "category_id": self.category_id, "confidence": 1.0}]}
        payload = json.dumps(
            {"model": body["model"], "choices": [{"message": {"content": json.dumps(answer)}}]}
        ).encode()
        writer.write(
            b"HTTP/1.1 200 OK\r\nContent-Type: application/json\r\nConnection: close\r\n"
            + f"Content-Length: {len(payload)}\r\n\r\n".encode()
            + payload
        )
        await writer.drain()
        writer.close()


@pytest.fixture
async def endpoints() -> AsyncIterator[tuple[FakeLlm, FakeLlm]]:
    first, second = FakeLlm(), FakeLlm()
    servers = []
    for fake in (first, second):
        server = await asyncio.start_server(fake._serve, "127.0.0.1", 0)
        fake.port = server.sockets[0].getsockname()[1]
        servers.append(server)
    yield first, second
    for server in servers:
        server.close()


def _settings(path: Path, **kw: Any) -> Settings:
    return Settings(_env_file=None, retrieval_enabled=False, runtime_config_file=path, **kw)


class TestOverlay:
    BASE = Settings(_env_file=None, t_auto=0.9, llm_api_key="secret-key", llm_model="env-model")  # type: ignore[arg-type]

    def test_file_overrides_and_the_rest_stays_from_the_environment(self) -> None:
        effective = overlay(self.BASE, b't_auto = 0.95\nllm_order = ["fallback"]\n')

        assert effective.t_auto == 0.95
        assert effective.llm_order == ("fallback",)
        assert effective.llm_model == "env-model"
        assert effective.llm_api_key is not None
        assert effective.llm_api_key.get_secret_value() == "secret-key"

    def test_environment_does_not_win_over_the_file(self, monkeypatch: pytest.MonkeyPatch) -> None:
        monkeypatch.setenv("SF_AI_T_AUTO", "0.5")

        assert overlay(self.BASE, b"t_auto = 0.95").t_auto == 0.95

    def test_a_price_in_the_file_is_as_exact_as_one_in_the_environment(self) -> None:
        raw = b"llm_input_usd_per_1k = 0.00075\nllm_output_usd_per_1k = 0.0045\n"

        assert gateway_prices(overlay(self.BASE, raw)) == {"primary": Price(75_000, 450_000)}

    @pytest.mark.parametrize(
        ("raw", "named"),
        [
            (b"t_auto = ", "not a TOML"),
            (b"\xff\xfe", "not a TOML"),
            (b"t_atuo = 0.9", "t_atuo"),
            (b"grpc_port = 1", "grpc_port"),
            (b't_auto = "high"', "t_auto"),
            (b"t_auto = 1.5", "t_auto"),
            (b"t_auto = 0.5\nt_suggest = 0.6", "t_suggest"),
            (b'llm_order = ["third"]', "llm_order"),
            (b'llm_order = ["primary", "primary"]', "repeat"),
            (b"llm_max_retries = 9", "llm_max_retries"),
        ],
    )
    def test_invalid_file_is_rejected(self, raw: bytes, named: str) -> None:
        with pytest.raises(RuntimeConfigError, match=named):
            overlay(self.BASE, raw)

    def test_secret_in_the_file_is_rejected_without_quoting_it(self) -> None:
        with pytest.raises(RuntimeConfigError) as exc:
            overlay(self.BASE, b'llm_api_key = "leaked-value"')

        assert "llm_api_key" in str(exc.value)
        assert "leaked-value" not in str(exc.value)

    def test_rejected_value_is_not_quoted(self) -> None:
        with pytest.raises(RuntimeConfigError) as exc:
            overlay(self.BASE, b't_auto = "leaked-value"')

        assert "leaked-value" not in str(exc.value)


class TestStartup:
    def test_no_file_means_environment_only(self) -> None:
        settings = Settings(_env_file=None, retrieval_enabled=False)

        assert read_effective_settings(settings) == (settings, None)
        assert build_components(settings).runtime is None

    def test_starts_with_the_file_applied(self, tmp_path: Path) -> None:
        path = tmp_path / "runtime.toml"
        path.write_text("t_auto = 0.95\nt_suggest = 0.4\n")

        components = build_components(_settings(path))

        assert components.cascade.thresholds == Thresholds(0.95, 0.4)

    @pytest.mark.parametrize("content", ["t_auto = 1.5", None])
    def test_bad_or_missing_file_stops_startup(self, tmp_path: Path, content: str | None) -> None:
        path = tmp_path / "runtime.toml"
        if content is not None:
            path.write_text(content)

        with pytest.raises(RuntimeConfigError):
            build_components(_settings(path))

    def test_check_config_prints_the_effective_values(
        self,
        tmp_path: Path,
        monkeypatch: pytest.MonkeyPatch,
        capsys: pytest.CaptureFixture[str],
    ) -> None:
        path = tmp_path / "runtime.toml"
        path.write_text("t_auto = 0.95")
        monkeypatch.setenv("SF_AI_RUNTIME_CONFIG_FILE", str(path))

        assert main(["check-config"]) == 0

        out = capsys.readouterr().out
        assert json.loads(out[out.index("{\n") :])["t_auto"] == 0.95

    def test_check_config_fails_on_a_bad_file(
        self, tmp_path: Path, monkeypatch: pytest.MonkeyPatch
    ) -> None:
        path = tmp_path / "runtime.toml"
        path.write_text("port = 1")
        monkeypatch.setenv("SF_AI_RUNTIME_CONFIG_FILE", str(path))

        assert main(["check-config"]) == 1


class TestThresholds:
    async def test_change_flips_decisions_over_grpc_without_a_restart(self, tmp_path: Path) -> None:
        path = tmp_path / "runtime.toml"
        path.write_text("t_auto = 0.9")
        components = build_components(_settings(path))
        server, _ = build_server(components)
        port = server.add_insecure_port("127.0.0.1:0")
        await server.start()
        request = classifier_pb2.ClassifyRequest(
            items=[classifier_pb2.ClassifyItem(item_id="1", merchant_text="SNAPP")]
        )
        async with grpc.aio.insecure_channel(f"127.0.0.1:{port}") as channel:
            stub = classifier_pb2_grpc.ClassifierServiceStub(channel)
            before = await stub.Classify(request)

            # A dictionary hit has confidence 0.97.
            path.write_text("t_auto = 0.99")
            assert await _runtime(components).reload()
            after = await stub.Classify(request)
        await server.stop(None)

        assert before.predictions[0].decision == types_pb2.DECISION_AUTO_ACCEPT
        assert after.predictions[0].decision == types_pb2.DECISION_SUGGEST

    async def test_metric_shows_what_is_in_force(self, tmp_path: Path) -> None:
        path = tmp_path / "runtime.toml"
        path.write_text("t_auto = 0.91")
        components = build_components(_settings(path))

        path.write_text("t_auto = 0.93")
        await _runtime(components).reload()

        assert REGISTRY.get_sample_value("cascade_threshold", {"kind": "auto"}) == 0.93

    async def test_batch_in_progress_keeps_the_thresholds_it_started_with(self) -> None:
        cascade: Cascade

        class Reloading:
            level = Level.RETRIEVAL

            async def classify(self, items: list[PreparedItem]) -> dict[str, Candidate]:
                cascade.set_thresholds(Thresholds(0.99, 0.9))
                return {i.item_id: Candidate("food.cafe", 0.95, Level.RETRIEVAL) for i in items}

        cascade = Cascade([Reloading()], load_taxonomy(1), Thresholds(0.9, 0.5))  # type: ignore[list-item]

        (during,) = await cascade.classify([CAFE])
        (after,) = await cascade.classify([CAFE])

        assert during.decision is Decision.AUTO_ACCEPT
        assert after.decision is Decision.SUGGEST

    async def test_worker_follows_too(self, tmp_path: Path) -> None:
        path = tmp_path / "runtime.toml"
        path.write_text("t_auto = 0.9")
        _, components = build_handlers(_settings(path), embedder=TrigramEmbedder())

        path.write_text("t_auto = 0.99")
        await _runtime(components).reload()

        assert components.cascade.thresholds.auto == 0.99


class TestBadChanges:
    async def test_invalid_file_keeps_last_good_and_is_reported_once(
        self, tmp_path: Path, caplog: pytest.LogCaptureFixture
    ) -> None:
        path = tmp_path / "runtime.toml"
        path.write_text("t_auto = 0.95")
        components = build_components(_settings(path))
        runtime = _runtime(components)
        rejected = _reloads("rejected")

        path.write_text("t_auto = 2.0")
        with caplog.at_level(logging.ERROR):
            assert not await runtime.reload()
            assert not await runtime.reload()

        assert components.cascade.thresholds.auto == 0.95
        assert _reloads("rejected") == rejected + 1
        assert caplog.text.count("runtime config rejected") == 1

        path.write_text("t_auto = 0.96")
        assert await runtime.reload()
        assert components.cascade.thresholds.auto == 0.96

    async def test_missing_file_keeps_last_good(self, tmp_path: Path) -> None:
        path = tmp_path / "runtime.toml"
        path.write_text("t_auto = 0.95")
        components = build_components(_settings(path))
        rejected = _reloads("rejected")

        path.unlink()

        assert not await _runtime(components).reload()
        assert components.cascade.thresholds.auto == 0.95
        assert _reloads("rejected") == rejected + 1

    async def test_removing_a_key_goes_back_to_the_environment(self, tmp_path: Path) -> None:
        path = tmp_path / "runtime.toml"
        path.write_text("t_auto = 0.95")
        components = build_components(_settings(path, t_auto=0.8))

        path.write_text("")
        await _runtime(components).reload()

        assert components.cascade.thresholds.auto == 0.8

    async def test_unchanged_file_is_not_applied_again(self, tmp_path: Path) -> None:
        path = tmp_path / "runtime.toml"
        path.write_text("t_auto = 0.95")
        components = build_components(_settings(path))

        assert not await _runtime(components).reload()

    async def test_provider_without_a_model_rejects_the_whole_file(
        self, tmp_path: Path, endpoints: tuple[FakeLlm, FakeLlm]
    ) -> None:
        path = tmp_path / "runtime.toml"
        path.write_text("t_auto = 0.9")
        components = build_components(_settings(path))

        path.write_text(f't_auto = 0.99\nllm_base_url = "{endpoints[0].url}"\n')

        assert not await _runtime(components).reload()
        assert components.cascade.thresholds.auto == 0.9
        assert not components.gateway.enabled

    async def test_follower_picks_up_a_change_and_survives_a_bad_one(self, tmp_path: Path) -> None:
        path = tmp_path / "runtime.toml"
        path.write_text("t_auto = 0.9")
        components = build_components(_settings(path))
        follower = asyncio.create_task(follow_runtime_config(_runtime(components), 0.01))
        try:
            path.write_text("not toml =")
            await asyncio.sleep(0.05)
            path.write_text("t_auto = 0.95")
            async with asyncio.timeout(5):
                while components.cascade.thresholds.auto != 0.95:
                    await asyncio.sleep(0.01)
        finally:
            follower.cancel()


class TestRouting:
    @staticmethod
    def _components(
        path: Path, first: FakeLlm, second: FakeLlm, **kw: Any
    ) -> tuple[Components, RuntimeConfig]:
        settings = _settings(
            path,
            llm_base_url=first.url,
            llm_model="model-a",
            llm_api_key="key-a",
            llm_fallback_base_url=second.url,
            llm_fallback_model="model-b",
            llm_fallback_api_key="key-b",
            **kw,
        )
        components = build_components(settings)
        return components, _runtime(components)

    async def test_order_change_moves_traffic_and_keeps_the_cache(
        self, tmp_path: Path, endpoints: tuple[FakeLlm, FakeLlm]
    ) -> None:
        first, second = endpoints
        path = tmp_path / "runtime.toml"
        path.write_text("")
        components, runtime = self._components(path, first, second)

        (answered,) = await components.cascade.classify([CAFE])
        assert (answered.level, first.models) == (Level.LLM, ["model-a"])

        path.write_text('llm_order = ["fallback", "primary"]')
        assert await runtime.reload()

        (cached,) = await components.cascade.classify([CAFE])
        (other,) = await components.cascade.classify([Item("2", "بستنی نوبر", Direction.DEBIT)])
        assert cached.level is Level.CACHE
        assert (other.level, other.model_id) == (Level.LLM, "model-b")
        assert first.models == ["model-a"]
        assert second.models == ["model-b"]
        assert second.keys == ["bearer key-b"]

    async def test_draining_a_provider_keeps_the_cache(
        self, tmp_path: Path, endpoints: tuple[FakeLlm, FakeLlm]
    ) -> None:
        first, second = endpoints
        path = tmp_path / "runtime.toml"
        path.write_text("")
        components, runtime = self._components(path, first, second)
        await components.cascade.classify([CAFE])

        path.write_text('llm_order = ["fallback"]')
        await runtime.reload()

        (cached,) = await components.cascade.classify([CAFE])
        assert cached.level is Level.CACHE
        assert components.gateway.model_ids == ("model-b",)

    async def test_empty_order_turns_the_llm_off_and_back_on(
        self, tmp_path: Path, endpoints: tuple[FakeLlm, FakeLlm]
    ) -> None:
        first, second = endpoints
        path = tmp_path / "runtime.toml"
        path.write_text("llm_order = []")
        components, runtime = self._components(path, first, second)

        (off,) = await components.cascade.classify([CAFE])
        assert off.level is Level.NONE
        assert first.models == []

        path.write_text("")
        await runtime.reload()

        (on,) = await components.cascade.classify([CAFE])
        assert on.level is Level.LLM

    async def test_model_change_invalidates_the_cache(
        self, tmp_path: Path, endpoints: tuple[FakeLlm, FakeLlm]
    ) -> None:
        first, second = endpoints
        path = tmp_path / "runtime.toml"
        path.write_text("")
        components, runtime = self._components(path, first, second)
        await components.cascade.classify([CAFE])

        path.write_text('llm_model = "model-c"')
        await runtime.reload()

        (answered,) = await components.cascade.classify([CAFE])
        assert (answered.level, answered.model_id) == (Level.LLM, "model-c")
        assert first.models == ["model-a", "model-c"]
        assert first.keys[-1] == "bearer key-a"

    async def test_host_change_goes_to_the_new_host(
        self, tmp_path: Path, endpoints: tuple[FakeLlm, FakeLlm]
    ) -> None:
        first, second = endpoints
        path = tmp_path / "runtime.toml"
        path.write_text("")
        components, runtime = self._components(path, first, second)

        path.write_text(f'llm_base_url = "{second.url}"')
        await runtime.reload()
        await components.cascade.classify([CAFE])

        assert first.models == []
        assert second.models == ["model-a"]

    async def test_order_change_keeps_breakers_and_a_new_model_gets_a_closed_one(
        self, tmp_path: Path, endpoints: tuple[FakeLlm, FakeLlm]
    ) -> None:
        first, second = endpoints
        path = tmp_path / "runtime.toml"
        path.write_text("")
        components, runtime = self._components(path, first, second, llm_breaker_failures=1)
        gateway = components.gateway
        gateway.breaker("primary").record_failure()
        assert gateway.breaker("primary").state is BreakerState.OPEN

        path.write_text('llm_order = ["fallback", "primary"]')
        await runtime.reload()
        assert gateway.breaker("primary").state is BreakerState.OPEN

        path.write_text('llm_order = ["fallback", "primary"]\nllm_model = "model-c"')
        await runtime.reload()
        assert gateway.breaker("primary").state is BreakerState.CLOSED

    async def test_thresholds_only_change_leaves_providers_alone(
        self, tmp_path: Path, endpoints: tuple[FakeLlm, FakeLlm]
    ) -> None:
        path = tmp_path / "runtime.toml"
        path.write_text("")
        components, runtime = self._components(path, *endpoints)
        before = components.gateway.providers

        path.write_text("t_auto = 0.95")
        await runtime.reload()

        assert all(a is b for a, b in zip(components.gateway.providers, before, strict=True))

    async def test_replaced_provider_is_closed_after_its_calls_could_finish(
        self,
        tmp_path: Path,
        endpoints: tuple[FakeLlm, FakeLlm],
        monkeypatch: pytest.MonkeyPatch,
    ) -> None:
        monkeypatch.setattr(runtime_module, "_RETIRE_MARGIN_S", 0.0)
        path = tmp_path / "runtime.toml"
        path.write_text("")
        components, runtime = self._components(
            path, *endpoints, llm_timeout_s=0.05, llm_max_retries=0
        )
        primary = components.gateway.providers[0]
        assert isinstance(primary, OpenAICompatibleProvider)

        path.write_text('llm_order = ["fallback"]')
        await runtime.reload()

        assert not primary._client.is_closed  # a call may still be on it
        await asyncio.sleep(0.1)
        assert primary._client.is_closed

    async def test_timeout_and_retries_apply(
        self, tmp_path: Path, endpoints: tuple[FakeLlm, FakeLlm]
    ) -> None:
        path = tmp_path / "runtime.toml"
        path.write_text("")
        components, runtime = self._components(path, *endpoints)

        path.write_text("llm_timeout_s = 0.25\nllm_max_retries = 3")
        await runtime.reload()

        primary = components.gateway.providers[0]
        assert isinstance(primary, OpenAICompatibleProvider)
        assert primary._client.timeout.read == 0.25
        assert components.gateway._max_retries == 3


async def test_default_timeouts_let_a_hosted_llm_answer(
    endpoints: tuple[FakeLlm, FakeLlm],
) -> None:
    # 3.3 s is the p95 batch latency measured with the hosted provider (evals/README.md).
    # The old defaults, 2 s a call and 2.5 s a level, cut off nearly every answer.
    slow, _ = endpoints
    slow.delay_s = 3.3
    components = build_components(
        Settings(_env_file=None, retrieval_enabled=False, llm_base_url=slow.url, llm_model="m")
    )

    [prediction] = await components.cascade.classify([CAFE])

    assert prediction.level is Level.LLM
    assert len(slow.models) == 1  # answered on the first attempt


class TestGatewayReroute:
    @staticmethod
    def _request() -> CompletionRequest:
        return CompletionRequest((Message("user", "x"),), {"type": "object"}, "s")

    async def test_call_in_flight_finishes_on_its_route(self) -> None:
        release = asyncio.Event()
        started = asyncio.Event()

        class Held(ScriptedProvider):
            async def complete(self, request: CompletionRequest) -> Any:
                started.set()
                await release.wait()
                return await super().complete(request)

        old = Held([ProviderError("503", retryable=True), {"from": "old"}], name="old")
        new = ScriptedProvider([{"from": "new"}], name="new")
        gateway = LlmGateway([old], TokenBudget(1_000_000), backoff_s=0, max_retries=1)

        in_flight = asyncio.create_task(gateway.complete(self._request()))
        await started.wait()
        gateway.reroute([new], max_retries=0, prices={})
        release.set()

        assert (await in_flight).data == {"from": "old"}  # its retry stayed on the old route
        other = CompletionRequest((Message("user", "y"),), {"type": "object"}, "s")
        assert (await gateway.complete(other)).data == {"from": "new"}

    async def test_new_prices_apply(self) -> None:
        provider = ScriptedProvider([{"ok": 1}], name="repriced")
        gateway = LlmGateway([provider], TokenBudget(1_000_000), backoff_s=0)
        cost = "llm_cost_usd_cents_total", {"provider": "repriced"}
        before = REGISTRY.get_sample_value(*cost) or 0

        # One dollar for 1,000 tokens, and the scripted answer took 100.
        gateway.reroute([provider], max_retries=0, prices={"repriced": Price(100_000_000)})
        await gateway.complete(self._request())

        assert REGISTRY.get_sample_value(*cost) == before + 10


def test_order_comes_from_the_environment_and_leaves_providers_out(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setenv("SF_AI_LLM_ORDER", '["fallback"]')

    settings = Settings(
        _env_file=None,
        llm_base_url="http://a/v1",
        llm_model="a",
        llm_fallback_base_url="http://b/v1",
        llm_fallback_model="b",
    )

    assert build_gateway(settings).model_ids == ("b",)
