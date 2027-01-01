"""Reads the red-team list. The unit tests and the storage test go through the same strings."""

import re
from pathlib import Path
from typing import NamedTuple

from smartfinance_ai.privacy import PiiKind

_ESCAPE = re.compile(r"\\u([0-9A-F]{4})|\\U([0-9A-F]{8})")


class RedTeamCase(NamedTuple):
    kind: PiiKind
    text: str


def red_team() -> list[RedTeamCase]:
    source = Path(__file__).parents[1] / "data" / "pii_redteam.txt"
    cases = []
    for line in source.read_text(encoding="utf-8").splitlines():
        if line and not line.startswith("#"):
            kind, _, text = line.partition(" | ")
            text = _ESCAPE.sub(lambda m: chr(int(m[1] or m[2], 16)), text)
            cases.append(RedTeamCase(PiiKind(kind), text))
    return cases
