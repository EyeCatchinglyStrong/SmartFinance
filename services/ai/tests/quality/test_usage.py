import pytest

from smartfinance_ai.pipeline.call_log import InMemoryCallLogStore
from tests.quality.usage_contract import UsageContract


class TestInMemory(UsageContract):
    @pytest.fixture
    def log(self) -> InMemoryCallLogStore:
        return InMemoryCallLogStore()
