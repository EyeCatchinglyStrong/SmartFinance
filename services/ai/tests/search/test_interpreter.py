import asyncio
import json
import logging
from dataclasses import dataclass
from typing import Any

import pytest

from smartfinance_ai.knowledge import load_taxonomy
from smartfinance_ai.knowledge.dictionary import EntrySource, MerchantDictionary, load_seed
from smartfinance_ai.knowledge.dictionary import seed_pairs as seed
from smartfinance_ai.llm import (
    CompletionRequest,
    CompletionResult,
    LlmGateway,
    ProviderError,
    ScriptedProvider,
    TokenBudget,
)
from smartfinance_ai.normalization import merchant_key
from smartfinance_ai.privacy import PersonalDataError
from smartfinance_ai.retrieval import InMemoryVectorIndex, index_pairs
from smartfinance_ai.search import SemanticSearch
from smartfinance_ai.search.interpreter import (
    LLM_CONFIDENCE,
    RETRIEVAL_CONFIDENCE,
    RULES,
    RULES_CONFIDENCE,
    Interpretation,
    LedgerQueryInterpreter,
)
from smartfinance_ai.search.jalali_ranges import JalaliDate
from tests.retrieval.fakes import TrigramEmbedder

TAXONOMY = load_taxonomy(1)
TODAY = JalaliDate(1405, 8, 15)


@dataclass
class Setup:
    interpreter: LedgerQueryInterpreter
    provider: ScriptedProvider
    embedder: TrigramEmbedder
    dictionary: MerchantDictionary

    async def read(self, query: str, *, allow_llm: bool = True) -> Interpretation:
        return await self.interpreter.interpret(query, TODAY, allow_llm=allow_llm)

    def asked(self, call: int = 0) -> dict[str, Any]:
        """What the LLM was given."""
        sent: dict[str, Any] = json.loads(self.provider.requests[call].messages[1].content)
        return sent


_EMBEDDER = TrigramEmbedder()
_INDEX = InMemoryVectorIndex(_EMBEDDER.dim)
index_pairs(_INDEX, _EMBEDDER, seed(1))


def _setup(*outcomes: dict[str, Any] | Exception, min_score: float = 0.0) -> Setup:
    provider = ScriptedProvider(outcomes, model_id="model-x")
    embedder = TrigramEmbedder()
    dictionary = MerchantDictionary(TAXONOMY)
    load_seed(dictionary)
    interpreter = LedgerQueryInterpreter(
        SemanticSearch(embedder, TAXONOMY, _INDEX, min_score=min_score),
        dictionary,
        LlmGateway([provider], TokenBudget(10_000_000), backoff_s=0),
    )
    embedder.calls.clear()
    return Setup(interpreter, provider, embedder, dictionary)


def _answer(**fields: Any) -> dict[str, Any]:
    return {
        "about_transactions": True,
        "category_ids": [],
        "merchants": [],
        "direction": "any",
        "names": [],
        **fields,
    }


def _dates(result: Interpretation) -> tuple[str, str]:
    dates = result.filter.dates
    return (str(dates.first), str(dates.last)) if dates else ("", "")


class TestReadWithoutAnyModel:
    """Dates, amounts, and words the catalog knows need no model."""

    async def test_the_example_of_the_contract(self) -> None:
        setup = _setup()

        result = await setup.read("قهوه‌های ماه پیش بالای ۲۰۰ هزار تومان")

        assert result.filter.category_ids == ("food.cafe",)
        assert result.filter.direction == "debit"
        assert _dates(result) == ("1405-07-01", "1405-07-30")
        assert result.filter.amounts is not None
        assert (result.filter.amounts.min_minor, result.filter.amounts.max_minor) == (2_000_000, 0)
        # The row of a café seldom says "coffee": no search for the word itself.
        assert result.filter.text_terms == ()
        assert result.explanation_fa == "کافه و کافی‌شاپ، مهر ۱۴۰۵، بیشتر از ۲۰۰ هزار تومان"
        assert (result.model_id, result.prompt_version) == (RULES, "")
        assert result.confidence == RULES_CONFIDENCE
        assert result.retrieved_ids == ("food.cafe",)
        assert setup.provider.requests == []
        assert setup.embedder.calls == []

    @pytest.mark.parametrize(
        ("query", "direction", "explanation"),
        [
            ("خریدهای دیروز", "debit", "هزینه‌ها، ۱۴ آبان ۱۴۰۵"),
            ("دیروز چقدر خرج کردم", "debit", "هزینه‌ها، ۱۴ آبان ۱۴۰۵"),
            ("واریزی‌های بالای ده میلیون تومن", "credit", "واریزها، بیشتر از ۱۰ میلیون تومان"),
            ("تراکنش‌های امروز", "", "۱۵ آبان ۱۴۰۵"),
            ("show my spending last month", "debit", "هزینه‌ها، مهر ۱۴۰۵"),
        ],
    )
    async def test_words_about_money_only_give_a_direction(
        self, query: str, direction: str, explanation: str
    ) -> None:
        setup = _setup()

        result = await setup.read(query)

        assert result.filter.direction == direction
        assert result.filter.category_ids == ()
        assert result.filter.text_terms == ()
        assert result.explanation_fa == explanation
        assert setup.provider.requests == []

    async def test_income_is_a_category_and_not_every_credit(self) -> None:
        result = await _setup().read("درآمد امسال")

        assert result.filter.category_ids == ("income",)
        assert result.filter.direction == "credit"

    async def test_a_named_merchant_comes_with_all_its_spellings(self) -> None:
        setup = _setup()

        result = await setup.read("دیجی‌کالا زیر ۱ میلیون")

        assert [m.merchant_key for m in result.filter.merchants] == ["دیجیکالا", "digikala"]
        assert result.filter.merchants[0].text == "دیجی کالا"
        assert result.filter.merchants[0].category_id == "shopping.online"
        # The user may have filed the shop elsewhere, and a refund from it counts too.
        assert result.filter.category_ids == ()
        assert result.filter.direction == ""
        assert result.explanation_fa == "دیجی کالا، کمتر از ۱ میلیون تومان"
        assert setup.provider.requests == []

    async def test_a_name_without_latin_letters_is_a_merchant_too(self) -> None:
        setup = _setup()

        result = await setup.read("شهروند ماه پیش")

        assert [m.text for m in result.filter.merchants] == ["شهروند"]
        assert setup.provider.requests == []

    @pytest.mark.parametrize(
        ("query", "category"),
        [
            ("هتل پارسال", "travel.lodging"),
            ("نانوایی", "food.groceries"),
            ("فست فود این ماه", "food.restaurant"),  # also written in Latin letters
        ],
    )
    async def test_a_kind_of_business_is_its_category(self, query: str, category: str) -> None:
        """It is in the dictionary, but it is not the name of a business."""
        setup = _setup()

        result = await setup.read(query)

        assert result.filter.category_ids == (category,)
        assert result.filter.merchants == ()
        assert setup.provider.requests == []

    async def test_a_word_for_what_the_merchant_sells_adds_nothing(self) -> None:
        setup = _setup()

        result = await setup.read("بسته اینترنت همراه ایرانسل")

        assert [m.text for m in result.filter.merchants] == ["ایرانسل", "irancell"]
        assert result.filter.category_ids == ()
        assert setup.provider.requests == []

    async def test_a_list_of_things_needs_no_model(self) -> None:
        setup = _setup()

        result = await setup.read("رستوران و کافه و تپسی این ماه")

        assert result.filter.category_ids == (
            "food.restaurant",
            "food.cafe",
            "transport.ride_hailing",
        )
        assert result.filter.merchants == ()
        assert setup.provider.requests == []

    async def test_several_merchants(self) -> None:
        result = await _setup().read("خرج تپسی و اسنپ مهر")

        keys = [m.merchant_key for m in result.filter.merchants]
        assert keys == ["تپسی", "tapsi", "اسنپ", "snapp"]
        assert result.filter.direction == "debit"
        assert result.explanation_fa == "تپسی، اسنپ، مهر ۱۴۰۵"

    async def test_the_longest_name_wins(self) -> None:
        result = await _setup().read("اسنپ فود")

        assert "اسنپفود" in {m.merchant_key for m in result.filter.merchants}
        assert "اسنپ" not in {m.merchant_key for m in result.filter.merchants}

    async def test_a_merchant_users_taught_is_known(self) -> None:
        setup = _setup()
        setup.dictionary.upsert(merchant_key("کافه نادری"), "food.cafe", EntrySource.PROMOTED)

        result = await setup.read("کافه نادری این ماه")

        assert [(m.merchant_key, m.text) for m in result.filter.merchants] == [
            ("کافهنادری", "کافه نادری")
        ]

    @pytest.mark.parametrize("query", ["چقدر", "تراکنش‌های من"])
    async def test_a_query_that_says_nothing_gives_an_empty_filter(self, query: str) -> None:
        result = await _setup().read(query)

        assert result.filter.is_empty
        assert result.explanation_fa == ""
        assert result.confidence == 0.0


class TestLlm:
    async def test_a_phrase_with_an_ending_is_still_the_phrase(self) -> None:
        setup = _setup()

        result = await setup.read("سینما رفتنای دو هفته اخیر")

        assert result.filter.category_ids == ("entertainment.events",)
        assert setup.provider.requests == []

    async def test_it_gets_the_words_that_are_left_and_the_candidates(self) -> None:
        setup = _setup(_answer(category_ids=["entertainment.events"]))

        result = await setup.read("سینما با بچه‌ها دو هفته اخیر زیر ۵۰۰ هزار تومان")

        asked = setup.asked()
        assert asked["query"] == "سینما با بچه‌ها"
        assert "entertainment.events" in {c["id"] for c in asked["categories"]}
        assert all(c["label"] for c in asked["categories"])
        assert result.filter.category_ids == ("entertainment.events",)
        assert result.filter.direction == "debit"
        assert _dates(result) == ("1405-08-02", "1405-08-15")
        assert result.explanation_fa == (
            "سینما و رویداد، از ۲ تا ۱۵ آبان ۱۴۰۵، کمتر از ۵۰۰ هزار تومان"
        )
        assert (result.model_id, result.prompt_version) == ("model-x", "search@1.0.0")
        assert result.confidence == LLM_CONFIDENCE
        assert set(result.filter.category_ids) <= set(result.retrieved_ids)

    async def test_it_can_only_choose_what_it_was_offered(self) -> None:
        setup = _setup(
            _answer(category_ids=["travel.lodging", "made.up", "crypto"], merchants=["بانک من"])
        )

        result = await setup.read("رزرو اقامتگاه جنگلی")

        request = setup.provider.requests[0]
        offered = {c["id"] for c in setup.asked()["categories"]}
        properties = request.json_schema["properties"]
        assert set(properties["category_ids"]["items"]["enum"]) == offered
        assert set(request.json_schema["required"]) == set(properties)
        assert request.json_schema["additionalProperties"] is False
        assert result.filter.category_ids == ("travel.lodging",)
        assert result.filter.merchants == ()

    async def test_it_is_never_asked_for_dates_or_amounts(self) -> None:
        setup = _setup(_answer())

        await setup.read("اسنپ با بچه‌ها ماه پیش")

        fields = set(setup.provider.requests[0].json_schema["properties"])
        assert fields == {
            "about_transactions",
            "category_ids",
            "merchants",
            "direction",
            "names",
        }

    async def test_a_query_about_something_else_gives_an_empty_filter(self) -> None:
        setup = _setup(_answer(about_transactions=False, category_ids=["transport.public"]))

        result = await setup.read("هوای دیروز تهران چطور بود")

        assert result.filter.is_empty
        assert result.confidence == 0.0
        assert result.explanation_fa == ""
        assert result.model_id == "model-x"

    async def test_names_it_does_not_know_are_searched_as_text(self) -> None:
        setup = _setup(_answer(direction="debit", names=["نادری", "خریدهای", "استانبول"]))

        result = await setup.read("خریدهای نادری")

        # Not a word about money, and not a word the user never wrote.
        assert result.filter.text_terms == ("نادری",)
        assert result.filter.direction == "debit"
        assert result.explanation_fa == "«نادری»"

    async def test_a_name_is_more_than_its_category(self) -> None:
        """One café was asked for. All of them would bury it."""
        setup = _setup(_answer(names=["کافه شیدا"], category_ids=["food.cafe"]))

        result = await setup.read("پرداخت به کافه شیدا")

        # Its row may say "coffee shop", so only the name itself is searched.
        assert result.filter.text_terms == ("شیدا",)
        assert result.filter.category_ids == ()
        assert result.filter.direction == "debit"

    async def test_a_name_keeps_the_way_it_was_written(self) -> None:
        setup = _setup(_answer(names=["نارین مارکت"]))

        result = await setup.read("خرید از نارین‌مارکت")

        assert result.filter.text_terms == ("نارین‌مارکت",)

    async def test_a_name_of_catalog_words_only_stays_whole(self) -> None:
        setup = _setup(_answer(names=["خانه قهوه"]))

        result = await setup.read("از خانه قهوه با بچه‌ها")

        assert result.filter.text_terms == ("خانه قهوه",)

    async def test_a_word_of_the_catalog_is_not_an_unknown_name(self) -> None:
        setup = _setup(_answer(names=["نمایشگاه"]))

        result = await setup.read("ورودی نمایشگاه")

        assert result.filter.category_ids == ("entertainment.events",)
        assert result.filter.text_terms == ()

    @pytest.mark.parametrize("someone", ["مامان", "مامانم", "دوستام", "mom"])
    async def test_family_and_friends_are_not_names(self, someone: str) -> None:
        """No bank message says "mom", so searching for it finds nothing."""
        setup = _setup(_answer(names=[someone], category_ids=["personal.gifts_donations"]))

        result = await setup.read(f"کادو برای تولد {someone}")

        assert result.filter.category_ids == ("personal.gifts_donations",)
        assert result.filter.text_terms == ()

    async def test_a_merchant_inside_a_longer_name_is_not_meant(self) -> None:
        """«هفت» is a chain of stores, and not the one in «هفت‌برگ»."""
        setup = _setup(_answer(names=["هفت‌برگ"], merchants=["هفت"]))

        result = await setup.read("خرید از هفت‌برگ")

        assert result.filter.text_terms == ("هفت‌برگ",)
        assert result.filter.merchants == ()

    async def test_a_name_beats_a_merchant_that_only_looks_like_it(self) -> None:
        setup = _setup(_answer(names=["نوری"], merchants=["اسنپ"]))

        result = await setup.read("حساب نوری اسنپ")

        assert result.filter.text_terms == ("نوری",)

    async def test_a_known_and_an_unknown_name_are_alternatives(self) -> None:
        """A row needs one of the words to search for, but every part of the filter."""
        setup = _setup(_answer(names=["شیدا"], merchants=["اسنپ"]))

        result = await setup.read("اسنپ و کافه شیدا")

        assert result.filter.merchants == ()
        assert result.filter.text_terms == ("شیدا", "اسنپ", "snapp")
        assert result.explanation_fa == "«شیدا»، «اسنپ»، «snapp»"

    async def test_a_name_and_a_kind_of_thing_become_the_kinds(self) -> None:
        setup = _setup(_answer(names=["شیدا"], category_ids=["food.cafe", "transport.fuel"]))

        result = await setup.read("کافه شیدا و بنزین")

        assert result.filter.category_ids == ("food.cafe", "transport.fuel")
        assert result.filter.text_terms == ()

    async def test_a_merchant_needs_no_category_of_its_own(self) -> None:
        setup = _setup(_answer(merchants=["فیلیمو"], category_ids=["entertainment.streaming"]))

        result = await setup.read("اشتراک فیلیمو")

        assert "فیلیمو" in {m["name"] for m in setup.asked()["merchants"]}
        assert [m.merchant_key for m in result.filter.merchants] == ["فیلیمو", "filimo"]
        assert result.filter.category_ids == ()

    async def test_a_word_that_describes_a_merchant_adds_no_category(self) -> None:
        setup = _setup(_answer(merchants=["فیلیمو"], category_ids=["bills.subscriptions"]))

        result = await setup.read("اشتراک فیلیمو")

        assert [m.merchant_key for m in result.filter.merchants] == ["فیلیمو", "filimo"]
        assert result.filter.category_ids == ()

    async def test_words_that_do_not_belong_together_are_for_the_llm(self) -> None:
        """A hair salon called Yas, and not the Yas grocery store."""
        setup = _setup(_answer(category_ids=["personal.care"]))

        result = await setup.read("آرایشگاه یاس")

        assert {m["name"] for m in setup.asked()["merchants"]} == {"یاس"}
        assert result.filter.category_ids == ("personal.care",)

    async def test_money_that_goes_the_other_way_is_for_the_llm(self) -> None:
        """«عیدی» is income in the catalog, but this one was given."""
        setup = _setup(_answer())

        result = await setup.read("هزینه عیدی")

        assert setup.asked()["query"] == "هزینه عیدی"
        assert result.filter.category_ids == ()
        assert result.filter.direction == "debit"

    async def test_a_category_is_offered_with_the_one_above_it(self) -> None:
        """«بلیت» alone could be a concert ticket."""
        setup = _setup(_answer(category_ids=["entertainment.events"]))

        await setup.read("بلیت کنسرت با بچه‌ها")

        labels = {c["id"]: c["label"] for c in setup.asked()["categories"]}
        assert labels["travel.tickets"] == "سفر › بلیت (Travel › Tickets)"

    async def test_a_kind_of_business_is_not_offered_as_a_merchant(self) -> None:
        """«قطار شهری» is in the dictionary and looks like the query, but it is the metro."""
        setup = _setup(_answer(category_ids=["travel.tickets"]))

        await setup.read("پرداخت بلیت قطار شهری با بچه‌ها")

        assert setup.asked()["merchants"] == []
        assert "transport.public" in {c["id"] for c in setup.asked()["categories"]}

    async def test_only_names_like_the_words_of_the_query_are_offered(self) -> None:
        setup = _setup(_answer())

        await setup.read("کادو برای تولد مامان")

        schema = setup.provider.requests[0].json_schema
        assert setup.asked()["merchants"] == []
        # An empty list of choices is not a valid schema.
        assert "merchants" not in schema["properties"]
        assert "merchants" not in schema["required"]

    async def test_a_merchant_or_a_category_becomes_categories(self) -> None:
        """A row has to pass both parts, so "Snapp or restaurants" cannot be one of each."""
        setup = _setup(_answer(merchants=["اسنپ"], category_ids=["food.restaurant"]))

        result = await setup.read("اسنپ و شام رستوران")

        assert result.filter.merchants == ()
        assert set(result.filter.category_ids) == {"food.restaurant", "transport.ride_hailing"}

    async def test_a_parent_covers_its_leaves(self) -> None:
        setup = _setup(_answer(category_ids=["travel.tickets", "travel"]))

        result = await setup.read("سفر بلیط هواپیما")

        assert result.filter.category_ids == ("travel",)

    async def test_the_category_decides_the_direction(self) -> None:
        """«خریدها» says money out, but a refund is money in."""
        setup = _setup(_answer(category_ids=["income.refund"], direction="debit"))

        result = await setup.read("برگشت وجه از خریدها")

        assert result.filter.direction == "credit"

    async def test_transfers_go_one_way(self) -> None:
        setup = _setup(_answer(category_ids=["transfer.from_person"]))

        result = await setup.read("پولایی که از دوستام رسید")

        assert result.filter.direction == "credit"

    async def test_the_answer_may_say_the_direction_when_no_word_does(self) -> None:
        setup = _setup(_answer(direction="credit", names=["نادری"]))

        result = await setup.read("نادری ریخت")

        assert result.filter.direction == "credit"


class TestWithoutTheLlm:
    @pytest.mark.parametrize("failure", [ProviderError("down", retryable=False), None])
    async def test_the_closest_category_is_the_answer(self, failure: Exception | None) -> None:
        setup = _setup(*([failure] if failure else []))

        result = await setup.read("کنسرت رفتن ماه پیش", allow_llm=failure is not None)

        assert len(setup.provider.requests) == (1 if failure else 0)
        assert result.filter.category_ids == ("entertainment.events",)
        assert _dates(result) == ("1405-07-01", "1405-07-30")
        assert (result.model_id, result.prompt_version) == ("fake/trigram@0", "")
        assert result.confidence == RETRIEVAL_CONFIDENCE < LLM_CONFIDENCE

    async def test_a_slow_llm_does_not_hold_the_answer(self) -> None:
        class Slow(ScriptedProvider):
            async def complete(self, request: CompletionRequest) -> CompletionResult:
                await asyncio.sleep(5)
                return await super().complete(request)

        setup = _setup()
        slow = LedgerQueryInterpreter(
            SemanticSearch(_EMBEDDER, TAXONOMY, _INDEX),
            setup.dictionary,
            LlmGateway([Slow([_answer()])], TokenBudget(1_000_000), backoff_s=0),
            timeout_s=0.01,
        )

        result = await slow.interpret("کنسرت رفتن", TODAY)

        assert result.filter.category_ids == ("entertainment.events",)
        assert result.model_id == "fake/trigram@0"

    async def test_a_named_merchant_is_enough(self) -> None:
        result = await _setup().read("اشتراک فیلیمو", allow_llm=False)

        assert [m.merchant_key for m in result.filter.merchants] == ["فیلیمو", "filimo"]
        assert result.filter.category_ids == ()

    async def test_words_nothing_is_close_to_are_searched_as_text(self) -> None:
        result = await _setup(min_score=1.5).read("خریدهای xyzzy دیروز", allow_llm=False)

        assert result.filter.category_ids == ()
        assert result.filter.text_terms == ("xyzzy",)
        assert result.filter.direction == "debit"
        assert result.confidence < RETRIEVAL_CONFIDENCE


class TestPrivacy:
    async def test_personal_data_is_refused_before_anything_reads_it(self) -> None:
        setup = _setup(_answer())

        with pytest.raises(PersonalDataError):
            await setup.read("واریز به 6037 9918 1234 5675")

        assert setup.embedder.calls == []
        assert setup.provider.requests == []

    async def test_long_numbers_do_not_reach_the_models(self) -> None:
        setup = _setup(_answer())

        await setup.read("سفارش 1234567 کنسرت")

        sent = setup.provider.requests[0].messages[1].content
        assert "1234567" not in sent
        assert all("1234567" not in text for call in setup.embedder.calls for text in call)

    async def test_the_query_is_not_logged(self, caplog: pytest.LogCaptureFixture) -> None:
        setup = _setup(ProviderError("down", retryable=False))

        with caplog.at_level(logging.DEBUG):
            await setup.read("کنسرت رفتن")

        assert "کنسرت" not in caplog.text

    async def test_only_the_first_200_characters_are_read(self) -> None:
        setup = _setup(_answer())

        await setup.read("کنسرت رفتن " + "x" * 190 + " پنهان")

        assert "پنهان" not in setup.provider.requests[0].messages[1].content
