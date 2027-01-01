"""The stand-in for the device does what the shared vectors say the device does."""

import json
from pathlib import Path

import pytest

from tests.induction.device import device_skeleton

VECTORS = json.loads(
    (Path(__file__).parents[4] / "testdata" / "skeleton-vectors.json").read_text("utf-8")
)["vectors"]


@pytest.mark.parametrize("vector", VECTORS, ids=lambda v: v["id"])
def test_port_matches_the_shared_vectors(vector: dict[str, str]) -> None:
    expected = None if vector["expected"] == "drop" else vector["expected"]

    assert device_skeleton(vector["input"]) == expected
