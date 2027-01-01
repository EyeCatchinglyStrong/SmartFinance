"""Persian speech to text (ADR-0017).

Any OpenAI-compatible ``/audio/transcriptions`` endpoint works; this project points it
at the same gateway the LLM uses. Two things make Persian usable:

- ``language`` is pinned, because the recognizer otherwise drifts out of Persian on
  short clips.
- the merchant dictionary is sent as recognition vocabulary. Brand names are where
  Persian recognition fails, and brand names are what a label needs: measured on this
  project's gateway, the vocabulary turns «اسام» into «اسنپ» and «شاطل» into «شاتل».

The vocabulary is the public merchant seed, identical for every user: it carries no
user data. Audio is sent once, is not retried against a third provider, and is never
written to disk or to a log.
"""

import logging
from collections.abc import Iterable, Sequence
from dataclasses import dataclass
from typing import Protocol

import httpx

from smartfinance_ai.llm.providers import CONNECTION_LIMITS
from smartfinance_ai.normalization import normalize_text

logger = logging.getLogger(__name__)

# About 30 seconds of compressed speech. A label needs a phrase, not a monologue.
MAX_AUDIO_BYTES = 1 << 20
# Whisper-family models ignore a prompt past roughly 224 tokens; keep well inside it.
MAX_VOCABULARY_CHARS = 700
DEFAULT_LOCALE = "fa"

ALLOWED_MIME_TYPES = frozenset(
    {"audio/mp4", "audio/m4a", "audio/mpeg", "audio/ogg", "audio/wav", "audio/x-wav", "audio/webm"}
)


class SttError(RuntimeError):
    """Recognition could not be done. The caller reports UNAVAILABLE."""


class AudioTooLargeError(ValueError):
    """Audio over ``MAX_AUDIO_BYTES``. The caller reports INVALID_ARGUMENT."""


@dataclass(frozen=True, slots=True)
class Transcript:
    text: str
    model_id: str


class Transcriber(Protocol):
    async def transcribe(
        self, audio: bytes, mime_type: str, *, locale: str = DEFAULT_LOCALE, vocabulary: str = ""
    ) -> Transcript: ...


def vocabulary_prompt(names: Iterable[str], max_chars: int = MAX_VOCABULARY_CHARS) -> str:
    """Merchant names as recognition vocabulary, newest-first order preserved.

    Names are normalized and de-duplicated; the list is cut at ``max_chars`` so the
    prompt cannot crowd out the audio.
    """
    seen: set[str] = set()
    picked: list[str] = []
    length = 0
    for name in names:
        clean = normalize_text(name).strip()
        if not clean or clean in seen:
            continue
        seen.add(clean)
        cost = len(clean) + 2
        if length + cost > max_chars:
            break
        picked.append(clean)
        length += cost
    return "، ".join(picked)


class OpenAICompatTranscriber:
    """``POST {base_url}/audio/transcriptions`` with multipart audio.

    ``fallback_model`` is tried once if the first model fails, on the same endpoint:
    one model falling over is common, the gateway being down is not.
    """

    def __init__(
        self,
        base_url: str,
        api_key: str,
        model: str,
        *,
        fallback_model: str = "",
        timeout_s: float = 20.0,
        client: httpx.AsyncClient | None = None,
    ) -> None:
        if not model:
            raise ValueError("speech recognition needs a model name")
        self._model = model
        self._fallback = fallback_model
        self._owns_client = client is None
        self._client = client or httpx.AsyncClient(
            base_url=base_url.rstrip("/"),
            headers={"Authorization": f"Bearer {api_key}"},
            timeout=timeout_s,
            limits=CONNECTION_LIMITS,
        )

    @property
    def model_id(self) -> str:
        return self._model

    async def aclose(self) -> None:
        if self._owns_client:
            await self._client.aclose()

    async def transcribe(
        self, audio: bytes, mime_type: str, *, locale: str = DEFAULT_LOCALE, vocabulary: str = ""
    ) -> Transcript:
        if not audio:
            raise AudioTooLargeError("no audio")
        if len(audio) > MAX_AUDIO_BYTES:
            raise AudioTooLargeError(f"audio is {len(audio)} bytes, limit is {MAX_AUDIO_BYTES}")
        media = mime_type.split(";")[0].strip().lower() or "audio/mpeg"
        if media not in ALLOWED_MIME_TYPES:
            raise AudioTooLargeError(f"unsupported audio type {media!r}")

        models: Sequence[str] = [m for m in (self._model, self._fallback) if m]
        last: Exception | None = None
        for model in models:
            try:
                return await self._call(model, audio, media, locale, vocabulary)
            except (httpx.HTTPError, SttError, ValueError, KeyError) as exc:
                last = exc
                logger.warning("transcription failed on %s: %s", model, type(exc).__name__)
        raise SttError("no speech recognition model answered") from last

    async def _call(
        self, model: str, audio: bytes, media: str, locale: str, vocabulary: str
    ) -> Transcript:
        data = {"model": model, "language": (locale or DEFAULT_LOCALE).split("-")[0]}
        if vocabulary:
            data["prompt"] = vocabulary
        response = await self._client.post(
            "/audio/transcriptions",
            files={"file": ("speech", audio, media)},
            data=data,
        )
        if response.status_code >= 400:
            raise SttError(f"{model} answered {response.status_code}")
        payload = response.json()
        text = payload.get("text")
        if not isinstance(text, str):
            raise SttError(f"{model} returned no text")
        return Transcript(normalize_text(text).strip(), model)
