from datetime import UTC, datetime, timedelta
from typing import Any

from smartfinance_ai.knowledge import load_taxonomy
from smartfinance_ai.knowledge.dictionary import MerchantDictionary
from smartfinance_ai.llm import LlmGateway, ScriptedProvider, TokenBudget
from smartfinance_ai.voice.cache import CACHE_LEVEL, VoiceResultCache, result_key
from smartfinance_ai.voice.merchants import CatalogMerchantResolver
from smartfinance_ai.voice.resolver import VoiceLabelResolver
from smartfinance_ai.voice.types import (
    Candidate,
    Direction,
    LabelSource,
    Proposal,
    VoiceLabelResult,
    VoiceOutcome,
)

TAXONOMY = load_taxonomy(1)
NOW = datetime(2026, 12, 8, 12, 0, tzinfo=UTC)
PHRASE = "صد و بیست اسنپ"


def row(row_id: str, amount_minor: int, *, label: LabelSource = LabelSource.NONE) -> Candidate:
    return Candidate(
        row_id=row_id,
        amount_minor=amount_minor,
        occurred_at=NOW - timedelta(days=3),
        label_source=label,
        direction=Direction.DEBIT,
    )


ROWS = [row("new", 1_235_000), row("other", 4_800_000)]


def _key(**over: Any) -> str:
    args: dict[str, Any] = {
        "namespace": "voice_label@1.3.0",
        "transcript": PHRASE,
        "candidates": ROWS,
        "now": NOW,
        "taxonomy_version": 1,
    }
    return result_key(**{**args, **over})


def _result(level: str = "llm") -> VoiceLabelResult:
    return VoiceLabelResult(
        transcript=PHRASE,
        outcome=VoiceOutcome.MATCHED,
        proposals=(Proposal(row_id="new", category_id="transport.ride_hailing", confidence=0.9),),
        level=level,
        model_id="llm-test",
        prompt_version="voice_label@1.3.0",
    )


class TestKey:
    def test_the_phrase_is_not_recoverable_from_the_key(self) -> None:
        key = _key()

        # The transcript is a person talking about their own money; the key is a digest.
        assert PHRASE not in key
        assert "اسنپ" not in key
        assert len(key) == 64

    def test_the_same_question_gives_the_same_key(self) -> None:
        assert _key() == _key()

    def test_row_order_does_not_change_the_key(self) -> None:
        assert _key(candidates=list(reversed(ROWS))) == _key()

    def test_a_different_phrase_changes_the_key(self) -> None:
        assert _key(transcript="صد و بیست تپسی") != _key()

    def test_a_different_shortlist_changes_the_key(self) -> None:
        assert _key(candidates=[*ROWS, row("third", 2_000_000)]) != _key()

    def test_a_relabelled_row_changes_the_key(self) -> None:
        relabelled = [row("new", 1_235_000, label=LabelSource.USER), ROWS[1]]

        # The same rows, but one now carries a user label: the ranking differs, so the
        # old answer must not be reused.
        assert _key(candidates=relabelled) != _key()

    def test_a_new_day_changes_the_key(self) -> None:
        # «دیروز» means something else tomorrow.
        assert _key(now=NOW + timedelta(days=1)) != _key()

    def test_the_same_day_at_a_different_hour_does_not(self) -> None:
        assert _key(now=NOW + timedelta(hours=3)) == _key()

    def test_a_prompt_bump_changes_the_key(self) -> None:
        assert _key(namespace="voice_label@1.4.0") != _key()

    def test_a_taxonomy_bump_changes_the_key(self) -> None:
        assert _key(taxonomy_version=2) != _key()


class TestCache:
    def test_a_miss_is_none(self) -> None:
        assert VoiceResultCache().get(_key()) is None

    def test_a_hit_returns_the_stored_answer(self) -> None:
        cache = VoiceResultCache()
        cache.put(_key(), _result())

        hit = cache.get(_key())

        assert hit is not None
        assert hit.outcome is VoiceOutcome.MATCHED
        assert hit.proposals[0].row_id == "new"

    def test_a_hit_says_it_came_from_the_cache(self) -> None:
        cache = VoiceResultCache()
        cache.put(_key(), _result())

        hit = cache.get(_key())

        # INV-6: provenance must not claim the LLM ran for this request.
        assert hit is not None
        assert hit.level == CACHE_LEVEL
        # The original model and prompt stay, so the answer is still traceable.
        assert hit.model_id == "llm-test"
        assert hit.prompt_version == "voice_label@1.3.0"

    def test_an_entry_expires(self) -> None:
        # put() reads the clock once to set the expiry, get() once to check it.
        ticks = iter([0.0, 301.0])
        cache = VoiceResultCache(ttl_s=300.0, clock=lambda: next(ticks))
        cache.put(_key(), _result())

        assert cache.get(_key()) is None
        assert len(cache) == 0

    def test_the_oldest_entry_is_dropped_when_full(self) -> None:
        cache = VoiceResultCache(max_entries=2)
        cache.put("a", _result())
        cache.put("b", _result())
        cache.put("c", _result())

        assert len(cache) == 2
        assert cache.get("a") is None
        assert cache.get("c") is not None

    def test_reading_an_entry_keeps_it(self) -> None:
        cache = VoiceResultCache(max_entries=2)
        cache.put("a", _result())
        cache.put("b", _result())
        cache.get("a")
        cache.put("c", _result())

        # "a" was used more recently than "b", so "b" is the one to go.
        assert cache.get("a") is not None
        assert cache.get("b") is None

    def test_clear_empties_it(self) -> None:
        cache = VoiceResultCache()
        cache.put(_key(), _result())
        cache.clear()

        assert cache.get(_key()) is None


def _resolver(cache: VoiceResultCache | None, *answers: dict[str, Any]) -> VoiceLabelResolver:
    dictionary = MerchantDictionary(TAXONOMY)
    dictionary.load([("اسنپ", "transport.ride_hailing")])
    provider = ScriptedProvider(answers, model_id="llm-test")
    return VoiceLabelResolver(
        TAXONOMY,
        CatalogMerchantResolver(dictionary),
        gateway=LlmGateway([provider], TokenBudget(1_000_000)),
        cache=cache,
        taxonomy_version=1,
    )


def _answer(ref: str = "r0") -> dict[str, Any]:
    return {"ref": ref, "confidence": 0.92, "reason_fa": "نزدیک‌ترین تراکنش"}


class TestResolverUsesTheCache:
    async def test_the_same_phrase_twice_asks_the_model_once(self) -> None:
        cache = VoiceResultCache()
        # One scripted answer only: a second LLM call would raise StopIteration.
        resolver = _resolver(cache, _answer())

        first = await resolver.resolve(candidates=ROWS, now=NOW, transcript=PHRASE)
        second = await resolver.resolve(candidates=ROWS, now=NOW, transcript=PHRASE)

        assert first.proposals[0].row_id == second.proposals[0].row_id
        assert first.level == "llm"
        assert second.level == CACHE_LEVEL

    async def test_a_changed_shortlist_asks_again(self) -> None:
        cache = VoiceResultCache()
        resolver = _resolver(cache, _answer(), _answer())

        await resolver.resolve(candidates=ROWS, now=NOW, transcript=PHRASE)
        again = await resolver.resolve(
            candidates=[*ROWS, row("third", 1_240_000)], now=NOW, transcript=PHRASE
        )

        # The rows changed, so the old answer is not an answer to this question.
        assert again.level == "llm"

    async def test_without_a_cache_every_call_asks(self) -> None:
        resolver = _resolver(None, _answer(), _answer())

        first = await resolver.resolve(candidates=ROWS, now=NOW, transcript=PHRASE)
        second = await resolver.resolve(candidates=ROWS, now=NOW, transcript=PHRASE)

        assert first.level == "llm"
        assert second.level == "llm"

    async def test_a_deterministic_answer_is_not_cached(self) -> None:
        cache = VoiceResultCache()
        # The gateway fails, so the matcher answers. Caching that would keep serving the
        # worse answer after the gateway recovers.
        resolver = _resolver(cache, _answer())
        resolver._gateway = None

        result = await resolver.resolve(candidates=ROWS, now=NOW, transcript=PHRASE)

        assert result.level != CACHE_LEVEL
        assert len(cache) == 0
