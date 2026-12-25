"""Voice labelling on loose Persian phrases (feature 022).

The question is not "did it hear the words" — that is speech recognition — but "did it
pick the transaction the user meant". Cases are transcripts, including ones with the
recognition mistakes the gateway actually makes on brand names ("اسام" for "اسنپ"), run
against one synthetic ledger. Nothing here is a real transaction.

A case passes when the top proposal is the expected row. Cases that expect ``none``
(nothing in the ledger fits, or the phrase is not about labelling) pass when nothing is
proposed: a run reporting only accuracy would hide those.
"""

import json
from collections.abc import Sequence
from dataclasses import asdict, dataclass
from datetime import UTC, datetime, timedelta
from pathlib import Path
from typing import Any

from smartfinance_ai.voice.resolver import VoiceLabelResolver
from smartfinance_ai.voice.types import Candidate, Direction, LabelSource, VoiceOutcome

NONE = "none"


@dataclass(frozen=True, slots=True)
class VoiceCase:
    id: str
    said: str
    expect: str
    tag: str = "terse"
    split: str = "holdout"


@dataclass(frozen=True, slots=True)
class VoiceReport:
    n: int
    picked_right_row: float
    right_row_in_proposals: float
    refused_when_nothing_fits: float
    wrong_row_rate: float
    by_tag: dict[str, float]
    misses: tuple[str, ...]

    def to_dict(self) -> dict[str, Any]:
        return asdict(self)

    def to_markdown(self) -> str:
        lines = [
            "| metric | value |",
            "|---|---|",
            f"| right row chosen first | {self.picked_right_row:.1%} |",
            f"| right row proposed at all | {self.right_row_in_proposals:.1%} |",
            f"| refused when nothing fits | {self.refused_when_nothing_fits:.1%} |",
            f"| wrong row proposed | {self.wrong_row_rate:.1%} |",
            "",
            "| phrasing | right row first |",
            "|---|---|",
        ]
        lines += [f"| {tag} | {rate:.1%} |" for tag, rate in sorted(self.by_tag.items())]
        lines.append(f"\ncases: {self.n}")
        return "\n".join(lines)


def load_voice_cases(path: Path) -> list[VoiceCase]:
    cases: list[VoiceCase] = []
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.strip():
            row = json.loads(line)
            cases.append(
                VoiceCase(
                    row["id"],
                    row["said"],
                    row.get("expect") or NONE,
                    row.get("tag", "terse"),
                    row.get("split", "holdout"),
                )
            )
    return cases


def load_voice_ledger(path: Path) -> tuple[list[Candidate], datetime]:
    """The synthetic ledger every case runs against, and the clock it is relative to."""
    raw = json.loads(path.read_text(encoding="utf-8"))
    now = datetime.now(tz=UTC)
    rows = [
        Candidate(
            row_id=row["row_id"],
            amount_minor=int(row["amount_minor"]),
            occurred_at=now - timedelta(days=float(row["days_ago"])),
            merchant_display=row.get("merchant", ""),
            category_id=row.get("category_id", ""),
            direction=Direction(row.get("direction", "debit")),
            label_source=LabelSource(row.get("labelled_by", "none")),
            note=row.get("note", ""),
        )
        for row in raw["rows"]
    ]
    return rows, now


def _rate(hits: int, total: int) -> float:
    return hits / total if total else 0.0


async def evaluate_voice(
    resolver: VoiceLabelResolver,
    cases: Sequence[VoiceCase],
    candidates: Sequence[Candidate],
    now: datetime,
) -> VoiceReport:
    chosen: dict[str, str] = {}
    proposed: dict[str, list[str]] = {}
    for case in cases:
        result = await resolver.resolve(candidates=candidates, now=now, transcript=case.said)
        rows = [p.row_id for p in result.proposals]
        if result.outcome in (VoiceOutcome.NOT_FOUND, VoiceOutcome.NOT_UNDERSTOOD):
            rows = []
        proposed[case.id] = rows
        chosen[case.id] = rows[0] if rows else NONE

    wanted = [c for c in cases if c.expect != NONE]
    refusals = [c for c in cases if c.expect == NONE]
    tags = {c.tag for c in cases}
    return VoiceReport(
        n=len(cases),
        picked_right_row=_rate(sum(chosen[c.id] == c.expect for c in wanted), len(wanted)),
        right_row_in_proposals=_rate(sum(c.expect in proposed[c.id] for c in wanted), len(wanted)),
        refused_when_nothing_fits=_rate(sum(not proposed[c.id] for c in refusals), len(refusals)),
        wrong_row_rate=_rate(
            sum(bool(proposed[c.id]) and chosen[c.id] != c.expect for c in cases), len(cases)
        ),
        by_tag={
            tag: _rate(
                sum(chosen[c.id] == c.expect for c in cases if c.tag == tag),
                sum(1 for c in cases if c.tag == tag),
            )
            for tag in tags
        },
        misses=tuple(c.id for c in cases if chosen[c.id] != c.expect),
    )
