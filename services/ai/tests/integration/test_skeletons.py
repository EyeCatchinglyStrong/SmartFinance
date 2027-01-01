"""Skeletons, clusters, and proposals on a real Postgres (018 T007)."""

import threading
from collections.abc import Sequence
from concurrent.futures import ThreadPoolExecutor
from dataclasses import replace
from datetime import timedelta
from typing import ClassVar

import psycopg
import pytest

from smartfinance_ai.induction.propose import LEASE, TemplateProposer
from smartfinance_ai.induction.store import SkeletonStore
from smartfinance_ai.llm import LlmGateway, ScriptedProvider, TokenBudget
from smartfinance_ai.storage import Database, Storage
from smartfinance_ai.storage.postgres import PostgresOutbox
from smartfinance_ai.workers.events import CloudEvent
from tests.induction.store_contract import (
    CLUSTER,
    NOW,
    StoreContract,
    due,
    proposal,
    skeleton,
    who,
)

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
        assert len(due(storage.skeletons, k=8)) == 4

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

    def test_workers_that_claim_at_the_same_moment_share_the_work(self, storage: Storage) -> None:
        for word in ("از", "به", "در", "با"):
            storage.skeletons.submit([skeleton(n, shape=f"{word} <AMOUNT>") for n in range(3)])
        start = threading.Barrier(8)
        until = NOW + timedelta(minutes=10)

        def work(_: int) -> list[str]:
            start.wait(timeout=10)
            claims = [storage.skeletons.claim(3, now=NOW, until=until) for _ in range(20)]
            return [claim.cluster_id for claim in claims if claim]

        with ThreadPoolExecutor(8) as pool:
            claimed = [one for some in pool.map(work, range(8), timeout=30) for one in some]

        assert len(claimed) == len(set(claimed)) == 4

    def test_one_open_proposal_when_two_workers_propose(self, storage: Storage) -> None:
        storage.skeletons.submit([skeleton(n) for n in range(3)])
        start = threading.Barrier(4)

        def propose(_: int) -> bool:
            start.wait(timeout=10)
            return storage.skeletons.add_proposal(proposal())

        with ThreadPoolExecutor(4) as pool:
            assert sorted(pool.map(propose, range(4), timeout=30)) == [False, False, False, True]


class TestProposer:
    """One transaction: what it writes is there together or not at all (INV-6, ADR-0007)."""

    ANSWER: ClassVar = {"is_transaction": True, "type": "other", "direction": "debit"}

    def _proposer(self, storage: Storage, outbox: PostgresOutbox) -> TemplateProposer:
        gateway = LlmGateway([ScriptedProvider([self.ANSWER] * 2)], TokenBudget(10_000_000))
        transaction = storage.database.transaction
        return TemplateProposer(storage.skeletons, outbox, gateway, k=3, transaction=transaction)

    def _written(self, storage: Storage) -> tuple[int, int, int]:
        """Proposals, events, and the devices there were when the format was tried."""
        with storage.database.connection() as conn:
            row = conn.execute(
                """SELECT (SELECT count(*) FROM ai.template_proposals_ai),
                          (SELECT count(*) FROM ai.outbox_events),
                          (SELECT attempted_devices FROM ai.skeleton_clusters)"""
            ).fetchone()
        assert row is not None
        return row[0], row[1], row[2]

    async def test_all_of_it(self, storage: Storage) -> None:
        storage.skeletons.submit([skeleton(n) for n in range(4)])

        assert await self._proposer(storage, storage.outbox).run_once(NOW) == 1

        assert self._written(storage) == (1, 1, 4)
        assert due(storage.skeletons, NOW + timedelta(days=60)) == []

    async def test_none_of_it(self, storage: Storage) -> None:
        class Broken(PostgresOutbox):
            def add(self, events: Sequence[CloudEvent]) -> None:
                super().add(events)
                raise ConnectionError("gone")

        storage.skeletons.submit([skeleton(n) for n in range(4)])

        with pytest.raises(ConnectionError):
            await self._proposer(storage, Broken(storage.database)).run_once(NOW)

        assert self._written(storage) == (0, 0, 0)
        assert await self._proposer(storage, storage.outbox).run_once(NOW + LEASE) == 1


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
