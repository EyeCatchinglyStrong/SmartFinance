#!/usr/bin/env python3
"""Static PII & secret scanner for fixtures and catalog files (INV-2, INV-8).

Usage:
    python3 scripts/catalog/scrub_check.py <path> [<path> ...]

Exits 0 if no unmasked PANs, IBANs, Iranian phone numbers, emails, or private
keys/seed phrases are detected; exits 1 otherwise. Never prints matched values.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

PERSIAN_TO_ASCII = str.maketrans("۰۱۲۳۴۵۶۷۸۹٠١٢٣٤٥٦٧٨٩", "01234567890123456789")

RULES: list[tuple[str, re.Pattern[str]]] = [
    ("unmasked_pan", re.compile(r"(?<!\d)(?:\d{4}[ -]?){3}\d{4}(?!\d)")),
    ("iran_iban", re.compile(r"\bIR\d{24}\b", re.IGNORECASE)),
    ("iran_phone", re.compile(r"(?<!\d)(?:\+98|0098|0)9\d{9}(?!\d)")),
    ("email", re.compile(r"\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}\b")),
    (
        "private_key_pem",
        re.compile(r"-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----"),
    ),
    (
        "crypto_secret_field",
        re.compile(
            r'"(?:private_key|seed_phrase|mnemonic)"\s*:\s*"[^"]+"',
            re.IGNORECASE,
        ),
    ),
]


def scan_text(text: str, source: str = "<input>") -> list[str]:
    """Return a list of violation descriptions (never echoing matched values)."""
    violations: list[str] = []
    for lineno, raw_line in enumerate(text.splitlines(), start=1):
        normalized = raw_line.translate(PERSIAN_TO_ASCII)
        for rule_name, pattern in RULES:
            if pattern.search(normalized):
                violations.append(f"{source}:{lineno}: {rule_name}")
    return violations


def scan_path(path: Path) -> list[str]:
    if path.is_dir():
        violations: list[str] = []
        for child in sorted(path.rglob("*")):
            if child.is_file():
                violations.extend(scan_path(child))
        return violations
    text = path.read_text(encoding="utf-8", errors="replace")
    return scan_text(text, str(path))


def main(argv: list[str]) -> int:
    if len(argv) < 2:
        print("usage: scrub_check.py <path> [<path> ...]", file=sys.stderr)
        return 2

    all_violations: list[str] = []
    for arg in argv[1:]:
        p = Path(arg)
        if not p.exists():
            print(f"error: path not found: {arg}", file=sys.stderr)
            return 2
        all_violations.extend(scan_path(p))

    if all_violations:
        for v in all_violations:
            print(f"FAIL: {v}", file=sys.stderr)
        return 1

    print(f"PASS: scrub_check found 0 PII/secret violations in {len(argv) - 1} target(s)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
