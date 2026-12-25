"""Merchant words → key, display name, category. Dictionary first, index after."""

from dataclasses import dataclass

from smartfinance_ai.knowledge import load_taxonomy
from smartfinance_ai.knowledge.dictionary import MerchantDictionary
from smartfinance_ai.voice.merchants import CatalogMerchantResolver

TAXONOMY = load_taxonomy(1)


@dataclass(frozen=True, slots=True)
class _Match:
    merchant_key: str
    text: str
    category_id: str
    score: float


@dataclass(frozen=True, slots=True)
class _Result:
    merchants: tuple[_Match, ...]


class _Index:
    def __init__(self, *matches: _Match, fail: bool = False) -> None:
        self.queries: list[str] = []
        self._matches, self._fail = matches, fail

    def search(self, query: str, limit: int = 3) -> _Result:
        self.queries.append(query)
        if self._fail:
            raise RuntimeError("index down")
        return _Result(self._matches)


def _dictionary() -> MerchantDictionary:
    dictionary = MerchantDictionary(TAXONOMY)
    dictionary.load([("اسنپ", "transport.ride_hailing"), ("شاتل", "bills.internet")])
    return dictionary


def _resolver(index: _Index | None = None) -> CatalogMerchantResolver:
    return CatalogMerchantResolver(_dictionary(), index)


class TestDictionary:
    def test_an_exact_name_resolves_to_its_category(self) -> None:
        resolution = _resolver().resolve("اسنپ")

        assert resolution.merchant_key == "اسنپ"
        assert resolution.category_id == "transport.ride_hailing"
        assert resolution.source == "dictionary"
        assert resolution.resolved

    def test_recognition_spelling_variants_fold_to_the_same_key(self) -> None:
        for spelling in ["اسنپ", " اسنپ ", "اسنپ‌", "ديجي"[:0] + "اسنپ"]:
            assert _resolver().resolve(spelling).merchant_key == "اسنپ"

    def test_a_merchant_word_inside_a_phrase_is_found(self) -> None:
        resolution = _resolver().resolve("قبض اینترنت شاتل")

        assert resolution.merchant_key == "شاتل"
        assert resolution.category_id == "bills.internet"

    def test_one_letter_is_not_a_merchant_name(self) -> None:
        resolution = _resolver().resolve("ا")

        assert not resolution.resolved
        assert resolution.source == "unresolved"


class TestIndex:
    def test_a_close_neighbour_answers_when_the_dictionary_does_not(self) -> None:
        index = _Index(_Match("زودفود", "زودفود", "food.delivery", 0.95))

        resolution = _resolver(index).resolve("زود فود")

        assert resolution.merchant_key == "زودفود"
        assert resolution.category_id == "food.delivery"
        assert resolution.source == "index"
        assert resolution.score == 0.95

    def test_a_distant_neighbour_is_not_a_match(self) -> None:
        index = _Index(_Match("زودفود", "زودفود", "food.delivery", 0.40))

        resolution = _resolver(index).resolve("یه چیز ناشناس")

        assert not resolution.resolved
        assert resolution.display_name_fa == "یه چیز ناشناس"

    def test_an_index_failure_costs_only_the_match(self) -> None:
        resolution = _resolver(_Index(fail=True)).resolve("یه چیز ناشناس")

        assert not resolution.resolved
        assert resolution.category_id == ""

    def test_without_an_index_an_unknown_name_is_unresolved(self) -> None:
        resolution = _resolver().resolve("یه چیز ناشناس")

        assert not resolution.resolved
        assert resolution.display_name_fa == "یه چیز ناشناس"

    def test_the_dictionary_is_tried_before_the_index(self) -> None:
        index = _Index(_Match("x", "x", "other", 1.0))

        _resolver(index).resolve("اسنپ")

        assert index.queries == []
