import asyncio
import threading
from datetime import UTC, datetime, timedelta
from typing import Any

import pytest

from smartfinance_ai.knowledge import load_taxonomy
from smartfinance_ai.knowledge.dictionary import MerchantDictionary
from smartfinance_ai.llm import LlmGateway, ScriptedProvider, TokenBudget
from smartfinance_ai.llm.types import CompletionRequest, CompletionResult, ProviderError
from smartfinance_ai.voice.merchants import CatalogMerchantResolver, MerchantResolution
from smartfinance_ai.voice.resolver import VoiceLabelError, VoiceLabelResolver
from smartfinance_ai.voice.transcribe import SttError, Transcript
from smartfinance_ai.voice.types import Candidate, Direction, LabelSource, VoiceOutcome

TAXONOMY = load_taxonomy(1)
NOW = datetime(2026, 12, 8, 12, 0, tzinfo=UTC)


def _dictionary() -> MerchantDictionary:
    dictionary = MerchantDictionary(TAXONOMY)
    dictionary.load([("اسنپ", "transport.ride_hailing"), ("شاتل", "bills.internet")])
    return dictionary


def row(
    row_id: str,
    amount_minor: int,
    *,
    days_ago: float = 3,
    label: LabelSource = LabelSource.NONE,
    merchant: str = "",
    category: str = "",
    note: str = "",
    direction: Direction = Direction.DEBIT,
) -> Candidate:
    return Candidate(
        row_id=row_id,
        amount_minor=amount_minor,
        occurred_at=NOW - timedelta(days=days_ago),
        merchant_display=merchant,
        category_id=category,
        label_source=label,
        direction=direction,
        note=note,
    )


# The worked example: an unlabelled 123,500 Toman row and an اسنپ row the user labelled.
ROWS = [
    row("new", 1_235_000),
    row(
        "old", 1_150_000, label=LabelSource.USER, merchant="اسنپ", category="transport.ride_hailing"
    ),
    row("other", 4_800_000, merchant="هایپراستار", category="food.groceries"),
]


class _FakeTranscriber:
    def __init__(self, text: str = "صد و بیست اسنپ", model_id: str = "whisper-test") -> None:
        self.text, self.model_id = text, model_id
        self.calls: list[dict[str, Any]] = []

    async def transcribe(
        self, audio: bytes, mime_type: str, *, locale: str = "fa", vocabulary: str = ""
    ) -> Transcript:
        self.calls.append({"bytes": len(audio), "mime": mime_type, "vocabulary": vocabulary})
        return Transcript(self.text, self.model_id)


def _gateway(*outcomes: dict[str, Any] | Exception) -> tuple[LlmGateway, ScriptedProvider]:
    provider = ScriptedProvider(outcomes, model_id="llm-test")
    return LlmGateway([provider], TokenBudget(1_000_000)), provider


def _resolver(
    gateway: LlmGateway | None = None,
    transcriber: _FakeTranscriber | None = None,
    vocabulary: str = "اسنپ، شاتل",
    timeout_s: float = 22.0,
) -> VoiceLabelResolver:
    return VoiceLabelResolver(
        TAXONOMY,
        CatalogMerchantResolver(_dictionary()),
        transcriber=transcriber,
        gateway=gateway,
        vocabulary=vocabulary,
        timeout_s=timeout_s,
    )


def _answer(ref: str = "r0", **extra: Any) -> dict[str, Any]:
    return {"ref": ref, "confidence": 0.92, "reason_fa": "نزدیک‌ترین تراکنش", **extra}


class TestWorkedExample:
    async def test_the_llm_choice_becomes_one_proposal(self) -> None:
        gateway, _ = _gateway(_answer("r0", merchant="اسنپ"))

        result = await _resolver(gateway).resolve(candidates=ROWS, now=NOW, transcript="۱۲۰ اسنپ")

        assert result.outcome is VoiceOutcome.MATCHED
        assert [p.row_id for p in result.proposals] == ["new"]
        proposal = result.proposals[0]
        assert proposal.merchant_display_fa == "اسنپ"
        assert proposal.category_id == "transport.ride_hailing"
        assert proposal.merchant_key == "اسنپ"
        assert not proposal.replaces_user_label

    async def test_a_loose_phrase_resolves_the_same_way(self) -> None:
        gateway, provider = _gateway(_answer("r0", merchant="اسنپ"))

        result = await _resolver(gateway).resolve(
            candidates=ROWS,
            now=NOW,
            transcript="دیروز یه چیزی حدود صد و بیست هزار تومان اسنپ شدم، همون رو بزن اسنپ",
        )

        # The day word narrows nothing away here: both rows are inside the window.
        assert result.outcome is VoiceOutcome.MATCHED
        assert result.spoken_amount_minor == 1_200_000
        assert provider.requests, "the model was asked"

    async def test_choosing_a_row_the_user_labelled_is_flagged(self) -> None:
        # The user labelled the 115,000 row as something else; saying اسنپ would change it.
        rows = [
            row("new", 1_235_000),
            row("old", 1_150_000, label=LabelSource.USER, merchant="تپسی"),
        ]
        gateway, _ = _gateway(_answer("r1", merchant="اسنپ"))

        result = await _resolver(gateway).resolve(candidates=rows, now=NOW, transcript="۱۲۰ اسنپ")

        assert result.proposals[0].row_id == "old"
        assert result.proposals[0].replaces_user_label


class TestNoOpGuard:
    """A proposal that would write the label a row already carries changes nothing.

    The eval caught the model doing this: for «۱۲۰ اسنپ» it picked the row the user had
    already labelled اسنپ (115,000) over the unlabelled 123,500 row the phrase was about.
    """

    async def test_a_row_already_carrying_the_spoken_merchant_gives_way(self) -> None:
        gateway, _ = _gateway(_answer("r1", merchant="اسنپ"))  # r1 is "old", already اسنپ

        result = await _resolver(gateway).resolve(candidates=ROWS, now=NOW, transcript="۱۲۰ اسنپ")

        assert result.outcome is VoiceOutcome.MATCHED
        assert [p.row_id for p in result.proposals] == ["new"]
        assert not result.proposals[0].replaces_user_label
        assert result.level == "llm", "the model was still asked; provenance says so"

    async def test_a_no_op_alternative_is_dropped_too(self) -> None:
        gateway, _ = _gateway(_answer("r0", merchant="اسنپ", alternatives=["r1"]))

        result = await _resolver(gateway).resolve(candidates=ROWS, now=NOW, transcript="۱۲۰ اسنپ")

        assert [p.row_id for p in result.proposals] == ["new"]
        assert result.outcome is VoiceOutcome.MATCHED

    async def test_the_exact_pointer_still_wins(self) -> None:
        # «۱۱۵ اسنپ» names the labelled row outright: the user may be fixing its category.
        gateway, _ = _gateway(_answer("r1", merchant="اسنپ"))

        result = await _resolver(gateway).resolve(candidates=ROWS, now=NOW, transcript="۱۱۵ اسنپ")

        assert result.proposals[0].row_id == "old"

    async def test_with_no_other_row_in_reach_the_pick_stands(self) -> None:
        rows = [row("old", 1_150_000, label=LabelSource.USER, merchant="اسنپ")]
        gateway, _ = _gateway(_answer("r0", merchant="اسنپ"))

        result = await _resolver(gateway).resolve(candidates=rows, now=NOW, transcript="۱۲۰ اسنپ")

        assert [p.row_id for p in result.proposals] == ["old"]

    async def test_without_a_spoken_amount_the_model_is_not_second_guessed(self) -> None:
        # With no amount the shortlist is the whole window; swapping would be a blind guess.
        gateway, _ = _gateway(_answer("r1", merchant="اسنپ"))

        result = await _resolver(gateway).resolve(
            candidates=ROWS, now=NOW, transcript="اون اسنپ رو بزن اسنپ"
        )

        assert [p.row_id for p in result.proposals] == ["old"]


class TestExactPointer:
    """A phrase naming a row's exact amount and its merchant outranks the ranking."""

    async def test_an_exact_amount_and_merchant_wins_over_the_models_pick(self) -> None:
        gateway, _ = _gateway(_answer("r0", merchant="اسنپ"))  # the unlabelled neighbour

        result = await _resolver(gateway).resolve(candidates=ROWS, now=NOW, transcript="۱۱۵ اسنپ")

        assert result.proposals[0].row_id == "old"
        assert result.proposals[0].replaces_user_label
        assert "دقیقا" in result.proposals[0].reason_fa.replace("ً", "")

    async def test_an_approximate_amount_leaves_the_model_in_charge(self) -> None:
        gateway, _ = _gateway(_answer("r0", merchant="اسنپ"))

        result = await _resolver(gateway).resolve(candidates=ROWS, now=NOW, transcript="۱۲۰ اسنپ")

        assert result.proposals[0].row_id == "new"

    async def test_a_row_with_another_merchant_is_not_a_pointer(self) -> None:
        rows = [row("grocery", 1_150_000, merchant="هایپراستار", category="food.groceries")]
        gateway, _ = _gateway(_answer("none"))

        result = await _resolver(gateway).resolve(candidates=rows, now=NOW, transcript="۱۱۵ اسنپ")

        assert result.outcome is VoiceOutcome.NOT_FOUND


class TestWhatReachesTheModel:
    async def test_row_ids_and_rials_never_leave(self) -> None:
        gateway, provider = _gateway(_answer())

        await _resolver(gateway).resolve(candidates=ROWS, now=NOW, transcript="۱۲۰ اسنپ")

        sent = "\n".join(m.content for m in provider.requests[0].messages)
        assert "new" not in sent
        assert "old" not in sent
        assert "1235000" not in sent
        assert "123500" in sent  # Toman, which is what people speak
        assert '"ref": "r0"' in sent

    async def test_the_schema_pins_the_choice_to_this_requests_rows(self) -> None:
        gateway, provider = _gateway(_answer())

        await _resolver(gateway).resolve(candidates=ROWS, now=NOW, transcript="۱۲۰ اسنپ")

        schema = provider.requests[0].json_schema
        assert schema["properties"]["ref"]["enum"] == ["r0", "r1", "none"]
        assert "transport.ride_hailing" in schema["properties"]["category_id"]["enum"]

    async def test_a_candidate_note_reaches_the_model_scrubbed(self) -> None:
        gateway, provider = _gateway(_answer())
        rows = [row("x", 1_235_000, note="قبض اینترنت کارت 6037991234567893")]

        await _resolver(gateway).resolve(candidates=rows, now=NOW, transcript="۱۲۰ اسنپ")

        sent = "\n".join(m.content for m in provider.requests[0].messages)
        assert "قبض اینترنت" in sent
        assert "6037" not in sent

    async def test_a_candidate_merchant_reaches_the_model_scrubbed(self) -> None:
        # A card-to-card row can carry the number it went to. The device should have
        # scrubbed it; the service does not rely on that (INV-2).
        gateway, provider = _gateway(_answer())
        rows = [row("new", 1_235_000, merchant="انتقال به 6037991234567893")]

        await _resolver(gateway).resolve(candidates=rows, now=NOW, transcript="۱۲۰ اسنپ")

        sent = "\n".join(m.content for m in provider.requests[0].messages)
        assert "انتقال به" in sent
        assert "6037" not in sent

    async def test_a_card_number_in_the_phrase_is_scrubbed_before_the_prompt(self) -> None:
        gateway, provider = _gateway(_answer())

        result = await _resolver(gateway).resolve(
            candidates=ROWS, now=NOW, transcript="۱۲۰ اسنپ کارت 6037 9912 3456 7893"
        )

        sent = "\n".join(m.content for m in provider.requests[0].messages)
        assert "6037" not in sent
        assert "6037" not in result.transcript


class TestOutcomes:
    async def test_alternatives_make_it_ambiguous(self) -> None:
        # Two unlabelled rows either side of what was said: the user picks.
        rows = [row("new", 1_235_000), row("near", 1_170_000, days_ago=4)]
        gateway, _ = _gateway(_answer("r0", alternatives=["r1"], merchant="اسنپ"))

        result = await _resolver(gateway).resolve(candidates=rows, now=NOW, transcript="۱۲۰ اسنپ")

        assert result.outcome is VoiceOutcome.AMBIGUOUS
        # The shortlist is ranked closest first, so r0 is the 117,000 row.
        assert [p.row_id for p in result.proposals] == ["near", "new"]

    async def test_the_model_saying_none_is_not_found(self) -> None:
        gateway, _ = _gateway(_answer("none"))

        result = await _resolver(gateway).resolve(candidates=ROWS, now=NOW, transcript="۱۲۰ اسنپ")

        assert result.outcome is VoiceOutcome.NOT_FOUND
        assert result.proposals == ()

    async def test_no_row_in_the_window_is_not_found_without_asking_the_model(self) -> None:
        gateway, provider = _gateway(_answer())

        result = await _resolver(gateway).resolve(candidates=ROWS, now=NOW, transcript="۹۰۰ اسنپ")

        assert result.outcome is VoiceOutcome.NOT_FOUND
        assert provider.requests == []

    async def test_an_empty_phrase_is_not_understood(self) -> None:
        result = await _resolver().resolve(candidates=ROWS, now=NOW, transcript="و و و")

        assert result.outcome is VoiceOutcome.NOT_UNDERSTOOD


class TestEventLoop:
    async def test_merchant_lookups_run_off_the_event_loop(self) -> None:
        # A lookup that misses the dictionary embeds the text and searches the index.
        # On the event loop that would stall every other call this replica is serving.
        class _Recording(CatalogMerchantResolver):
            def __init__(self) -> None:
                super().__init__(_dictionary())
                self.threads: set[int] = set()
                self.texts: list[str] = []

            def resolve(self, text: str) -> MerchantResolution:
                self.threads.add(threading.get_ident())
                self.texts.append(text)
                return super().resolve(text)

        merchants = _Recording()
        gateway, _ = _gateway(_answer("r1", alternatives=["r0"]))
        resolver = VoiceLabelResolver(TAXONOMY, merchants, gateway=gateway)

        await resolver.resolve(candidates=ROWS, now=NOW, transcript="۱۲۰ اسنپ")

        assert merchants.threads
        assert threading.get_ident() not in merchants.threads
        # The spoken words once, and each row's merchant at most once.
        assert len(merchants.texts) == len(set(merchants.texts))


class TestDegradation:
    async def test_no_llm_falls_back_to_the_matcher(self) -> None:
        result = await _resolver(None).resolve(candidates=ROWS, now=NOW, transcript="۱۲۰ اسنپ")

        assert result.outcome is VoiceOutcome.MATCHED
        assert result.proposals[0].row_id == "new"
        assert result.proposals[0].category_id == "transport.ride_hailing"
        assert result.level == "dictionary"
        assert result.model_id == ""

    async def test_an_llm_failure_falls_back_to_the_matcher(self) -> None:
        gateway, _ = _gateway(ProviderError("down", retryable=False))

        result = await _resolver(gateway).resolve(candidates=ROWS, now=NOW, transcript="۱۲۰ اسنپ")

        assert result.outcome is VoiceOutcome.MATCHED
        assert result.proposals[0].row_id == "new"
        assert result.level == "dictionary"

    async def test_the_fallback_reason_is_persian_and_mentions_toman(self) -> None:
        result = await _resolver(None).resolve(candidates=ROWS, now=NOW, transcript="۱۲۰ اسنپ")

        assert "تومان" in result.proposals[0].reason_fa


class TestTimeBudget:
    """Core gives a voice call 25 s. Whatever is slow, the answer must come before that."""

    async def test_an_llm_that_hangs_still_ends_in_a_match(self) -> None:
        class Hanging(ScriptedProvider):
            async def complete(self, request: CompletionRequest) -> CompletionResult:
                await asyncio.sleep(30)
                raise AssertionError("never answers")

        gateway = LlmGateway([Hanging([])], TokenBudget(1_000_000))

        async with asyncio.timeout(5):
            result = await _resolver(gateway, timeout_s=0.05).resolve(
                candidates=ROWS, now=NOW, transcript="۱۲۰ اسنپ"
            )

        assert result.outcome is VoiceOutcome.MATCHED
        assert result.level != "llm"

    async def test_speech_recognition_that_hangs_is_reported_as_unavailable(self) -> None:
        class Hanging(_FakeTranscriber):
            async def transcribe(
                self, audio: bytes, mime_type: str, *, locale: str = "fa", vocabulary: str = ""
            ) -> Transcript:
                await asyncio.sleep(30)
                raise AssertionError("never answers")

        async with asyncio.timeout(5):
            with pytest.raises(SttError):
                await _resolver(transcriber=Hanging(), timeout_s=0.05).resolve(
                    candidates=ROWS, now=NOW, audio=b"x", mime_type="audio/mp4"
                )


class TestProvenance:
    async def test_records_the_stt_model_the_llm_and_the_prompt(self) -> None:
        gateway, _ = _gateway(_answer())
        transcriber = _FakeTranscriber()

        result = await _resolver(gateway, transcriber).resolve(
            candidates=ROWS, now=NOW, audio=b"audio-bytes", mime_type="audio/mp4"
        )

        assert result.stt_model_id == "whisper-test"
        assert result.model_id == "llm-test"
        assert result.prompt_version == "voice_label@1.3.0"
        assert result.level == "llm"

    async def test_the_merchant_vocabulary_is_sent_to_the_recognizer(self) -> None:
        transcriber = _FakeTranscriber()

        await _resolver(None, transcriber).resolve(
            candidates=ROWS, now=NOW, audio=b"audio-bytes", mime_type="audio/mp4"
        )

        assert transcriber.calls[0]["vocabulary"] == "اسنپ، شاتل"

    async def test_a_transcript_skips_recognition(self) -> None:
        transcriber = _FakeTranscriber()

        result = await _resolver(None, transcriber).resolve(
            candidates=ROWS, now=NOW, transcript="۱۲۰ اسنپ"
        )

        assert transcriber.calls == []
        assert result.stt_model_id == ""


class TestValidation:
    async def test_audio_without_a_recognizer_is_unavailable(self) -> None:
        with pytest.raises(SttError):
            await _resolver(None, None).resolve(
                candidates=ROWS, now=NOW, audio=b"x", mime_type="audio/mp4"
            )

    @pytest.mark.parametrize(
        "candidates",
        [
            [row("", 1_000_000)],
            [row("a", 1_000_000), row("a", 2_000_000)],
            [row("a", 0)],
            [row(f"r{i}", 1_000_000) for i in range(26)],
        ],
    )
    async def test_a_bad_candidate_list_is_refused(self, candidates: list[Candidate]) -> None:
        with pytest.raises(VoiceLabelError):
            await _resolver().resolve(candidates=candidates, now=NOW, transcript="۱۲۰ اسنپ")

    async def test_neither_audio_nor_transcript_is_refused(self) -> None:
        with pytest.raises(VoiceLabelError):
            await _resolver().resolve(candidates=ROWS, now=NOW)

    async def test_an_invented_category_is_dropped(self) -> None:
        gateway, _ = _gateway(_answer("r0", category_id="not.a.category", merchant="چیزی"))

        result = await _resolver(gateway).resolve(
            candidates=[row("x", 1_235_000)], now=NOW, transcript="۱۲۰ یه چیز ناشناس"
        )

        assert result.proposals[0].category_id == ""
