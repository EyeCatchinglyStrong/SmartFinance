import re
from datetime import UTC, datetime, timedelta
from typing import Any

import pytest
from hypothesis import given
from hypothesis import strategies as st

from smartfinance_ai.induction.inducer import InMemorySkeletonStore, TemplateInducer
from smartfinance_ai.induction.lint import PatternRejectedError, lint_pattern
from smartfinance_ai.induction.skeleton import (
    SYNTHETIC_VALUES,
    BuiltPattern,
    build_pattern,
    cluster,
    has_values,
    instantiate,
)
from smartfinance_ai.llm import LlmGateway, ScriptedProvider, TokenBudget

SKELETON = "برداشت <AMOUNT> ریال از کارت <CARD4> در <DATE> مانده <BALANCE>"
VARIANT = "برداشت <AMOUNT> ریال از کارت <CARD4> تاریخ <DATE> مانده <BALANCE>"
OTHER = "رمز پویا شما <NUM> است"


def _answer(
    *, is_transaction: bool = True, kind: str = "purchase", direction: str = "debit"
) -> dict[str, Any]:
    return {"is_transaction": is_transaction, "transaction_type": kind, "direction": direction}


def _inducer(
    *outcomes: dict[str, Any] | Exception, min_cluster: int = 3
) -> tuple[TemplateInducer, ScriptedProvider, InMemorySkeletonStore]:
    provider = ScriptedProvider(outcomes, model_id="model-x")
    store = InMemorySkeletonStore()
    gateway = LlmGateway([provider], TokenBudget(10_000_000), backoff_s=0)
    return TemplateInducer(store, gateway, min_cluster=min_cluster), provider, store


class TestLint:
    @pytest.mark.parametrize(
        ("pattern", "reason"),
        [
            (r"(a)\1", "backreference"),
            (r"(?P<x>a)(?P=x)", "backreference"),
            (r"a(?=b)", "lookaround"),
            (r"a(?!b)", "lookaround"),
            (r"(?<=a)b", "lookaround"),
            (r"(?>a+)b", "atomic"),
            (r"a++b", "possessive"),
            (r"(a)?(?(1)b|c)", "conditional"),
            (r"(a+)+b", "nested"),
            (r"(a*)*b", "nested"),
            (r"(?:a{1,5}){2,}", "nested"),
            (r"(?:x|(a+)+)b", "nested"),
            (r"(", "compile"),
            ("a" * 3000, "longer"),
        ],
    )
    def test_rejects(self, pattern: str, reason: str) -> None:
        with pytest.raises(PatternRejectedError, match=reason):
            lint_pattern(pattern)

    @pytest.mark.parametrize(
        "pattern",
        [r"(?:ab){3}c+", r"(?P<a>x|y)\s+[\d,]+", r"(?:foo\s+)?bar", r"(?:a{3}){2}"],
    )
    def test_accepts(self, pattern: str) -> None:
        lint_pattern(pattern)

    @given(st.text(alphabet="ab()*+?|{},1", max_size=30))
    def test_never_crashes_on_arbitrary_input(self, pattern: str) -> None:
        try:
            lint_pattern(pattern)
        except PatternRejectedError:
            return
        re.compile(pattern)  # whatever passes must compile


class TestSkeleton:
    def test_near_duplicates_share_a_cluster_and_formats_do_not(self) -> None:
        clusters = cluster([SKELETON, OTHER, VARIANT])

        assert clusters == [[SKELETON, VARIANT], [OTHER]]

    def test_instantiate_leaves_no_placeholder(self) -> None:
        text = instantiate(SKELETON + " <UNKNOWN_THING>")

        assert "<" not in text
        assert "1,250,000" in text


class TestBuildPattern:
    def _built(self, *members: str) -> BuiltPattern:
        built = build_pattern(members)
        assert built is not None
        lint_pattern(built.pattern)
        return built

    def test_extracts_each_value_from_a_real_shaped_message(self) -> None:
        built = self._built(SKELETON)

        match = re.search(built.pattern, instantiate(SKELETON))

        assert match is not None
        assert match.groupdict() == {
            "amount": "1,250,000",
            "card_last4": "4821",
            "date": "1405/08/12",
            "balance": "9,876,000",
        }

    def test_accepts_persian_digits_and_any_spacing(self) -> None:
        built = self._built(SKELETON)

        match = re.search(
            built.pattern, "برداشت  ۱,۲۵۰,۰۰۰ ریال از   کارت ۴۸۲۱ در ۱۴۰۵/۰۸/۱۲ مانده ۹۹"
        )

        assert match is not None
        assert match["amount"] == "۱,۲۵۰,۰۰۰"
        assert match["card_last4"] == "۴۸۲۱"

    def test_words_that_vary_become_an_alternation(self) -> None:
        built = self._built(SKELETON, VARIANT)

        assert "(?:در|تاریخ)" in built.pattern
        assert built.direction_map == {}

    def test_debit_and_credit_words_become_a_direction_group(self) -> None:
        built = self._built("برداشت <AMOUNT> ریال", "واریز <AMOUNT> ریال")

        match = re.search(built.pattern, "واریز 500 ریال")

        assert match is not None
        assert match["direction"] == "واریز"
        assert built.direction_map == {"برداشت": "debit", "واریز": "credit"}

    def test_merchant_in_the_middle_and_at_the_end_is_captured_whole(self) -> None:
        middle = self._built("خرید از <MERCHANT> مبلغ <AMOUNT>")
        end = self._built("مبلغ <AMOUNT> خرید از <MERCHANT>")

        for built, text in (
            (middle, "خرید از فروشگاه نمونه مبلغ 500"),
            (end, "مبلغ 500 خرید از فروشگاه نمونه"),
        ):
            match = re.search(built.pattern, text)
            assert match is not None
            assert match["merchant"] == "فروشگاه نمونه"

    def test_repeated_placeholder_captures_once(self) -> None:
        built = self._built("مبلغ <AMOUNT> کارمزد <AMOUNT> پایان")

        match = re.search(built.pattern, "مبلغ 500 کارمزد 20 پایان")

        assert match is not None
        assert match["amount"] == "500"

    def test_regex_metacharacters_in_words_stay_literal(self) -> None:
        built = self._built("بانک(ملی) <AMOUNT>")

        assert re.search(built.pattern, "بانک(ملی) 500")
        assert not re.search(built.pattern, "بانکملی 500")

    def test_members_of_another_length_are_outvoted_not_fatal(self) -> None:
        built = self._built(SKELETON, SKELETON, SKELETON + " اضافه")

        assert re.search(built.pattern, instantiate(SKELETON))

    def test_every_generated_pattern_passes_the_lint(self) -> None:
        for placeholder in SYNTHETIC_VALUES:
            self._built(f"شروع {placeholder} {placeholder} پایان <AMOUNT>")


class TestInducer:
    async def test_full_cluster_yields_a_validated_proposal_with_fixtures(self) -> None:
        inducer, provider, _ = _inducer(_answer())

        assert await inducer.on_sample("BMI", SKELETON, 42) is None
        assert await inducer.on_sample("BMI", VARIANT, 42) is None
        proposal = await inducer.on_sample("BMI", SKELETON, 42)

        assert proposal is not None
        assert "(?P<amount>" in proposal.pattern
        assert (proposal.cluster_size, proposal.match_rate) == (3, 1.0)
        assert (proposal.transaction_type, proposal.direction) == ("purchase", "debit")
        assert proposal.prompt_version == "induce_template@1.0.0"
        assert proposal.fixtures[0].expect == {
            "amount": "1,250,000",
            "balance": "9,876,000",
            "card_last4": "4821",
            "date": "1405/08/12",
        }
        assert len(provider.requests) == 1

    async def test_mixed_direction_comes_from_the_message_not_the_llm(self) -> None:
        inducer, _, _ = _inducer(_answer(direction="credit"))
        debit, credit = (
            "برداشت <AMOUNT> ریال از کارت <CARD4>",
            "واریز <AMOUNT> ریال از کارت <CARD4>",
        )

        await inducer.on_sample("BMI", debit, 42)
        await inducer.on_sample("BMI", credit, 42)
        proposal = await inducer.on_sample("BMI", debit, 42)

        assert proposal is not None
        assert proposal.direction == "from_group"
        assert proposal.direction_map["واریز"] == "credit"

    async def test_format_without_an_amount_never_costs_a_call(self) -> None:
        inducer, provider, _ = _inducer(_answer())

        for _ in range(4):
            assert await inducer.on_sample("BMI", OTHER, 42) is None

        assert provider.requests == []

    async def test_llm_saying_it_is_not_a_transaction_stops_the_proposal(self) -> None:
        inducer, _, _ = _inducer(_answer(is_transaction=False))

        for _ in range(2):
            await inducer.on_sample("BMI", SKELETON, 42)

        assert await inducer.on_sample("BMI", SKELETON, 42) is None

    async def test_samples_of_other_senders_do_not_count(self) -> None:
        inducer, provider, _ = _inducer(_answer())

        await inducer.on_sample("BMI", SKELETON, 42)
        await inducer.on_sample("MELLAT", SKELETON, 42)
        await inducer.on_sample("SAMAN", SKELETON, 42)

        assert provider.requests == []

    async def test_same_format_is_proposed_only_once(self) -> None:
        inducer, provider, _ = _inducer(_answer(), _answer())

        for _ in range(3):
            await inducer.on_sample("BMI", SKELETON, 42)
        again = await inducer.on_sample("BMI", SKELETON, 42)

        assert again is None
        assert len(provider.requests) == 1

    async def test_failed_cluster_is_retried_only_after_doubling(self) -> None:
        inducer, provider, _ = _inducer(_answer(is_transaction=False), _answer())

        for _ in range(5):
            assert await inducer.on_sample("BMI", SKELETON, 42) is None
        assert len(provider.requests) == 1

        proposal = await inducer.on_sample("BMI", SKELETON, 42)  # size 6 = 2 x 3

        assert proposal is not None
        assert len(provider.requests) == 2

    @pytest.mark.parametrize(
        "bad",
        [
            "برداشت 1,250,000 ریال از کارت 4821",
            "برداشت ۱۲۵۰۰۰۰ ریال",
            "تماس با ali@example.com",
            "",
            "   ",
            "ا" * 2000,
        ],
    )
    async def test_skeletons_with_values_are_refused_and_not_stored(self, bad: str) -> None:
        inducer, _, store = _inducer(_answer())

        assert await inducer.on_sample("BMI", bad, 42) is None

        assert store.samples("BMI", 10) == []

    async def test_llm_outage_keeps_the_samples(self) -> None:
        provider = ScriptedProvider([])
        store = InMemorySkeletonStore()
        inducer = TemplateInducer(
            store, LlmGateway([provider], TokenBudget(0), backoff_s=0), min_cluster=1
        )

        assert await inducer.on_sample("BMI", SKELETON, 42) is None

        assert store.samples("BMI", 10) == [SKELETON]

    async def test_skeleton_goes_out_as_data_with_placeholders_only(self) -> None:
        inducer, provider, _ = _inducer(_answer())

        for _ in range(3):
            await inducer.on_sample("BMI", SKELETON, 42)

        user = provider.requests[0].messages[1].content
        assert "<AMOUNT>" in user
        assert not has_values(user)

    def test_purge_deletes_old_samples_only(self) -> None:
        inducer, _, store = _inducer()
        now = datetime(2026, 11, 4, tzinfo=UTC)
        inducer.accept("BMI", SKELETON, now - timedelta(days=100))
        inducer.accept("BMI", VARIANT, now)

        assert inducer.purge_before(now - timedelta(days=90)) == 1

        assert store.samples("BMI", 10) == [VARIANT]
