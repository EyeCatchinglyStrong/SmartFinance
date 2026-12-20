#!/usr/bin/env python3
"""Static PII & secret scanner for fixtures and catalog files (006/T002, INV-2, INV-8, FR-040).

Usage:
    python3 scripts/catalog/scrub_check.py <path> [<path> ...]

Exits 0 if no Luhn-valid unmasked PANs, IBANs, Iranian phone numbers, emails,
unlisted person names, or private keys/seed phrases are detected; exits 1 otherwise.
Never prints matched values.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

PERSIAN_TO_ASCII = str.maketrans("۰۱۲۳۴۵۶۷۸۹٠١٢٣٤٥٦٧٨٩", "01234567890123456789")
ARABIC_TO_PERSIAN = str.maketrans({"ي": "ی", "ك": "ک", "ة": "ه", "\u200c": " "})

DEFAULT_SYNTHETIC_NAMES_PATH = (
    Path(__file__).resolve().parents[2] / "catalog" / "templates" / "synthetic-names.txt"
)

PAN_PATTERN = re.compile(r"(?<![\d-])(?:\d{4}[ -]?){3}\d{4}(?![\d-])")

RULES: list[tuple[str, re.Pattern[str]]] = [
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

NAME_PATTERNS: list[re.Pattern[str]] = [
    re.compile(r"(?P<name>[\u0600-\u06FF]+(?:\s+[\u0600-\u06FF]+)?)\s+عزیز"),
    re.compile(
        r"(?:به نام|بنام|از طرف|آقای|خانم)\s+(?P<name>[\u0600-\u06FF]+(?:\s+[\u0600-\u06FF]+)?)"
    ),
]


def _normalize_persian(text: str) -> str:
    return " ".join(text.translate(ARABIC_TO_PERSIAN).split())


def is_luhn_valid(digits: str) -> bool:
    """Return True if a 16-digit ASCII string passes the Luhn checksum."""
    if len(digits) != 16 or not digits.isdigit():
        return False
    total = 0
    for idx, ch in enumerate(reversed(digits)):
        d = ord(ch) - 48
        if idx % 2 == 1:
            d *= 2
            if d > 9:
                d -= 9
        total += d
    return total % 10 == 0


def load_synthetic_names(path: Path | None = None) -> set[str]:
    """Load allowed synthetic person names (one per line, # comments ignored)."""
    target = path if path is not None else DEFAULT_SYNTHETIC_NAMES_PATH
    if not target.exists():
        return set()
    names: set[str] = set()
    for raw_line in target.read_text(encoding="utf-8").splitlines():
        line = raw_line.strip()
        if not line or line.startswith("#"):
            continue
        names.add(_normalize_persian(line))
    return names


def scan_text(
    text: str,
    source: str = "<input>",
    allowed_names: set[str] | None = None,
) -> list[str]:
    """Return a list of violation descriptions (never echoing matched values)."""
    names = allowed_names if allowed_names is not None else load_synthetic_names()
    violations: list[str] = []
    for lineno, raw_line in enumerate(text.splitlines(), start=1):
        normalized = raw_line.translate(PERSIAN_TO_ASCII)
        for match in PAN_PATTERN.finditer(normalized):
            digits = match.group(0).replace(" ", "").replace("-", "")
            if is_luhn_valid(digits):
                violations.append(f"{source}:{lineno}: unmasked_pan")
                break
        for rule_name, pattern in RULES:
            if pattern.search(normalized):
                violations.append(f"{source}:{lineno}: {rule_name}")
        norm_fa = _normalize_persian(raw_line)
        for pattern in NAME_PATTERNS:
            for match in pattern.finditer(norm_fa):
                candidate = _normalize_persian(match.group("name"))
                if candidate and candidate not in names:
                    first_token = candidate.split()[0]
                    if first_token not in names:
                        violations.append(f"{source}:{lineno}: unlisted_person_name")
                        break
    return violations


def scan_path(path: Path, allowed_names: set[str] | None = None) -> list[str]:
    names = allowed_names if allowed_names is not None else load_synthetic_names()
    if path.is_dir():
        violations: list[str] = []
        for child in sorted(path.rglob("*")):
            if child.is_file():
                violations.extend(scan_path(child, allowed_names=names))
        return violations
    if path.name == "synthetic-names.txt":
        return []
    text = path.read_text(encoding="utf-8", errors="replace")
    return scan_text(text, str(path), allowed_names=names)


def main(argv: list[str]) -> int:
    if len(argv) < 2:
        print("usage: scrub_check.py <path> [<path> ...]", file=sys.stderr)
        return 2

    allowed_names = load_synthetic_names()
    all_violations: list[str] = []
    for arg in argv[1:]:
        p = Path(arg)
        if not p.exists():
            print(f"error: path not found: {arg}", file=sys.stderr)
            return 2
        all_violations.extend(scan_path(p, allowed_names=allowed_names))

    if all_violations:
        for v in all_violations:
            print(f"FAIL: {v}", file=sys.stderr)
        return 1

    print(f"PASS: scrub_check found 0 PII/secret violations in {len(argv) - 1} target(s)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
