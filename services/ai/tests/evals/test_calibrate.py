from collections.abc import Mapping, Sequence

import pytest

from smartfinance_ai.evals import EvalCase, fit_levels
from smartfinance_ai.knowledge import load_taxonomy
from smartfinance_ai.pipeline import Candidate, Cascade, Item, Level, PreparedItem, Thresholds
from smartfinance_ai.pipeline.calibration import CalibrationError

TAXONOMY = load_taxonomy(1)


class Scored:
    """Right about items with an even id, at a raw score that says so."""

    level = Level.LLM

    async def classify(self, items: Sequence[PreparedItem]) -> Mapping[str, Candidate]:
        answers: dict[str, Candidate] = {}
        for item in items:
            right = int(item.item_id) % 2 == 0
            answers[item.item_id] = Candidate(
                "food.cafe" if right else "food.restaurant",
                0.5,
                Level.LLM,
                raw_score=0.9 if right else 0.2,
            )
        return answers


class Unscored:
    level = Level.DICTIONARY

    async def classify(self, items: Sequence[PreparedItem]) -> Mapping[str, Candidate]:
        return {item.item_id: Candidate("food.cafe", 0.97, Level.DICTIONARY) for item in items}


def _cases(count: int) -> list[EvalCase]:
    return [EvalCase(Item(str(n), f"مغازه {n}"), "food.cafe") for n in range(count)]


def _cascade() -> Cascade:
    return Cascade([Unscored(), Scored()], TAXONOMY, Thresholds(0.9, 0.5))


async def test_fits_each_level_that_reports_raw_scores() -> None:
    fitted = await fit_levels(_cascade(), _cases(120), batch_size=50)

    assert set(fitted) == {Level.LLM}
    assert fitted[Level.LLM](0.2) < 0.1
    assert fitted[Level.LLM](0.9) > 0.9


async def test_refuses_to_fit_on_too_few_samples() -> None:
    with pytest.raises(CalibrationError, match="need 30 samples"):
        await fit_levels(_cascade(), _cases(10))
