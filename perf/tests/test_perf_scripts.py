"""Unit tests for perf/ report builder, synthetic seed generator, and harness hygiene."""

from __future__ import annotations

import importlib.util
import json
import re
import tempfile
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[2]


def _load_module(name: str, rel_path: str):
    spec = importlib.util.spec_from_file_location(name, REPO_ROOT / rel_path)
    assert spec is not None and spec.loader is not None
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


build_mod = _load_module("perf_report_build", "perf/report/build.py")
seed_mod = _load_module("perf_k6_seed", "perf/k6/seed/seed.py")


class TestPerfReportBuild(unittest.TestCase):
    def test_flattens_real_k6_summary_export(self) -> None:
        baseline = {
            "metrics": {
                "http_req_duration": {
                    "type": "trend",
                    "values": {"avg": 50.0, "p(95)": 100.0, "p(99)": 200.0},
                },
                "http_req_failed": {
                    "type": "rate",
                    "values": {"rate": 0.0, "passes": 0},
                },
            }
        }
        candidate = {
            "metrics": {
                "http_req_duration": {
                    "type": "trend",
                    "values": {"avg": 25.0, "p(95)": 50.0, "p(99)": 150.0},
                },
                "http_req_failed": {
                    "type": "rate",
                    "values": {"rate": 0.0, "passes": 0},
                },
            }
        }
        md = build_mod.build_comparison_markdown("before", baseline, "after", candidate)
        self.assertIn("| `http_req_duration.p(95)` | 100.00 | 50.00 | -50.0% |", md)
        self.assertIn("| `http_req_duration.avg` | 50.00 | 25.00 | -50.0% |", md)
        # Zero baselines must not cause ZeroDivisionError and are omitted from delta rows.
        self.assertNotIn("http_req_failed.rate", md)

    def test_excludes_booleans_from_flat_metrics(self) -> None:
        md = build_mod.build_comparison_markdown(
            "a",
            {"p95_ms": 100.0, "ok": True},
            "b",
            {"p95_ms": 80.0, "ok": False},
        )
        self.assertIn("| `p95_ms` | 100.00 | 80.00 | -20.0% |", md)
        self.assertNotIn("`ok`", md)

    def test_cli_reads_json_files_and_rejects_missing_json_paths(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            tmp_path = Path(tmp)
            a_path = tmp_path / "base.json"
            b_path = tmp_path / "cand.json"
            out_path = tmp_path / "compare.md"

            a_path.write_text(json.dumps({"metrics": {"rps": {"values": {"rate": 200.0}}}}), encoding="utf-8")
            b_path.write_text(json.dumps({"metrics": {"rps": {"values": {"rate": 400.0}}}}), encoding="utf-8")

            build_mod.main(["--a", str(a_path), "--b", str(b_path), "--out", str(out_path)])
            rendered = out_path.read_text(encoding="utf-8")
            self.assertIn("| `rps.rate` | 200.00 | 400.00 | +100.0% |", rendered)

            with self.assertRaises(SystemExit) as ctx:
                build_mod.main(["--a", str(tmp_path / "missing.json"), "--b", str(b_path), "--out", str(out_path)])
            self.assertEqual(ctx.exception.code, 1)


class TestPerfSeed(unittest.TestCase):
    def test_deterministic_and_synthetic_only(self) -> None:
        first = seed_mod.generate_seed_manifest(num_devices=10, num_users=5, num_spaces=3)
        second = seed_mod.generate_seed_manifest(num_devices=10, num_users=5, num_spaces=3)
        self.assertEqual(first, second)
        self.assertTrue(first["synthetic_only"])
        self.assertEqual(first["devices_count"], 10)
        self.assertEqual(first["users_count"], 5)
        self.assertEqual(first["spaces_count"], 3)
        self.assertEqual(len(first["devices_sample"]), 5)
        self.assertEqual(len(first["users_sample"]), 5)
        self.assertEqual(len(first["spaces_sample"]), 3)


class TestPerfHarnessHygiene(unittest.TestCase):
    def test_compose_perf_dockerfile_exists(self) -> None:
        compose = (REPO_ROOT / "perf/env/compose.perf.yaml").read_text(encoding="utf-8")
        match = re.search(r"dockerfile:\s*(\S+)", compose)
        self.assertIsNotNone(match, "Expected a dockerfile entry in compose.perf.yaml")
        assert match is not None
        dockerfile_path = REPO_ROOT / match.group(1)
        self.assertTrue(dockerfile_path.is_file(), f"Missing Dockerfile referenced in compose.perf.yaml: {dockerfile_path}")

    def test_sync_load_uses_vu_scoped_record_ids(self) -> None:
        sync_js = (REPO_ROOT / "perf/k6/scenarios/sync_load.js").read_text(encoding="utf-8")
        self.assertIn("buildBatch(__ITER, __VU)", sync_js)
        self.assertNotIn("& 0xffffffffffff", sync_js)


if __name__ == "__main__":
    unittest.main()
