"""Shape of the curated merchant seed, and the behaviour the midterm demo relies on.

The demo narrates two outcomes on stage: a well-known merchant resolves at the
dictionary level with no network round trip, and an ambiguous one does not, so it
lands in the review queue. Both are properties of this file, so they are asserted
here rather than rehearsed.
"""

import json
from collections import Counter
from importlib import resources

import pytest

from smartfinance_ai.knowledge import load_taxonomy
from smartfinance_ai.knowledge.dictionary import (
    MerchantDictionary,
    load_seed,
    seed_entries,
    seed_pairs,
)
from smartfinance_ai.normalization import merchant_key

# Spec floor for the L2 level (007 FR-037): businesses, and not kinds of business or spellings.
MINIMUM_BUSINESSES = 500


def _entries() -> list[dict[str, str]]:
    resource = resources.files("smartfinance_ai.knowledge") / "data" / "merchant_seed_v1.json"
    payload: dict[str, object] = json.loads(resource.read_text(encoding="utf-8"))
    entries = payload["entries"]
    assert isinstance(entries, list)
    return entries


def _dictionary() -> MerchantDictionary:
    dictionary = MerchantDictionary(load_taxonomy(1))
    load_seed(dictionary)
    return dictionary


def test_seed_holds_at_least_the_spec_floor() -> None:
    businesses = [merchant for merchant in seed_entries(1) if not merchant.is_generic]

    assert len(businesses) >= MINIMUM_BUSINESSES


def test_no_business_is_listed_twice() -> None:
    keys = [key for m in seed_entries(1) for key in {merchant_key(name) for name in m.names}]

    assert [key for key, count in Counter(keys).items() if count > 1] == []


@pytest.mark.parametrize("words", ["شب", "دی", "امید", "حافظ", "برق من", "بیمه ما", "سیر و سفر"])
def test_what_people_say_in_a_question_is_no_name(words: str) -> None:
    """«قبض برق من» is about the bill. The search would look for the app of that name."""
    assert _dictionary().lookup(merchant_key(words)) is None


def test_every_seed_category_is_a_taxonomy_leaf() -> None:
    taxonomy = load_taxonomy(1)

    unknown = {e["category_id"] for e in _entries() if e["category_id"] not in taxonomy}

    assert unknown == set()


def test_every_name_normalizes_to_a_key() -> None:
    pairs = seed_pairs(load_taxonomy(1).version)

    empty = [name for name, _ in pairs if not merchant_key(name)]

    assert empty == []


@pytest.mark.parametrize("name", ["تاکسی", "هتل", "فست فود", "سی ان جی", "قطار شهری", "قسط"])
def test_a_kind_of_business_is_marked(name: str) -> None:
    """A query that says it means the category, and not one business."""
    (entry,) = (e for e in seed_entries(1) if name in e.names)

    assert entry.is_generic


@pytest.mark.parametrize("name", ["شهروند", "هتل هما", "بیمه آسیا", "اسنپ", "شهر کتاب", "نایب"])
def test_a_name_is_not_marked(name: str) -> None:
    (entry,) = (e for e in seed_entries(1) if name in e.names)

    assert not entry.is_generic


def test_no_key_is_claimed_by_two_categories() -> None:
    """A later duplicate would silently overwrite an earlier merchant's category."""
    seen: dict[str, str] = {}
    clashes = []
    for name, category_id in seed_pairs(load_taxonomy(1).version):
        key = merchant_key(name)
        if seen.setdefault(key, category_id) != category_id:
            clashes.append((name, key, seen[key], category_id))

    assert clashes == []


@pytest.mark.parametrize(
    ("merchant", "category_id"),
    [
        ("اسنپ‌فود", "food.delivery"),
        ("خرید از اسنپ‌فود", "food.delivery"),
        ("اسنپ", "transport.ride_hailing"),
        ("دیجی‌کالا", "shopping.online"),
        ("هایپراستار", "food.groceries"),
        ("کافه ویونا", "food.cafe"),
        ("فیلیمو", "entertainment.streaming"),
        ("ایرانسل", "bills.mobile"),
        ("بیمه ایران", "health.insurance"),
        ("داروخانه", "health.pharmacy"),
        ("نوبیتکس", "financial.investment"),
        ("دیجی‌کالا جت", "food.groceries"),
        ("بیمارستان میلاد شعبه 2", "health.medical"),
        ("پرداخت اینترنتی فلایتیو", "travel.tickets"),
    ],
)
def test_demo_merchants_resolve_at_the_dictionary_level(merchant: str, category_id: str) -> None:
    assert _dictionary().lookup(merchant_key(merchant)) == category_id


@pytest.mark.parametrize(
    "merchant",
    [
        "پرداخت پارس",
        "پرداخت الکترونیک پارس",
        "فروشگاه بهار",
        "انتقال پایا",
        "کافه لمیز",
        "کافه نادری",
    ],
)
def test_review_queue_merchants_stay_out_of_the_dictionary(merchant: str) -> None:
    """These must miss L2 so the cascade falls through and the item needs review."""
    assert _dictionary().lookup(merchant_key(merchant)) is None
