"""Skeletons, clusters, and proposals on a real Postgres (018 T007)."""

import threading
from concurrent.futures import ThreadPoolExecutor
from dataclasses import replace
from datetime import timedelta

import psycopg
import pytest

from smartfinance_ai.induction.store import SkeletonStore
from smartfinance_ai.storage import Database, Storage
from tests.induction.store_contract import CLUSTER, NOW, StoreContract, proposal, skeleton, who

pytestmark = pytest.mark.integration


class TestPostgresStore(StoreContract):
    @pytest.fixture
    def store(self, storage: Storage) -> SkeletonStore:
        return storage.skeletons

    def test_devices_that_send_at_the_same_moment_all_count(self, storage: Storage) -> None:
        shapes = [f"برداشت <AMOUNT> {word}" for word in ("از", "به", "در", "با")]
        start = threading.Barrier(8)

        def submit(device: int) -> int:
            ordered = shapes if device % 2 else shapes[::-1]
            start.wait(timeout=10)
            return storage.skeletons.submit([skeleton(device, shape=s) for s in ordered])

        with ThreadPoolExecutor(8) as pool:
            new = list(pool.map(submit, range(8), timeout=30))

        assert new == [4] * 8
        assert len(storage.skeletons.ready(8, NOW)) == 4

    def test_a_purge_and_a_submission_do_not_lose_a_skeleton(self, storage: Storage) -> None:
        """Purging drops empty clusters while devices put skeletons into the same ones."""
        old = NOW - timedelta(days=91)
        cutoff = NOW - timedelta(days=90)
        stop = threading.Event()

        def purge() -> None:
            while not stop.is_set():
                storage.skeletons.purge_before(cutoff)

        with ThreadPoolExecutor(1) as pool:
            purging = pool.submit(purge)
            try:
                for device in range(300):
                    assert storage.skeletons.submit([skeleton(device, at=old)]) == 1
                storage.skeletons.submit([skeleton(1)])
            finally:
                stop.set()
            purging.result(timeout=30)

        assert who(1) in {m.contributor for m in storage.skeletons.members(CLUSTER)}

    def test_one_open_proposal_when_two_workers_propose(self, storage: Storage) -> None:
        storage.skeletons.submit([skeleton(n) for n in range(3)])
        start = threading.Barrier(4)

        def propose(_: int) -> bool:
            start.wait(timeout=10)
            return storage.skeletons.add_proposal(proposal())

        with ThreadPoolExecutor(4) as pool:
            assert sorted(pool.map(propose, range(4), timeout=30)) == [False, False, False, True]


class TestTables:
    """The database holds the line when the code in front of it does not (SC-003)."""

    @pytest.mark.parametrize("digit", ["5", "۵", "٥"])
    def test_no_digit_can_be_stored(self, storage: Storage, digit: str) -> None:
        with pytest.raises(psycopg.errors.CheckViolation):
            storage.skeletons.submit([skeleton(1, f"برداشت {digit} ریال")])

    @pytest.mark.parametrize("contributor", ["", "device-17", "A" * 64, "ab" * 15, "0" * 33])
    def test_a_contributor_is_an_hmac(self, storage: Storage, contributor: str) -> None:
        with pytest.raises(psycopg.errors.CheckViolation):
            storage.skeletons.submit([replace(skeleton(1), contributor=contributor)])

    def test_the_tables_nobody_wrote_are_gone(self, database: Database) -> None:
        with database.connection() as conn:
            tables = {
                row[0]
                for row in conn.execute(
                    "SELECT table_name FROM information_schema.tables WHERE table_schema = 'ai'"
                )
            }

        assert {"skeleton_clusters", "template_skeletons", "template_proposals_ai"} <= tables
        assert not {"skeleton_samples", "induction_attempts"} & tables
