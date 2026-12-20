"""Tests for scripts/catalog/scrub_check.py (006/T002, INV-2, INV-8, FR-040)."""

from __future__ import annotations

from pathlib import Path

from scripts.catalog.scrub_check import is_luhn_valid, main, scan_text

REPO_ROOT = Path(__file__).resolve().parents[2]


def test_clean_arash_fixture_passes() -> None:
    fixture = REPO_ROOT / "testdata" / "demo-persona-arash.json"
    assert main(["scrub_check.py", str(fixture)]) == 0


def test_catalog_templates_pass() -> None:
    templates = REPO_ROOT / "catalog" / "templates"
    assert main(["scrub_check.py", str(templates)]) == 0


def test_luhn_validation_and_pan_detection() -> None:
    assert is_luhn_valid("6037991234567893")
    assert not is_luhn_valid("6037991234567890")
    assert any("unmasked_pan" in v for v in scan_text("card: 6037-9912-3456-7893"))
    assert any("unmasked_pan" in v for v in scan_text("کارت ۶۰۳۷۹۹۱۲۳۴۵۶۷۸۹۳"))
    assert scan_text("not-luhn: 6037-9912-3456-7890") == []
    assert scan_text("timestamp-like: 1734567890123456") == []
    assert scan_text("masked: •••• ۴۵۶۷") == []


def test_detects_iban_phone_and_private_key() -> None:
    assert any("iran_iban" in v for v in scan_text("IR123456789012345678901234"))
    assert any("iran_phone" in v for v in scan_text("phone: 09123456789"))
    assert any("iran_phone" in v for v in scan_text("phone: +989123456789"))
    assert any("iran_phone" in v for v in scan_text("تلفن: ۰۹۱۲۳۴۵۶۷۸۹"))
    assert any(
        "private_key_pem" in v
        for v in scan_text("-----BEGIN EC PRIVATE KEY-----")
    )
    assert any(
        "crypto_secret_field" in v
        for v in scan_text('{"seed_phrase": "word1 word2 word3"}')
    )


def test_synthetic_name_allowlist() -> None:
    assert scan_text("آرش عزیز، مبلغ ۱۰۰ ریال") == []
    assert scan_text("به نام سارا محمدی") == []

    violations = scan_text("به نام کامبیز نادری")
    assert any("unlisted_person_name" in v for v in violations)
    assert all("کامبیز" not in v and "نادری" not in v for v in violations)

    violations_dear = scan_text("فرهاد عزیز، مبلغ ۲۰۰ ریال")
    assert any("unlisted_person_name" in v for v in violations_dear)
    assert all("فرهاد" not in v for v in violations_dear)
