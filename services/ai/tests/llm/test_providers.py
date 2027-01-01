import asyncio
import json
import time
from types import SimpleNamespace
from typing import Any

import httpx
import pytest

from smartfinance_ai.llm import CompletionRequest, Message, OpenAICompatibleProvider, ProviderError

REQUEST = CompletionRequest(
    messages=(Message("system", "classify"), Message("user", "اسنپ")),
    json_schema={"type": "object", "properties": {"category_id": {"type": "string"}}},
    schema_name="classification",
)


def _provider(handler: Any) -> tuple[OpenAICompatibleProvider, list[httpx.Request]]:
    seen: list[httpx.Request] = []

    def record(request: httpx.Request) -> httpx.Response:
        seen.append(request)
        response: httpx.Response = handler(request)
        return response

    client = httpx.AsyncClient(
        base_url="https://llm.test/v1", transport=httpx.MockTransport(record)
    )
    provider = OpenAICompatibleProvider(
        name="p", base_url="unused", model="m-1", api_key="sk-test", timeout_s=1, client=client
    )
    return provider, seen


def _ok(content: str, **extra: Any) -> httpx.Response:
    body = {
        "model": "m-1-2026",
        "choices": [{"message": {"content": content}}],
        "usage": {"prompt_tokens": 120, "completion_tokens": 9},
        **extra,
    }
    return httpx.Response(200, json=body)


async def test_sends_structured_output_request_and_parses_answer() -> None:
    provider, seen = _provider(lambda _: _ok('{"category_id": "transport.ride_hailing"}'))

    result = await provider.complete(REQUEST)

    body = json.loads(seen[0].content)
    assert seen[0].url.path == "/v1/chat/completions"
    assert seen[0].headers["authorization"] == "Bearer sk-test"
    assert body["model"] == "m-1"
    assert body["temperature"] == 0.0
    assert body["response_format"]["json_schema"]["strict"] is True
    assert body["messages"][1] == {"role": "user", "content": "اسنپ"}
    assert result.data == {"category_id": "transport.ride_hailing"}
    assert result.model_id == "m-1-2026"
    assert (result.input_tokens, result.output_tokens) == (120, 9)


async def test_a_connection_survives_a_quiet_time(monkeypatch: pytest.MonkeyPatch) -> None:
    """A new one costs a TCP and a TLS handshake, which can take as long as the answer."""
    quiet = 0.0
    clock = SimpleNamespace(monotonic=lambda: time.monotonic() + quiet)
    monkeypatch.setattr("httpcore._async.http11.time", clock)
    connections = 0
    answer = _ok('{"category_id": "food.cafe"}').content

    async def serve(reader: asyncio.StreamReader, writer: asyncio.StreamWriter) -> None:
        nonlocal connections
        connections += 1
        while not reader.at_eof() and (head := await reader.readuntil(b"\r\n\r\n")):
            fields = dict(line.lower().split(b": ", 1) for line in head.split(b"\r\n")[1:-2])
            await reader.readexactly(int(fields[b"content-length"]))
            writer.write(b"HTTP/1.1 200 OK\r\ncontent-length: %d\r\n\r\n" % len(answer) + answer)

    server = await asyncio.start_server(serve, "127.0.0.1", 0)
    port = server.sockets[0].getsockname()[1]
    provider = OpenAICompatibleProvider(
        name="p", base_url=f"http://127.0.0.1:{port}", model="m-1", api_key=None, timeout_s=5
    )
    try:
        await provider.complete(REQUEST)
        quiet = 50.0
        await provider.complete(REQUEST)
    finally:
        await provider.aclose()
        server.close()

    assert connections == 1


@pytest.mark.parametrize(("status", "retryable"), [(429, True), (503, True), (400, False)])
async def test_maps_http_errors(status: int, retryable: bool) -> None:
    provider, _ = _provider(lambda _: httpx.Response(status))

    with pytest.raises(ProviderError) as exc:
        await provider.complete(REQUEST)
    assert exc.value.retryable is retryable


async def test_timeouts_are_retryable() -> None:
    def boom(request: httpx.Request) -> httpx.Response:
        raise httpx.ReadTimeout("slow", request=request)

    provider, _ = _provider(boom)

    with pytest.raises(ProviderError) as exc:
        await provider.complete(REQUEST)
    assert exc.value.retryable


@pytest.mark.parametrize("content", ["not json", "[1, 2]", ""])
async def test_malformed_answers_are_not_retryable(content: str) -> None:
    provider, _ = _provider(lambda _: _ok(content))

    with pytest.raises(ProviderError) as exc:
        await provider.complete(REQUEST)
    assert not exc.value.retryable


def test_requires_model() -> None:
    with pytest.raises(ValueError, match="model"):
        OpenAICompatibleProvider(name="p", base_url="x", model="", api_key=None, timeout_s=1)


def test_request_fingerprint_is_stable_and_content_sensitive() -> None:
    other = CompletionRequest(
        messages=(Message("system", "classify"), Message("user", "تپسی")),
        json_schema=REQUEST.json_schema,
        schema_name="classification",
    )

    same = CompletionRequest(
        messages=REQUEST.messages,
        json_schema=dict(REQUEST.json_schema),
        schema_name="classification",
    )

    assert REQUEST.fingerprint() == same.fingerprint()
    assert REQUEST.fingerprint() != other.fingerprint()


@pytest.mark.parametrize(
    "response",
    [
        httpx.Response(200, text="<html>bad gateway</html>"),
        httpx.Response(200, json=["not", "an", "object"]),
    ],
)
async def test_unparseable_body_is_a_provider_error(response: httpx.Response) -> None:
    provider, _ = _provider(lambda _: response)

    with pytest.raises(ProviderError) as exc:
        await provider.complete(REQUEST)

    assert not exc.value.retryable


async def test_null_usage_counts_as_zero() -> None:
    provider, _ = _provider(lambda _: _ok('{"a": 1}', usage={"prompt_tokens": None}))

    result = await provider.complete(REQUEST)

    assert result.total_tokens == 0
