"""Tests for scripts/catalog/scrub_check.py (INV-2, INV-8)."""

from __future__ import annotations

from pathlib import Path

from scripts.catalog.scrub_check import main, scan_text


def test_clean_arash_fixture_passes() -> None:
    fixture = Path(__file__).resolve().parents[2] / "testdata" / "demo-persona-arash.json"
    assert main(["scrub_check.py", str(fixture)]) == 0


def test_detects_unmasked_pan_ascii_and_persian() -> None:
    assert any("unmasked_pan" in v for v in scan_text("card: 6037-9912-3456-7890"))
    assert any("unmasked_pan" in v for v in scan_text("کارت ۶۰۳۷۹۹۱۲۳۴۵۶۷۸۹۰"))
    assert scan_text("masked: •••• ۴۵۶۷") == []


def test_detects_iban_phone_and_private_key() -> None:
    assert any("iran_iban" in v for v in scan_text("IR123456789012345678901234"))
    assert any("iran_phone" in v for v in scan_text("phone: 09123456789"))
    assert any("iran_phone" in v for v in scan_text("phone: +989123456789"))
    assert any(
        "crypto_secret_field" in v
        for v in scan_text('{"seed_phrase": "word1 word2 word3"}')
    )
