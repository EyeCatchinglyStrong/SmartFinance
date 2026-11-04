import pytest

from smartfinance_ai.knowledge import TaxonomyError, load_taxonomy
from smartfinance_ai.knowledge.dictionary import MerchantDictionary, load_seed
from smartfinance_ai.normalization import MerchantKey, merchant_key


def _dictionary(horizon: int = 10_000) -> MerchantDictionary:
    return MerchantDictionary(load_taxonomy(1), tombstone_horizon=horizon)


K = MerchantKey


def test_seed_loads_and_resolves_spelling_variants() -> None:
    dictionary = _dictionary()

    assert load_seed(dictionary) > 20
    assert dictionary.lookup(merchant_key("SNAPP")) == "transport.ride_hailing"
    assert dictionary.lookup(merchant_key("اسنپ")) == "transport.ride_hailing"
    assert dictionary.lookup(merchant_key("اسنپ‌فود")) == "food.delivery"
    assert dictionary.lookup(merchant_key("www.digikala.com")) == "shopping.online"
    assert dictionary.lookup(merchant_key("فروشگاه رفاه شعبه ۱۲")) == "food.groceries"


def test_seed_categories_all_exist() -> None:
    dictionary = _dictionary()
    load_seed(dictionary)
    taxonomy = load_taxonomy(1)

    for entry in dictionary.delta(0).entries:
        assert entry.category_id in taxonomy


def test_upsert_versions_every_change() -> None:
    dictionary = _dictionary()

    first = dictionary.upsert(K("a"), "food.cafe")
    unchanged = dictionary.upsert(K("a"), "food.cafe")
    changed = dictionary.upsert(K("a"), "food.restaurant")

    assert first is not None
    assert first.version == 1
    assert unchanged is None
    assert changed is not None
    assert changed.version == 2
    assert dictionary.version == 2


def test_rejects_unknown_category_and_empty_key() -> None:
    dictionary = _dictionary()

    with pytest.raises(TaxonomyError):
        dictionary.upsert(K("a"), "food.unknown")
    with pytest.raises(ValueError, match="empty"):
        dictionary.upsert(K(""), "food.cafe")


def test_remove_leaves_a_tombstone_in_deltas() -> None:
    dictionary = _dictionary()
    dictionary.upsert(K("a"), "food.cafe")
    dictionary.upsert(K("b"), "food.cafe")

    dictionary.remove(K("a"))
    delta = dictionary.delta(2)

    assert dictionary.lookup(K("a")) is None
    assert len(dictionary) == 1
    assert [(e.merchant_key, e.deleted) for e in delta.entries] == [("a", True)]
    assert not delta.full_snapshot
    assert dictionary.remove(K("a")) is None


def test_delta_returns_only_newer_entries_in_version_order() -> None:
    dictionary = _dictionary()
    for key in "abc":
        dictionary.upsert(K(key), "food.cafe")

    delta = dictionary.delta(1)

    assert [e.merchant_key for e in delta.entries] == ["b", "c"]
    assert delta.current_version == 3


@pytest.mark.parametrize("since", [0, 99])
def test_unknown_or_initial_version_gets_a_snapshot_without_tombstones(since: int) -> None:
    dictionary = _dictionary()
    dictionary.upsert(K("a"), "food.cafe")
    dictionary.upsert(K("b"), "food.cafe")
    dictionary.remove(K("b"))

    delta = dictionary.delta(since)

    assert delta.full_snapshot
    assert [e.merchant_key for e in delta.entries] == ["a"]


def test_caller_older_than_horizon_gets_a_snapshot() -> None:
    dictionary = _dictionary(horizon=2)
    for key in "abcde":
        dictionary.upsert(K(key), "food.cafe")

    assert dictionary.delta(1).full_snapshot
    assert not dictionary.delta(4).full_snapshot
