"""VoiceLabelService over a real in-process gRPC server (feature 022)."""

from collections.abc import AsyncIterator
from dataclasses import replace
from datetime import UTC, datetime, timedelta

import grpc
import pytest
from google.protobuf.timestamp_pb2 import Timestamp

from smartfinance.ai.v1 import types_pb2, voice_pb2, voice_pb2_grpc
from smartfinance_ai.config import Settings
from smartfinance_ai.knowledge import load_taxonomy
from smartfinance_ai.knowledge.dictionary import MerchantDictionary
from smartfinance_ai.llm import LlmGateway, ScriptedProvider, TokenBudget
from smartfinance_ai.server.app import build_components, build_server
from smartfinance_ai.server.services import VoiceLabelService
from smartfinance_ai.voice.cache import VoiceResultCache
from smartfinance_ai.voice.merchants import CatalogMerchantResolver
from smartfinance_ai.voice.resolver import VoiceLabelResolver
from smartfinance_ai.voice.transcribe import MAX_AUDIO_BYTES, Transcript

TAXONOMY = load_taxonomy(1)
NOW = datetime(2026, 12, 8, 12, 0, tzinfo=UTC)


class _FakeTranscriber:
    def __init__(self, text: str) -> None:
        self.text = text

    async def transcribe(
        self, audio: bytes, mime_type: str, *, locale: str = "fa", vocabulary: str = ""
    ) -> Transcript:
        return Transcript(self.text, "whisper-test")


def _resolver(
    *,
    llm: bool = True,
    transcript: str = "صد و بیست اسنپ",
    cache: VoiceResultCache | None = None,
) -> VoiceLabelResolver:
    dictionary = MerchantDictionary(TAXONOMY)
    dictionary.load([("اسنپ", "transport.ride_hailing")])
    gateway = None
    if llm:
        answer = {"ref": "r0", "confidence": 0.93, "reason_fa": "نزدیک‌ترین", "merchant": "اسنپ"}
        gateway = LlmGateway([ScriptedProvider([answer], model_id="llm-test")], TokenBudget(10**6))
    return VoiceLabelResolver(
        TAXONOMY,
        CatalogMerchantResolver(dictionary),
        transcriber=_FakeTranscriber(transcript),
        gateway=gateway,
        vocabulary="اسنپ",
        cache=cache,
    )


async def _serve(service: VoiceLabelService) -> AsyncIterator[object]:
    server = grpc.aio.server()
    voice_pb2_grpc.add_VoiceLabelServiceServicer_to_server(service, server)
    port = server.add_insecure_port("127.0.0.1:0")
    await server.start()
    async with grpc.aio.insecure_channel(f"127.0.0.1:{port}") as channel:
        yield voice_pb2_grpc.VoiceLabelServiceStub(channel)
    await server.stop(None)


def _dictionary() -> MerchantDictionary:
    dictionary = MerchantDictionary(TAXONOMY)
    dictionary.load([("اسنپ", "transport.ride_hailing")])
    return dictionary


@pytest.fixture
async def stub() -> AsyncIterator[object]:
    async for client in _serve(VoiceLabelService(_resolver(), _dictionary())):
        yield client


def _when(days_ago: float) -> Timestamp:
    stamp = Timestamp()
    stamp.FromDatetime(NOW - timedelta(days=days_ago))
    return stamp


def _request(**extra: object) -> voice_pb2.ResolveVoiceLabelRequest:
    now = Timestamp()
    now.FromDatetime(NOW)
    return voice_pb2.ResolveVoiceLabelRequest(
        audio=voice_pb2.VoiceAudio(content=b"audio", mime_type="audio/mp4", locale="fa-IR"),
        candidates=[
            voice_pb2.CandidateTransaction(
                row_id="row-new",
                amount_minor=1_235_000,
                currency="IRR",
                direction=types_pb2.DIRECTION_DEBIT,
                occurred_at=_when(3),
                label_source=voice_pb2.LABEL_SOURCE_NONE,
            ),
            voice_pb2.CandidateTransaction(
                row_id="row-old",
                amount_minor=1_150_000,
                currency="IRR",
                direction=types_pb2.DIRECTION_DEBIT,
                occurred_at=_when(20),
                merchant_display="اسنپ",
                category_id="transport.ride_hailing",
                label_source=voice_pb2.LABEL_SOURCE_USER,
            ),
        ],
        taxonomy_version=TAXONOMY.version,
        request_id="req-1",
        now=now,
        **extra,  # type: ignore[arg-type]
    )


async def test_audio_and_candidates_come_back_as_one_proposal(stub) -> None:  # type: ignore[no-untyped-def]
    response = await stub.ResolveVoiceLabel(_request())

    assert response.outcome == voice_pb2.VOICE_OUTCOME_MATCHED
    assert [p.row_id for p in response.proposals] == ["row-new"]
    proposal = response.proposals[0]
    assert proposal.category_id == "transport.ride_hailing"
    assert proposal.merchant_display_fa == "اسنپ"
    assert not proposal.replaces_user_label
    assert response.spoken_amount_minor == 1_200_000
    assert response.transcript == "صد و بیست اسنپ"


async def test_provenance_travels_with_the_answer(stub) -> None:  # type: ignore[no-untyped-def]
    response = await stub.ResolveVoiceLabel(_request())

    assert response.stt_model_id == "whisper-test"
    assert response.model_id == "llm-test"
    assert response.prompt_version == "voice_label@1.3.0"
    assert response.level == types_pb2.LEVEL_LLM


async def test_a_transcript_instead_of_audio_is_accepted(stub) -> None:  # type: ignore[no-untyped-def]
    request = _request()
    request.ClearField("audio")
    request.transcript = "۱۲۰ اسنپ"

    response = await stub.ResolveVoiceLabel(request)

    assert response.outcome == voice_pb2.VOICE_OUTCOME_MATCHED
    assert response.stt_model_id == ""


async def test_an_unknown_taxonomy_version_is_a_failed_precondition(stub) -> None:  # type: ignore[no-untyped-def]
    request = _request()
    request.taxonomy_version = 99

    with pytest.raises(grpc.aio.AioRpcError) as caught:
        await stub.ResolveVoiceLabel(request)

    assert caught.value.code() is grpc.StatusCode.FAILED_PRECONDITION


async def test_too_many_candidates_is_an_invalid_argument(stub) -> None:  # type: ignore[no-untyped-def]
    request = _request()
    for i in range(26):
        request.candidates.append(
            voice_pb2.CandidateTransaction(
                row_id=f"extra-{i}", amount_minor=1_000_000, occurred_at=_when(1)
            )
        )

    with pytest.raises(grpc.aio.AioRpcError) as caught:
        await stub.ResolveVoiceLabel(request)

    assert caught.value.code() is grpc.StatusCode.INVALID_ARGUMENT


async def test_voice_not_configured_is_unavailable() -> None:
    async for client in _serve(VoiceLabelService(None, _dictionary())):
        with pytest.raises(grpc.aio.AioRpcError) as caught:
            await client.ResolveVoiceLabel(_request())  # type: ignore[attr-defined]

        assert caught.value.code() is grpc.StatusCode.UNAVAILABLE


async def test_without_an_llm_the_matcher_still_answers() -> None:
    async for client in _serve(VoiceLabelService(_resolver(llm=False), _dictionary())):
        response = await client.ResolveVoiceLabel(_request())  # type: ignore[attr-defined]

        assert response.outcome == voice_pb2.VOICE_OUTCOME_MATCHED
        assert response.proposals[0].row_id == "row-new"
        assert response.level == types_pb2.LEVEL_DICTIONARY
        assert response.model_id == ""


async def test_a_cached_answer_names_the_cache_as_its_level() -> None:
    service = VoiceLabelService(_resolver(cache=VoiceResultCache()), _dictionary())
    async for client in _serve(service):
        first = await client.ResolveVoiceLabel(_request())  # type: ignore[attr-defined]
        second = await client.ResolveVoiceLabel(_request())  # type: ignore[attr-defined]

        assert first.level == types_pb2.LEVEL_LLM
        assert second.level == types_pb2.LEVEL_CACHE
        assert second.model_id == "llm-test"
        assert [p.row_id for p in second.proposals] == [p.row_id for p in first.proposals]


async def test_the_server_takes_the_longest_recording_the_contract_allows() -> None:
    # The rows travel in the same message as the recording, so the transport limit has
    # to be above the audio limit, not equal to it.
    components = build_components(Settings(_env_file=None, retrieval_enabled=False))
    server, _ = build_server(replace(components, voice=_resolver()))
    port = server.add_insecure_port("127.0.0.1:0")
    await server.start()
    request = _request()
    request.audio.content = b"\0" * MAX_AUDIO_BYTES
    for i in range(23):
        request.candidates.append(
            voice_pb2.CandidateTransaction(
                row_id=f"extra-{i}", amount_minor=9_000_000, occurred_at=_when(1), note="ی" * 200
            )
        )
    try:
        async with grpc.aio.insecure_channel(f"127.0.0.1:{port}") as channel:
            stub = voice_pb2_grpc.VoiceLabelServiceStub(channel)
            response = await stub.ResolveVoiceLabel(request)
    finally:
        await server.stop(None)

    assert response.outcome == voice_pb2.VOICE_OUTCOME_MATCHED
