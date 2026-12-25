from typing import Any

import httpx
import pytest

from smartfinance_ai.voice.transcribe import (
    MAX_AUDIO_BYTES,
    AudioTooLargeError,
    OpenAICompatTranscriber,
    SttError,
    vocabulary_prompt,
)

AUDIO = b"\x00\x01fake-mp3-bytes"


def _transcriber(handler: httpx.MockTransport, fallback_model: str = "") -> OpenAICompatTranscriber:
    client = httpx.AsyncClient(transport=handler, base_url="https://gateway.test/v1")
    return OpenAICompatTranscriber(
        "https://gateway.test/v1",
        "k",
        "whisper-primary",
        fallback_model=fallback_model,
        client=client,
    )


class TestVocabulary:
    def test_joins_merchant_names_for_the_recognizer(self) -> None:
        assert vocabulary_prompt(["اسنپ", "تپسی"]) == "اسنپ، تپسی"

    def test_drops_duplicates_and_blanks(self) -> None:
        assert vocabulary_prompt(["اسنپ", " اسنپ ", "", "تپسی"]) == "اسنپ، تپسی"

    def test_stops_at_the_character_budget(self) -> None:
        prompt = vocabulary_prompt([f"نام{i}" for i in range(500)], max_chars=30)

        assert len(prompt) <= 30

    def test_normalizes_arabic_letters_and_digits(self) -> None:
        assert vocabulary_prompt(["ديجي كالا"]) == "دیجی کالا"


class TestTranscribe:
    async def test_sends_the_audio_language_and_vocabulary(self) -> None:
        seen: dict[str, Any] = {}

        def handler(request: httpx.Request) -> httpx.Response:
            seen["url"] = str(request.url)
            seen["body"] = request.content
            return httpx.Response(200, json={"text": "صد و بیست اسنپ"})

        result = await _transcriber(httpx.MockTransport(handler)).transcribe(
            AUDIO, "audio/mp4", locale="fa-IR", vocabulary="اسنپ، تپسی"
        )

        body: bytes = seen["body"]
        assert result.text == "صد و بیست اسنپ"
        assert result.model_id == "whisper-primary"
        assert str(seen["url"]).endswith("/audio/transcriptions")
        assert b"whisper-primary" in body
        assert "اسنپ، تپسی".encode() in body
        # The locale is sent as a bare language, which is what the API takes.
        assert b'name="language"\r\n\r\nfa\r\n' in body

    async def test_falls_back_to_the_second_model(self) -> None:
        calls: list[str] = []

        def handler(request: httpx.Request) -> httpx.Response:
            body = request.content
            model = "primary" if b"whisper-primary" in body else "fallback"
            calls.append(model)
            if model == "primary":
                return httpx.Response(503, json={"error": "busy"})
            return httpx.Response(200, json={"text": "اسنپ"})

        result = await _transcriber(
            httpx.MockTransport(handler), fallback_model="whisper-fallback"
        ).transcribe(AUDIO, "audio/mpeg")

        assert calls == ["primary", "fallback"]
        assert result.model_id == "whisper-fallback"

    async def test_every_model_failing_is_unavailable(self) -> None:
        handler = httpx.MockTransport(lambda _: httpx.Response(500, json={}))

        with pytest.raises(SttError):
            await _transcriber(handler, fallback_model="whisper-fallback").transcribe(
                AUDIO, "audio/mpeg"
            )

    async def test_a_response_without_text_is_unavailable(self) -> None:
        handler = httpx.MockTransport(lambda _: httpx.Response(200, json={"duration": 1.0}))

        with pytest.raises(SttError):
            await _transcriber(handler).transcribe(AUDIO, "audio/mpeg")

    async def test_the_transcript_is_normalized(self) -> None:
        handler = httpx.MockTransport(lambda _: httpx.Response(200, json={"text": " ديجي كالا "}))

        assert (await _transcriber(handler).transcribe(AUDIO, "audio/mpeg")).text == "دیجی کالا"

    @pytest.mark.parametrize(
        ("audio", "mime"),
        [(b"", "audio/mpeg"), (b"x" * (MAX_AUDIO_BYTES + 1), "audio/mpeg"), (AUDIO, "video/mp4")],
    )
    async def test_bad_input_is_rejected_before_any_call(self, audio: bytes, mime: str) -> None:
        def handler(request: httpx.Request) -> httpx.Response:  # pragma: no cover
            raise AssertionError("must not reach the network")

        with pytest.raises(AudioTooLargeError):
            await _transcriber(httpx.MockTransport(handler)).transcribe(audio, mime)

    async def test_a_model_name_is_required(self) -> None:
        with pytest.raises(ValueError, match="model name"):
            OpenAICompatTranscriber("https://gateway.test/v1", "k", "")
