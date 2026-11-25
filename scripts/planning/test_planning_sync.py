import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import github_issues_sync as gis  # noqa: E402


def test_classify_type_label():
    assert gis.classify_type_label({"domain": "back", "us": "1", "phase": "Phase 3: US1", "desc": "implement create.go"}) == "type:feature"
    assert gis.classify_type_label({"domain": "devops", "us": None, "phase": "Phase 1: Setup", "desc": "CI check"}) == "type:chore"
    assert gis.classify_type_label({"domain": "back", "us": None, "phase": "Phase 6: Polish", "desc": "update docs"}) == "type:chore"


def test_load_estimates_from_next_tasks():
    repo_root = Path(__file__).resolve().parents[2]
    est = gis.load_estimates(str(repo_root))
    assert ("013", "T009") in est
    row = est[("013", "T009")]
    assert row["size"]
    assert row["careful_h"]


def test_make_body_includes_estimate():
    repo_root = Path(__file__).resolve().parents[2]
    est = gis.load_estimates(str(repo_root))
    feat = {"num": "013", "name": "013-shared-spaces", "title": "Shared Spaces"}
    task = {
        "id": "T009",
        "parallel": False,
        "us": None,
        "domain": "back",
        "desc": "implement domain entities",
        "phase": "Phase 2: Foundational",
        "priority": "P1",
    }
    body = gis.make_body(feat, task, {}, est)
    assert "**Estimate**:" in body
