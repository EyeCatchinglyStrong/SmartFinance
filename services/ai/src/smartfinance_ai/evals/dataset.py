"""Labeled eval datasets (JSON Lines)."""

import json
from dataclasses import dataclass
from pathlib import Path

from smartfinance_ai.knowledge import Taxonomy
from smartfinance_ai.pipeline import Direction, Item, TransactionType


class DatasetError(ValueError):
    pass


@dataclass(frozen=True, slots=True)
class EvalCase:
    item: Item
    expected: str
    tags: tuple[str, ...] = ()


def load_dataset(path: Path, taxonomy: Taxonomy) -> list[EvalCase]:
    """Parse and validate a dataset. Every label must be a live taxonomy id."""
    cases: list[EvalCase] = []
    seen: set[str] = set()
    for line_no, line in enumerate(path.read_text(encoding="utf-8").splitlines(), start=1):
        if not line.strip():
            continue
        where = f"{path.name}:{line_no}"
        try:
            row = json.loads(line)
            case = EvalCase(
                item=Item(
                    item_id=str(row["id"]),
                    merchant_text=str(row["merchant_text"]),
                    direction=Direction(row.get("direction", "unspecified")),
                    transaction_type=TransactionType(row.get("transaction_type", "unspecified")),
                    amount_bucket=row.get("amount_bucket"),
                ),
                expected=str(row["expected"]),
                tags=tuple(row.get("tags", ())),
            )
        except (json.JSONDecodeError, KeyError, ValueError) as exc:
            raise DatasetError(f"{where}: {exc}") from exc
        if case.item.item_id in seen:
            raise DatasetError(f"{where}: duplicate id {case.item.item_id!r}")
        if case.expected not in taxonomy:
            raise DatasetError(f"{where}: unknown label {case.expected!r}")
        seen.add(case.item.item_id)
        cases.append(case)
    if not cases:
        raise DatasetError(f"{path.name}: empty dataset")
    return cases
