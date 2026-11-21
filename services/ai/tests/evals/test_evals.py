import json
from pathlib import Path

import pytest

from smartfinance_ai.config import Settings
from smartfinance_ai.evals import EvalCase, Gates, compute_report, load_dataset, run_eval
from smartfinance_ai.evals.dataset import DatasetError
from smartfinance_ai.knowledge import load_taxonomy
from smartfinance_ai.normalization import MerchantKey
from smartfinance_ai.pipeline import Decision, Item, Level, Prediction
from smartfinance_ai.retrieval import MULTILINGUAL_E5_SMALL, missing_files
from smartfinance_ai.server.app import build_components

TAXONOMY = load_taxonomy(1)
GOLDEN = Path(__file__).parents[2] / "evals" / "datasets" / "golden_v1.jsonl"
OFFLINE_GATES = Path(__file__).parents[2] / "evals" / "gates.offline.json"


def _case(item_id: str, expected: str, *tags: str) -> EvalCase:
    return EvalCase(Item(item_id, "x"), expected, tags)


def _pred(item_id: str, category: str, decision: Decision, level: Level) -> Prediction:
    return Prediction(item_id, MerchantKey("x"), decision, level, category_id=category)


def test_golden_dataset_is_valid() -> None:
    cases = load_dataset(GOLDEN, TAXONOMY)

    assert len(cases) >= 50
    assert {"seed", "unseen", "direction"} <= {t for c in cases for t in c.tags}


@pytest.mark.parametrize(
    ("line", "message"),
    [
        ('{"id": "a", "merchant_text": "x", "expected": "food.nope"}', "unknown label"),
        ('{"id": "a", "merchant_text": "x"}', "expected"),
        ('{"id": "a", "merchant_text": "x", "expected": "other", "direction": "up"}', "up"),
        ("not json", "line 1|Expecting"),
    ],
)
def test_rejects_bad_rows(tmp_path: Path, line: str, message: str) -> None:
    path = tmp_path / "d.jsonl"
    path.write_text(line + "\n", encoding="utf-8")

    with pytest.raises(DatasetError, match=message):
        load_dataset(path, TAXONOMY)


def test_rejects_duplicate_ids(tmp_path: Path) -> None:
    row = json.dumps({"id": "a", "merchant_text": "x", "expected": "other"})
    path = tmp_path / "d.jsonl"
    path.write_text(f"{row}\n{row}\n", encoding="utf-8")

    with pytest.raises(DatasetError, match="duplicate"):
        load_dataset(path, TAXONOMY)


def test_metrics_definitions() -> None:
    cases = [
        _case("1", "food.cafe", "seed"),
        _case("2", "food.cafe", "seed"),
        _case("3", "food.cafe", "unseen"),
        _case("4", "food.cafe", "unseen"),
    ]
    predictions = [
        _pred("1", "food.cafe", Decision.AUTO_ACCEPT, Level.DICTIONARY),  # right, auto
        _pred("2", "food.restaurant", Decision.AUTO_ACCEPT, Level.LLM),  # wrong, auto
        _pred("3", "food.cafe", Decision.SUGGEST, Level.LLM),  # right, one tap
        _pred("4", "", Decision.UNCATEGORIZED, Level.NONE),
    ]

    report = compute_report(cases, predictions)

    assert report.accuracy == 0.5
    assert report.auto_rate == 0.5
    assert report.auto_precision == 0.5
    assert report.llm_share == 0.5
    assert report.uncategorized_rate == 0.25
    assert report.accuracy_by_tag == {"seed": 0.5, "unseen": 0.5}
    assert [m.id for m in report.misses] == ["2", "4"]
    assert "| accuracy (no correction) | 50.0% |" in report.to_markdown()


def test_gates_report_each_failure() -> None:
    report = compute_report(
        [_case("1", "food.cafe")], [_pred("1", "food.bar", Decision.AUTO_ACCEPT, Level.LLM)]
    )

    failures = Gates(min_accuracy=0.9, max_llm_share=0.1).failures(report)

    assert len(failures) == 3  # accuracy, auto_precision, llm_share
    assert Gates(min_auto_precision=0.0).failures(report) == []


async def test_offline_cascade_meets_regression_gates() -> None:
    """The same check CI runs with `make eval`. The gates assume the retrieval level."""
    settings = Settings(_env_file=None)
    if missing_files(MULTILINGUAL_E5_SMALL, settings.embedding_model_dir):
        pytest.skip("embedding model not downloaded (make model)")
    cascade = build_components(settings).cascade

    report = await run_eval(cascade, load_dataset(GOLDEN, cascade.taxonomy))

    gates = Gates(**json.loads(OFFLINE_GATES.read_text()))
    assert gates.failures(report) == []
