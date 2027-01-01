"""What every skeleton store has to do. Run on the in-memory store and on Postgres."""

import hashlib
import uuid
from datetime import UTC, datetime, timedelta

import pytest

from smartfinance_ai.induction.cluster import cluster_id
from smartfinance_ai.induction.store import Claim, Proposal, Skeleton, SkeletonStore

NOW = datetime(2027, 1, 1, 12, tzinfo=UTC)
SHAPE = "برداشت <AMOUNT>"
CLUSTER = cluster_id("bank-mellat", SHAPE)


def who(n: int) -> str:
    return hashlib.sha256(f"device {n}".encode()).hexdigest()


def skeleton(
    device: int,
    text: str = "برداشت <AMOUNT> ریال",
    *,
    shape: str = SHAPE,
    bank_id: str = "bank-mellat",
    at: datetime = NOW,
) -> Skeleton:
    return Skeleton(
        bank_id=bank_id,
        sender_id="BankMellat",
        text=text,
        text_hash=hashlib.sha256(text.encode()).hexdigest(),
        shape_key=shape,
        contributor=who(device),
        bundle_version=7,
        at=at,
    )


def proposal(cluster: str = CLUSTER, at: datetime = NOW) -> Proposal:
    return Proposal(
        proposal_id=uuid.uuid4(),
        cluster_id=cluster,
        pattern=r"برداشت\s+(?P<amount>[0-9,]+)",
        yaml="templates: []",
        provenance={"level": "llm", "model_id": "m", "prompt_version": "p@1"},
        at=at,
    )


def due(store: SkeletonStore, now: datetime = NOW, *, k: int = 3) -> list[str]:
    """What a worker would get now, one after the other. It lets go of all of it at once."""
    until = now + timedelta(microseconds=1)
    return [claim.cluster_id for claim in iter(lambda: store.claim(k, now=now, until=until), None)]


class StoreContract:
    @pytest.fixture
    def store(self) -> SkeletonStore:
        raise NotImplementedError

    def _devices(self, store: SkeletonStore, cluster: str = CLUSTER) -> set[str]:
        return {member.contributor for member in store.members(cluster)}

    def test_what_a_device_sent_before_is_a_duplicate(self, store: SkeletonStore) -> None:
        assert store.submit([skeleton(1), skeleton(1)]) == 1
        assert store.submit([skeleton(1)]) == 0
        assert len(store.members(CLUSTER)) == 1

    def test_the_same_skeleton_from_another_device_is_what_k_counts(
        self, store: SkeletonStore
    ) -> None:
        assert store.submit([skeleton(1), skeleton(2)]) == 2
        assert self._devices(store) == {who(1), who(2)}

    def test_banks_and_shapes_are_apart(self, store: SkeletonStore) -> None:
        store.submit(
            [
                skeleton(1),
                skeleton(2, bank_id="bank-melli"),
                skeleton(3, "واریز <AMOUNT> ریال", shape="واریز <AMOUNT>"),
            ]
        )

        assert self._devices(store) == {who(1)}
        assert self._devices(store, cluster_id("bank-melli", SHAPE)) == {who(2)}
        assert self._devices(store, cluster_id("bank-mellat", "واریز <AMOUNT>")) == {who(3)}

    def test_an_unknown_cluster_has_no_members(self, store: SkeletonStore) -> None:
        assert store.members("no such cluster") == []

    def test_one_device_cannot_crowd_out_the_others(self, store: SkeletonStore) -> None:
        store.submit([skeleton(n) for n in (1, 2)])
        for n in range(600):
            store.submit([skeleton(3, "ا" * n + " <AMOUNT>", at=NOW + timedelta(minutes=n))])

        members = store.members(CLUSTER)

        assert {m.contributor for m in members} == {who(1), who(2), who(3)}
        assert len(members) < 30
        assert members[0].contributor == who(3)  # newest first

    def _claim(self, store: SkeletonStore, now: datetime = NOW) -> Claim:
        claim = store.claim(3, now=now, until=now + timedelta(minutes=10))
        assert claim is not None
        return claim

    def test_devices_make_a_format_due_not_messages(self, store: SkeletonStore) -> None:
        store.submit([skeleton(1, f"برداشت <AMOUNT> {word}") for word in ("الف", "ب", "پ")])
        store.submit([skeleton(2)])
        assert due(store) == []

        store.submit([skeleton(3)])
        assert due(store) == [CLUSTER]

    def test_what_a_worker_learns(self, store: SkeletonStore) -> None:
        store.submit([skeleton(n) for n in range(4)])

        claim = self._claim(store)

        assert claim == Claim(CLUSTER, "bank-mellat", 4, NOW + timedelta(minutes=10))

    def test_what_most_devices_sent_comes_first(self, store: SkeletonStore) -> None:
        for count, word in ((3, "یک"), (5, "دو"), (4, "سه")):
            store.submit([skeleton(n, shape=f"{word} <AMOUNT>") for n in range(count)])

        assert due(store) == [
            cluster_id("bank-mellat", f"{word} <AMOUNT>") for word in ("دو", "سه", "یک")
        ]

    def test_nobody_else_gets_a_claimed_format(self, store: SkeletonStore) -> None:
        store.submit([skeleton(n) for n in range(3)])
        claim = self._claim(store)

        assert due(store) == []
        assert due(store, claim.until - timedelta(seconds=1)) == []
        assert due(store, claim.until) == [CLUSTER]  # that worker must have died

    def test_what_gave_nothing_waits_for_twice_the_devices(self, store: SkeletonStore) -> None:
        store.submit([skeleton(n) for n in range(3)])

        assert store.attempted(self._claim(store))

        store.submit([skeleton(n) for n in range(5)])
        assert due(store, NOW + timedelta(days=20)) == []
        store.submit([skeleton(5)])
        assert store.attempted(self._claim(store, NOW + timedelta(days=20)))
        store.submit([skeleton(n) for n in range(11)])
        assert due(store, NOW + timedelta(days=40)) == []

    def test_a_worker_that_took_too_long_settles_nothing(self, store: SkeletonStore) -> None:
        store.submit([skeleton(n) for n in range(3)])
        slow = self._claim(store)
        other = self._claim(store, slow.until)

        assert not store.attempted(slow)

        assert due(store, slow.until) == []
        assert store.attempted(other)
        assert not store.attempted(other)

    def test_an_open_proposal_is_enough(self, store: SkeletonStore) -> None:
        store.submit([skeleton(n) for n in range(3)])

        assert store.add_proposal(proposal()) is True

        assert due(store) == []
        assert store.add_proposal(proposal()) is False

    def test_a_rejected_format_stays_muted_until_its_day(self, store: SkeletonStore) -> None:
        store.submit([skeleton(n) for n in range(3)])
        made = proposal()
        store.attempted(self._claim(store))
        store.add_proposal(made)
        until = NOW + timedelta(days=30)

        assert store.reject(made.proposal_id, "الگو اشتباه است", muted_until=until, at=NOW)

        store.submit([skeleton(n) for n in range(3, 9)])
        assert due(store) == []
        assert due(store, until - timedelta(seconds=1)) == []
        assert due(store, until) == [CLUSTER]
        assert store.add_proposal(proposal()) is True

    def test_after_its_mute_a_format_needs_no_new_devices(self, store: SkeletonStore) -> None:
        """An admin who mutes for a day wants to see it again the day after."""
        store.submit([skeleton(n) for n in range(3)])
        made = proposal()
        store.attempted(self._claim(store))
        store.add_proposal(made)

        store.reject(made.proposal_id, "", muted_until=NOW + timedelta(days=1), at=NOW)

        assert due(store, NOW + timedelta(days=1)) == [CLUSTER]

    def test_rejecting_again_changes_nothing(self, store: SkeletonStore) -> None:
        store.submit([skeleton(n) for n in range(3)])
        made = proposal()
        store.add_proposal(made)
        until = NOW + timedelta(days=1)
        store.reject(made.proposal_id, "", muted_until=until, at=NOW)

        again = store.reject(made.proposal_id, "", muted_until=NOW + timedelta(days=300), at=NOW)

        assert again is True
        assert due(store, until) == [CLUSTER]

    def test_an_unknown_proposal_cannot_be_rejected(self, store: SkeletonStore) -> None:
        assert not store.reject(uuid.uuid4(), "", muted_until=NOW, at=NOW)

    def test_purge_drops_what_is_old(self, store: SkeletonStore) -> None:
        old = NOW - timedelta(days=91)
        store.submit([skeleton(1, at=old), skeleton(2, at=old), skeleton(3)])

        assert store.purge_before(NOW - timedelta(days=90)) == 2

        assert self._devices(store) == {who(3)}
        assert store.purge_before(NOW - timedelta(days=90)) == 0

    def test_purge_forgets_a_format_nobody_sends(self, store: SkeletonStore) -> None:
        old = NOW - timedelta(days=200)
        store.submit([skeleton(n, at=old) for n in range(3)])
        made = proposal(at=old)
        store.add_proposal(made)
        store.reject(made.proposal_id, "", muted_until=NOW - timedelta(days=170), at=old)

        store.purge_before(NOW - timedelta(days=90))

        assert not store.reject(made.proposal_id, "", muted_until=NOW, at=NOW)

    def test_purge_keeps_an_open_proposal_and_a_mute(self, store: SkeletonStore) -> None:
        old = NOW - timedelta(days=91)
        store.submit([skeleton(n, at=old) for n in range(3)])
        opened = proposal(at=old)
        store.add_proposal(opened)
        store.purge_before(NOW - timedelta(days=90))
        assert store.reject(opened.proposal_id, "", muted_until=NOW + timedelta(days=5), at=NOW)

        store.purge_before(NOW - timedelta(days=90))

        store.submit([skeleton(n) for n in range(3)])
        assert due(store) == []
        assert due(store, NOW + timedelta(days=5)) == [CLUSTER]

    def test_what_expired_meanwhile_cannot_be_settled(self, store: SkeletonStore) -> None:
        store.submit([skeleton(n, at=NOW - timedelta(days=91)) for n in range(3)])
        claim = self._claim(store)

        store.purge_before(NOW - timedelta(days=90))

        assert not store.attempted(claim)
