import os
from collections.abc import Iterator

import pytest
from hypothesis import settings

from smartfinance_ai.config import get_settings

# HYPOTHESIS_PROFILE=thorough for a deep run before merging normalization changes.
settings.register_profile("default", max_examples=100)
settings.register_profile("thorough", max_examples=5000, deadline=None)
settings.load_profile(os.environ.get("HYPOTHESIS_PROFILE", "default"))


@pytest.fixture(autouse=True)
def _fresh_settings() -> Iterator[None]:
    """Settings are cached per process; isolate tests that change the environment."""
    get_settings.cache_clear()
    yield
    get_settings.cache_clear()
