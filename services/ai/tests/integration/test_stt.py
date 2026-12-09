"""Speech recognition against the real STT provider (``make test-stt``).

Everything else about voice labelling is tested against a fake transport, which
proves the request we build and the errors we map but says nothing about whether
a Persian phrase actually comes back as Persian. That question needs a real
recording and a real provider, so it lives here, opt-in and out of CI.

Run it with a recording of your own voice::

    SF_AI_TEST_STT=1 \
    SF_AI_TEST_STT_SAMPLE=/path/to/phrase.m4a \
    SF_AI_TEST_STT_EXPECT=اسنپ \
    uv run pytest tests/integration/test_stt.py -v

``SF_AI_TEST_STT_EXPECT`` is the merchant name the clip says: the point of the
test is that the dictionary, passed as the recognizer's vocabulary, is what
makes a brand name survive recognition (ADR-0015). Record the clip yourself and
keep it out of the repository: it is a real voice, and no real financial phrase
belongs in fixtures.
"""

import os
from pathlib import Path

import httpx
import pytest

from smartfinance_ai.config import Settings
from smartfinance_ai.voice.transcribe import OpenAICompatTranscriber, vocabulary_prompt

ENABLED = os.environ.get("SF_AI_TEST_STT", "") == "1"
SAMPLE = os.environ.get("SF_AI_TEST_STT_SAMPLE", "")
EXPECT = os.environ.get("SF_AI_TEST_STT_EXPECT", "")

pytestmark = pytest.mark.skipif(
    not ENABLED, reason="SF_AI_TEST_STT is not 1: this test calls a paid provider"
)

# A short Persian merchant dictionary, as the resolver passes it: these are
# brand names, not anyone's data.
VOCABULARY = ["اسنپ", "تپسی", "اسنپ‌فود", "دیجی‌کالا", "شاتل", "ایرانسل", "کافه بازار"]


@pytest.fixture
def settings() -> Settings:
    cfg = Settings(_env_file=".env")
    if not (cfg.stt_api_key or cfg.llm_api_key):
        pytest.skip("no STT key configured")
    return cfg


@pytest.fixture
def sample() -> bytes:
    if not SAMPLE:
        pytest.skip("SF_AI_TEST_STT_SAMPLE not set")
    path = Path(SAMPLE)
    if not path.is_file():
        pytest.skip(f"sample not found: {path}")
    return path.read_bytes()


def _transcriber(cfg: Settings) -> OpenAICompatTranscriber:
    # The STT endpoint defaults to the LLM gateway's, the same default the
    # server builds the resolver with.
    base = cfg.stt_base_url or cfg.llm_base_url or ""
    key = cfg.stt_api_key or cfg.llm_api_key
    return OpenAICompatTranscriber(
        base,
        key.get_secret_value() if key else "",
        cfg.stt_model,
        fallback_model=cfg.stt_fallback_model,
        client=httpx.AsyncClient(base_url=base, timeout=cfg.stt_timeout_s),
    )


async def test_recognizes_persian_with_the_dictionary_as_vocabulary(
    settings: Settings, sample: bytes
) -> None:
    """The clip comes back as Persian, and the merchant survives recognition."""
    transcriber = _transcriber(settings)
    try:
        result = await transcriber.transcribe(
            sample,
            mime_type="audio/m4a",
            vocabulary=vocabulary_prompt(VOCABULARY, max_chars=settings.stt_vocabulary_chars),
        )
    finally:
        await transcriber.aclose()

    assert result.text.strip(), "the provider returned an empty transcript"
    # Persian letters, not a transliteration and not another language.
    assert any("؀" <= ch <= "ۿ" for ch in result.text), result.text
    assert result.model_id, "no model id for provenance (INV-6)"
    if EXPECT:
        assert EXPECT in result.text, (
            f"expected {EXPECT!r} in the transcript, got {result.text!r}. "
            "This is the failure ADR-0015 is about: without the dictionary as "
            "vocabulary the brand name comes back misheard."
        )


async def test_the_vocabulary_is_what_saves_the_merchant(settings: Settings, sample: bytes) -> None:
    """Without the vocabulary the same clip usually loses the brand name.

    Not an assertion about the provider's output — recognition is not
    deterministic, and a model that gets it right unaided is good news, not a
    failure. It records the comparison the ADR was decided on, so a provider
    change can be re-measured instead of re-argued.
    """
    if not EXPECT:
        pytest.skip("SF_AI_TEST_STT_EXPECT not set")

    transcriber = _transcriber(settings)
    try:
        bare = await transcriber.transcribe(sample, mime_type="audio/m4a", vocabulary="")
        guided = await transcriber.transcribe(
            sample,
            mime_type="audio/m4a",
            vocabulary=vocabulary_prompt(VOCABULARY, max_chars=settings.stt_vocabulary_chars),
        )
    finally:
        await transcriber.aclose()

    print(f"\nwithout vocabulary: {bare.text!r}\n   with vocabulary: {guided.text!r}")
    assert EXPECT in guided.text, f"the vocabulary did not carry {EXPECT!r}: {guided.text!r}"
