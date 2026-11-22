import hashlib
from datetime import UTC, datetime, timedelta

import pytest

from smartfinance_ai.knowledge import load_taxonomy
from smartfinance_ai.knowledge.dictionary import EntrySource, MerchantDictionary, load_seed
from smartfinance_ai.learning import (
    DictionaryChange,
    Feedback,
    FeedbackAggregator,
    InMemoryLearningStore,
    Outcome,
    SubmitResult,
)
from smartfinance_ai.learning.indexer import RetrievalIndexer
from smartfinance_ai.normalization import merchant_key
from smartfinance_ai.retrieval import InMemoryVectorIndex
from tests.retrieval.fakes import TrigramEmbedder

TAXONOMY = load_taxonomy(1)
KEY = merchant_key("کافه نادری")


def _who(n: int) -> str:
    return hashlib.sha256(str(n).encode()).hexdigest()


class Rig:
    def __init__(self, *, seeded: bool = False) -> None:
        self.dictionary = MerchantDictionary(TAXONOMY)
        if seeded:
            load_seed(self.dictionary)
        self.store = InMemoryLearningStore()
        self.changes: list[DictionaryChange] = []
        self.aggregator = FeedbackAggregator(
            self.store, self.dictionary, k=5, min_agreement=0.8, listeners=[self.changes.append]
        )

    def votes(
        self, count: int, category: str, start: int = 0, merchant: str = "کافه نادری"
    ) -> SubmitResult:
        result = SubmitResult(Outcome.IGNORED)
        for n in range(start, start + count):
            result = self.aggregator.submit(Feedback(merchant, category, _who(n)))
        return result


def test_five_distinct_contributors_promote() -> None:
    rig = Rig()

    assert rig.votes(4, "food.cafe").outcome is Outcome.RECORDED
    assert rig.dictionary.lookup(KEY) is None

    result = rig.votes(1, "food.cafe", start=4)

    assert result.outcome is Outcome.PROMOTED
    assert rig.dictionary.lookup(KEY) == "food.cafe"
    assert rig.dictionary.entry(KEY).source is EntrySource.PROMOTED  # type: ignore[union-attr]
    assert rig.changes[0].text == "کافه نادری"


def test_one_contributor_cannot_outvote_anyone() -> None:
    rig = Rig()

    for _ in range(20):
        rig.aggregator.submit(Feedback("کافه نادری", "food.cafe", _who(1)))

    assert rig.dictionary.lookup(KEY) is None
    assert rig.store.tally(KEY) == {"food.cafe": 1}


def test_changing_your_mind_replaces_your_vote() -> None:
    rig = Rig()

    rig.aggregator.submit(Feedback("کافه نادری", "food.cafe", _who(1)))
    rig.aggregator.submit(Feedback("کافه نادری", "food.restaurant", _who(1)))

    assert rig.store.tally(KEY) == {"food.restaurant": 1}


def test_spelling_variants_vote_for_the_same_merchant() -> None:
    rig = Rig()

    rig.votes(3, "food.cafe", merchant="کافه نادری")
    result = rig.votes(2, "food.cafe", start=3, merchant="كافه  نادري")

    assert result.outcome is Outcome.PROMOTED


def test_below_agreement_goes_to_the_admin_queue() -> None:
    rig = Rig()
    rig.votes(4, "food.cafe")

    result = rig.votes(2, "food.restaurant", start=4)  # 4 of 6 = 67%

    assert result.outcome is Outcome.CONFLICT
    assert rig.dictionary.lookup(KEY) is None
    assert rig.store.open_conflicts()[0].merchant_key == KEY


def test_curated_entries_are_never_overwritten() -> None:
    rig = Rig(seeded=True)
    version = rig.dictionary.version

    result = rig.votes(10, "food.cafe", merchant="اسنپ")

    assert result.outcome is Outcome.CONFLICT
    assert rig.dictionary.lookup(merchant_key("اسنپ")) == "transport.ride_hailing"
    assert rig.dictionary.version == version
    assert rig.changes == []


def test_votes_turning_against_a_promoted_entry_demote_it_then_promote_the_winner() -> None:
    rig = Rig()
    rig.votes(5, "food.cafe")

    rig.votes(25, "food.restaurant", start=5)  # 25 of 30 = 83%

    assert rig.dictionary.lookup(KEY) == "food.restaurant"
    assert [(c.entry.category_id, c.entry.deleted) for c in rig.changes] == [
        ("food.cafe", False),
        ("food.cafe", True),
        ("food.restaurant", False),
    ]


def _promoted_then_replaced(rig: Rig) -> None:
    """Old votes for one category age out, then a new category wins outright."""
    now = datetime(2026, 11, 4, tzinfo=UTC)
    old = now - timedelta(days=200)
    for n in range(5):
        rig.aggregator.submit(Feedback("کافه نادری", "food.cafe", _who(n), old))
    rig.aggregator.purge_before(now - timedelta(days=180))
    for n in range(5, 10):
        rig.aggregator.submit(Feedback("کافه نادری", "food.restaurant", _who(n), now))


def test_new_winner_replaces_a_promoted_entry_whose_votes_aged_out() -> None:
    rig = Rig()

    _promoted_then_replaced(rig)

    assert rig.dictionary.lookup(KEY) == "food.restaurant"
    assert [c.entry.category_id for c in rig.changes] == ["food.cafe", "food.restaurant"]


def test_promoted_entry_is_removed_when_support_falls_below_half() -> None:
    rig = Rig()
    rig.votes(5, "food.cafe")

    result = rig.votes(6, "food.restaurant", start=5)  # 5 of 11 still back it

    assert result.outcome is Outcome.DEMOTED
    assert rig.dictionary.lookup(KEY) is None
    assert rig.changes[-1].entry.deleted
    assert rig.dictionary.delta(1).entries[-1].deleted  # devices learn it too


def test_fallback_category_is_never_promoted() -> None:
    rig = Rig()

    result = rig.votes(10, "other")

    assert result.outcome is Outcome.CONFLICT
    assert rig.dictionary.lookup(KEY) is None


def test_revert_undoes_the_promotion_and_needs_new_votes() -> None:
    rig = Rig()
    rig.votes(5, "food.cafe")

    change = rig.aggregator.revert(KEY)

    assert change is not None
    assert change.entry.deleted
    assert rig.dictionary.lookup(KEY) is None
    assert rig.store.tally(KEY) == {}
    assert rig.votes(1, "food.cafe", start=100).outcome is Outcome.RECORDED


def test_revert_restores_the_previous_promoted_category() -> None:
    rig = Rig()
    _promoted_then_replaced(rig)

    rig.aggregator.revert(KEY)

    assert rig.dictionary.lookup(KEY) == "food.cafe"


def test_revert_leaves_curated_entries_alone() -> None:
    rig = Rig(seeded=True)

    assert rig.aggregator.revert(merchant_key("اسنپ")) is None
    assert rig.dictionary.lookup(merchant_key("اسنپ")) == "transport.ride_hailing"


def test_forgetting_a_contributor_erases_their_votes_and_keeps_the_aggregate() -> None:
    rig = Rig()
    rig.votes(5, "food.cafe")

    assert rig.aggregator.forget_contributor(_who(0)) == 1

    assert rig.store.tally(KEY) == {"food.cafe": 4}
    assert rig.dictionary.lookup(KEY) == "food.cafe"


def test_purge_deletes_old_votes_only() -> None:
    rig = Rig()
    now = datetime(2026, 11, 4, tzinfo=UTC)
    rig.aggregator.submit(Feedback("کافه نادری", "food.cafe", _who(1), now - timedelta(days=200)))
    rig.aggregator.submit(Feedback("کافه نادری", "food.cafe", _who(2), now))

    assert rig.aggregator.purge_before(now - timedelta(days=180)) == 1

    assert rig.store.tally(KEY) == {"food.cafe": 1}


@pytest.mark.parametrize(
    ("merchant", "category", "contributor"),
    [
        ("کافه", "no.such.category", _who(1)),
        ("کافه", "food.cafe", "09121234567"),
        ("کافه", "food.cafe", ""),
        ("6037 9912 3456 7890", "food.cafe", _who(1)),
    ],
)
def test_bad_feedback_is_ignored(merchant: str, category: str, contributor: str) -> None:
    rig = Rig()

    result = rig.aggregator.submit(Feedback(merchant, category, contributor))

    assert result.outcome is Outcome.IGNORED
    assert rig.dictionary.version == 0


def test_pii_never_reaches_the_store_and_is_not_logged(caplog: pytest.LogCaptureFixture) -> None:
    rig = Rig()

    rig.aggregator.submit(Feedback("کافه نادری 6037 9912 3456 7890", "food.cafe", _who(1)))

    assert "6037" not in caplog.text
    assert rig.store.tally(KEY) == {"food.cafe": 1}


def test_failing_listener_does_not_lose_the_promotion() -> None:
    def boom(_: DictionaryChange) -> None:
        raise RuntimeError("index down")

    rig = Rig()
    aggregator = FeedbackAggregator(rig.store, rig.dictionary, listeners=[boom])

    for n in range(5):
        aggregator.submit(Feedback("کافه نادری", "food.cafe", _who(n)))

    assert rig.dictionary.lookup(KEY) == "food.cafe"


def test_promoted_merchant_becomes_a_retrieval_neighbour_and_demotion_removes_it() -> None:
    embedder = TrigramEmbedder()
    index = InMemoryVectorIndex(embedder.dim)
    indexer = RetrievalIndexer(embedder, index)
    rig = Rig()
    aggregator = FeedbackAggregator(rig.store, rig.dictionary, listeners=[indexer])

    for n in range(5):
        aggregator.submit(Feedback("کافه نادری", "food.cafe", _who(n)))
    assert len(index) == 1

    for n in range(5, 11):
        aggregator.submit(Feedback("کافه نادری", "food.restaurant", _who(n)))
    assert len(index) == 0
