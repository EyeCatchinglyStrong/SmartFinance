import hashlib
from datetime import UTC, datetime, timedelta

import pytest

from smartfinance_ai.knowledge import load_taxonomy
from smartfinance_ai.knowledge.dictionary import EntrySource, MerchantDictionary, load_seed
from smartfinance_ai.knowledge.taxonomy import TaxonomyError
from smartfinance_ai.learning import (
    Conflict,
    DictionaryChange,
    Feedback,
    FeedbackAggregator,
    InMemoryLearningStore,
    Outcome,
    SubmitResult,
)
from smartfinance_ai.learning.indexer import RetrievalIndexer
from smartfinance_ai.normalization import MerchantKey, merchant_key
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


def test_a_vote_that_arrives_after_its_contributor_was_erased_is_not_recorded() -> None:
    """Feedback and deletions wait in different queues, so this order does happen."""
    rig = Rig()
    rig.aggregator.forget_contributor(_who(0))

    result = rig.votes(1, "food.cafe")

    assert result.outcome is Outcome.IGNORED
    assert rig.store.tally(KEY) == {}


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


def test_a_text_with_personal_data_is_no_vote_and_is_not_logged(
    caplog: pytest.LogCaptureFixture,
) -> None:
    rig = Rig()

    result = rig.aggregator.submit(Feedback("کافه نادری 6037 9912 3456 7893", "food.cafe", _who(1)))

    assert result == SubmitResult(Outcome.IGNORED)
    assert rig.store.tally(KEY) == {}
    assert "6037" not in caplog.text


def test_numbers_that_identify_nobody_do_not_cost_a_vote() -> None:
    rig = Rig()

    rig.aggregator.submit(Feedback("کافه نادری پایانه 45128899", "food.cafe", _who(1)))

    assert rig.store.tally(KEY) == {"food.cafe": 1}


@pytest.mark.parametrize("merchant", ["[redacted]", "انتقال به [redacted]", "واریز از <NUM>"])
def test_a_masked_counterparty_collects_no_votes(merchant: str) -> None:
    """Rent for one user and a loan to a friend for the next. Five who agree prove nothing."""
    rig = Rig()

    assert rig.votes(5, "housing.rent", merchant=merchant).outcome is Outcome.IGNORED
    assert rig.dictionary.version == 0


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


class TestRevertSafety:
    def test_second_revert_does_not_restore_what_the_first_undid(self) -> None:
        rig = Rig()
        _promoted_then_replaced(rig)

        assert rig.aggregator.revert(KEY) is not None
        assert rig.dictionary.lookup(KEY) == "food.cafe"

        assert rig.aggregator.revert(KEY) is None
        assert rig.dictionary.lookup(KEY) == "food.cafe"

    def test_a_new_promotion_can_be_reverted_after_a_revert(self) -> None:
        rig = Rig()
        rig.votes(5, "food.cafe")
        rig.aggregator.revert(KEY)
        rig.votes(5, "food.restaurant", start=100)

        assert rig.aggregator.revert(KEY) is not None
        assert rig.dictionary.lookup(KEY) is None

    def test_nothing_to_revert_keeps_the_votes(self) -> None:
        rig = Rig()
        rig.votes(2, "food.cafe")

        assert rig.aggregator.revert(KEY) is None
        assert rig.store.tally(KEY) == {"food.cafe": 2}

    def test_revert_closes_a_queued_conflict_on_those_votes(self) -> None:
        rig = Rig()
        rig.votes(5, "food.cafe")
        rig.votes(3, "food.restaurant", start=5)
        rig.store.add_conflict(Conflict(KEY, {"food.cafe": 5}, "food.cafe", datetime.now(UTC)))

        rig.aggregator.revert(KEY)

        assert rig.store.open_conflicts() == []


def _queued(rig: Rig, merchant: str = "کافه نادری", start: int = 0) -> MerchantKey:
    """Three and three: enough votes, no winner."""
    rig.votes(3, "food.cafe", start=start, merchant=merchant)
    rig.votes(3, "food.restaurant", start=start + 3, merchant=merchant)
    return merchant_key(merchant)


class TestConflictQueue:
    def test_shows_current_votes_not_those_when_queued(self) -> None:
        rig = Rig()
        _queued(rig)
        rig.store.record_vote(KEY, _who(50), "food.groceries", datetime.now(UTC))

        (conflict,) = rig.aggregator.conflict_queue(10).conflicts

        assert conflict.tally == {"food.cafe": 3, "food.restaurant": 3, "food.groceries": 1}

    def test_oldest_first_and_limited(self) -> None:
        rig = Rig()
        first = _queued(rig, "کافه یک")
        second = _queued(rig, "کافه دو", start=10)
        _queued(rig, "کافه سه", start=20)

        page = rig.aggregator.conflict_queue(2)

        assert [c.merchant_key for c in page.conflicts] == [first, second]
        assert page.has_more
        assert not rig.aggregator.conflict_queue(3).has_more

    def test_merchant_below_k_after_erasure_is_hidden_then_purged(self) -> None:
        rig = Rig()
        _queued(rig)
        rig.aggregator.forget_contributor(_who(0))
        rig.aggregator.forget_contributor(_who(1))

        assert rig.aggregator.conflict_queue(10).conflicts == ()
        assert len(rig.store.open_conflicts()) == 1

        rig.aggregator.purge_before(datetime.now(UTC) - timedelta(days=180))

        assert rig.store.open_conflicts() == []

    def test_purge_keeps_merchants_still_at_k(self) -> None:
        rig = Rig()
        _queued(rig)

        rig.aggregator.purge_before(datetime.now(UTC) - timedelta(days=180))

        assert len(rig.store.open_conflicts()) == 1

    def test_hidden_merchant_comes_back_when_k_contributors_vote_again(self) -> None:
        rig = Rig()
        _queued(rig)
        rig.aggregator.forget_contributor(_who(0))
        rig.aggregator.forget_contributor(_who(1))

        assert rig.aggregator.conflict_queue(10).conflicts == ()

        rig.votes(1, "food.groceries", start=50)

        assert len(rig.aggregator.conflict_queue(10).conflicts) == 1


class TestResolveConflict:
    def test_category_becomes_a_curated_entry_votes_cannot_overwrite(self) -> None:
        rig = Rig()
        key = _queued(rig)

        resolution = rig.aggregator.resolve_conflict(key, "food.groceries")

        assert resolution.resolved
        assert resolution.change is not None
        entry = rig.dictionary.entry(key)
        assert entry is not None
        assert (entry.category_id, entry.source) == ("food.groceries", EntrySource.CURATED)
        assert resolution.change.entry == entry
        assert rig.store.open_conflicts() == []
        assert rig.store.tally(key) == {}
        record = rig.store.last_promotion(key)
        assert record is not None
        assert (record.new_category, record.reason) == ("food.groceries", "resolved")

        assert rig.votes(5, "food.cafe", start=100).outcome is Outcome.CONFLICT
        assert rig.dictionary.lookup(key) == "food.groceries"
        assert rig.aggregator.revert(key) is None

    def test_dismiss_changes_no_entry_and_needs_k_new_votes_to_return(self) -> None:
        rig = Rig()
        key = _queued(rig)

        resolution = rig.aggregator.resolve_conflict(key, None)

        assert resolution.resolved
        assert resolution.change is None
        assert rig.dictionary.lookup(key) is None
        assert rig.store.open_conflicts() == []
        assert rig.votes(4, "food.cafe", start=100).outcome is Outcome.RECORDED
        assert rig.store.open_conflicts() == []

    def test_keeping_the_curated_answer_is_no_dictionary_change(self) -> None:
        rig = Rig(seeded=True)
        snapp = merchant_key("اسنپ")
        rig.votes(5, "food.cafe", merchant="اسنپ")
        version = rig.dictionary.version

        resolution = rig.aggregator.resolve_conflict(snapp, "transport.ride_hailing")

        assert resolution.resolved
        assert resolution.change is None
        assert rig.dictionary.version == version
        assert rig.store.tally(snapp) == {}

    def test_not_queued_does_nothing(self) -> None:
        rig = Rig()
        rig.votes(2, "food.cafe")

        resolution = rig.aggregator.resolve_conflict(KEY, "food.groceries")

        assert not resolution.resolved
        assert rig.dictionary.lookup(KEY) is None
        assert rig.store.tally(KEY) == {"food.cafe": 2}

    def test_repeating_it_does_nothing(self) -> None:
        rig = Rig()
        key = _queued(rig)
        rig.aggregator.resolve_conflict(key, "food.groceries")
        version = rig.dictionary.version

        assert not rig.aggregator.resolve_conflict(key, "food.cafe").resolved
        assert rig.dictionary.version == version

    @pytest.mark.parametrize("category", ["no.such", "other"])
    def test_bad_category_is_refused_and_stays_queued(self, category: str) -> None:
        rig = Rig()
        key = _queued(rig)

        with pytest.raises(TaxonomyError):
            rig.aggregator.resolve_conflict(key, category)

        assert len(rig.store.open_conflicts()) == 1
        assert rig.dictionary.lookup(key) is None


class TestIndexFollowsAdminDecisions:
    @staticmethod
    def _rig() -> tuple[Rig, InMemoryVectorIndex, FeedbackAggregator]:
        embedder = TrigramEmbedder()
        index = InMemoryVectorIndex(embedder.dim)
        rig = Rig()
        aggregator = FeedbackAggregator(
            rig.store, rig.dictionary, listeners=[RetrievalIndexer(embedder, index)]
        )
        return rig, index, aggregator

    def test_revert_to_a_previous_category_leaves_no_stale_label(self) -> None:
        rig, index, aggregator = self._rig()
        for n in range(5):
            aggregator.submit(Feedback("کافه نادری", "food.cafe", _who(n)))
        aggregator.purge_before(datetime.now(UTC))  # the old votes age out
        for n in range(5, 10):
            aggregator.submit(Feedback("کافه نادری", "food.restaurant", _who(n)))
        assert rig.dictionary.lookup(KEY) == "food.restaurant"
        assert len(index) == 1

        change = aggregator.revert(KEY)

        assert change is not None
        assert not change.entry.deleted
        assert len(index) == 0

    def test_resolution_leaves_no_stale_label(self) -> None:
        rig, index, aggregator = self._rig()
        for n in range(5):
            aggregator.submit(Feedback("کافه نادری", "food.cafe", _who(n)))
        assert len(index) == 1
        rig.store.add_conflict(Conflict(KEY, {"food.cafe": 5}, "food.cafe", datetime.now(UTC)))

        aggregator.resolve_conflict(KEY, "food.groceries")

        assert len(index) == 0
