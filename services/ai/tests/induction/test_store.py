import pytest

from smartfinance_ai.induction.store import InMemorySkeletonStore, SkeletonStore
from tests.induction.store_contract import StoreContract


class TestInMemoryStore(StoreContract):
    @pytest.fixture
    def store(self) -> SkeletonStore:
        return InMemorySkeletonStore()
