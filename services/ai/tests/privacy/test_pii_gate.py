"""The second PII gate (007 T006): block what the scrubbers before it should have removed.

``testdata/scrubber-vectors.json`` is what the device and core-api are tested against, so it
defines both halves of the gate's job: what they mask must never pass here in the clear, and
what they send on, masks included, must pass.
"""

import json
import logging
import time
import unicodedata
from pathlib import Path
from typing import Any

import pytest
from hypothesis import given
from hypothesis import strategies as st
from prometheus_client import REGISTRY

from smartfinance_ai.evals.dataset import load_dataset
from smartfinance_ai.knowledge import load_taxonomy
from smartfinance_ai.privacy import (
    PersonalDataError,
    PiiKind,
    Stage,
    holds_a_mask,
    pii_gate,
    redact,
    strip_placeholders,
)
from smartfinance_ai.privacy.pii import luhn_valid
from tests.privacy.redteam import RedTeamCase, red_team

AI = Path(__file__).parents[2]
TESTDATA = AI.parents[1] / "testdata"
DATA = AI / "src/smartfinance_ai/knowledge/data"
SYNONYMS = AI / "src/smartfinance_ai/catalog/synonyms_v1.json"

SCRUBBER = json.loads((TESTDATA / "scrubber-vectors.json").read_text("utf-8"))
LOG_MASKING = json.loads((TESTDATA / "pii-redaction-vectors.json").read_text("utf-8"))
VECTORS: list[dict[str, Any]] = SCRUBBER["cases"] + LOG_MASKING["cases"]
MASK = SCRUBBER["mask"]

RED_TEAM = red_team()

# Vectors the scrubbers leave alone and the gate does not. The first group holds numbers of
# ten digits and more that are no card or IBAN: nothing here needs them, and an account
# number looks the same. In the second the scrubber was not told which words introduce a
# name, or whose name it is.
STRICTER_THAN_THE_SCRUBBERS = {
    "card-luhn-invalid-kept",
    "card-15-digits-kept",
    "card-17-digits-kept",
    "iban-too-short-kept",
    "card-luhn-invalid-unchanged",
    "card-luhn-invalid-spaced-unchanged",
    "benign-ten-digit",
    "benign-twelve-digit",
} | {"name-marker-not-configured-kept", "name-counterparty-empty-kept"}


def _hits(stage: Stage, kind: PiiKind) -> float:
    return REGISTRY.get_sample_value("pii_gate_hits_total", {"stage": stage, "kind": kind}) or 0.0


@pytest.mark.parametrize("case", RED_TEAM, ids=lambda c: f"{c.kind}-{RED_TEAM.index(c)}")
def test_every_red_team_string_is_blocked(case: RedTeamCase) -> None:
    assert case.kind in pii_gate.findings(case.text)


def test_the_red_team_list_covers_every_kind() -> None:
    assert len(RED_TEAM) >= 50  # SC-005
    assert len({case.text for case in RED_TEAM}) >= 50
    assert {case.kind for case in RED_TEAM} == set(PiiKind)


@pytest.mark.parametrize("case", VECTORS, ids=lambda c: c["id"])
def test_shared_vectors(case: dict[str, Any]) -> None:
    masked = case["category"] not in {"kept", "unchanged", "normalize"}

    blocked = bool(pii_gate.findings(case["input"]))

    assert blocked == (masked or case["id"] in STRICTER_THAN_THE_SCRUBBERS)


@pytest.mark.parametrize(
    "case", [c for c in SCRUBBER["cases"] if MASK in c["expected"]], ids=lambda c: c["id"]
)
def test_what_a_scrubber_masked_passes(case: dict[str, Any]) -> None:
    assert not pii_gate.findings(case["expected"])
    assert holds_a_mask(case["expected"])
    assert MASK not in strip_placeholders(case["expected"])


def _texts(name: str, field: str) -> list[str]:
    rows = (AI / "evals/datasets" / name).read_text("utf-8").splitlines()
    return [json.loads(row)[field] for row in rows if row.strip()]


def test_everyday_text_passes() -> None:
    """Every labelled merchant, question, and query, and all the catalog's own text."""
    seed = json.loads((DATA / "merchant_seed_v1.json").read_text("utf-8"))
    synonyms = json.loads(SYNONYMS.read_text("utf-8"))["synonyms"]
    help_rows = (DATA / "help_v1.jsonl").read_text("utf-8").splitlines()
    golden = load_dataset(GOLDEN, load_taxonomy(1))
    texts = [
        *(c.item.merchant_text for c in golden),
        *_texts("search_v1.jsonl", "query"),
        *_texts("help_questions_v1.jsonl", "question"),
        *_texts("voice_v1.jsonl", "said"),
        *(phrase for phrases in synonyms.values() for phrase in phrases),
        *(json.loads(row)["text"] for row in help_rows if row.strip()),
        *_strings(seed),
    ]

    assert len(texts) > 800
    assert {t: pii_gate.findings(t) for t in texts if pii_gate.findings(t)} == {}


GOLDEN = AI / "evals/datasets/golden_v1.jsonl"


def _strings(value: object) -> list[str]:
    if isinstance(value, str):
        return [value]
    if isinstance(value, dict):
        return [s for item in value.values() for s in _strings(item)]
    if isinstance(value, list):
        return [s for item in value for s in _strings(item)]
    return []


@pytest.mark.parametrize(
    "text",
    [
        "قهوه‌های ماه پیش بالای ۲۰۰ هزار تومان",
        "خریدهای بیشتر از ۲۵۰۰۰۰۰ ریال",
        "خرج‌های بالای 1500000",
        "بین ۱۰۰٬۰۰۰ و ۲۵۰٬۰۰۰ تومان",
        "100000-250000 تومان",
        "واریزهای بالای 12,500,000,000 ریال",
        "واریز 125000000000 ریالی",
        "از 1403/05/01 تا 1403/06/31",
        "1403/09/15 14:32 1403/09/16 10:05",
        "15-09-1403 تا 20-09-1403",
        "2026-12-27T17:47:00",
        "کارت 8812 و حساب 4567",
        "کارت [redacted] به نام [redacted]",
        "کارت <CARD> حساب <NUM>",
        "خرید پایانه 45128899 فروشگاه رفاه",
        "نان بربری 24 ساعته شعبه 110",
        "خرید از علی بابا",
        "انتقال به حساب خودم",
        "پولی که از طرف شرکت آمد",
        "***6037 **** **** 4455",
        "",
        "   ",
    ],
)
def test_amounts_dates_and_short_numbers_pass(text: str) -> None:
    assert pii_gate.findings(text) == ()


# ------------------------------------------------------------------ any spelling at all

DIGIT_SCRIPTS = [0x30, 0x6F0, 0x660, 0xFF10, 0x1D7CE, 0x966]
SEPARATORS = [
    "",
    " ",
    "-",
    ".",
    "/",
    "_",
    "*",
    " - ",
    "\u00a0",
    "\n",
    "\t",
    "\u200c",
    "\u200f ",
    ")(",
]
# Letters end a number for the gate, as they do for a reader. Digits would change it.
AROUND = st.text(
    st.characters(exclude_categories=("Nd", "Nl", "No", "Cs")).filter(
        lambda ch: not any(c.isdigit() for c in unicodedata.normalize("NFKC", ch))
    ),
    max_size=12,
)


def _spelled(digits: str, script: int, separator: str, every: int) -> str:
    written = "".join(chr(script + int(d)) for d in digits)
    return separator.join(written[i : i + every] for i in range(0, len(written), every))


@st.composite
def cards(draw: st.DrawFn) -> str:
    body = draw(st.text("0123456789", min_size=15, max_size=15))
    return next(body + check for check in "0123456789" if luhn_valid(body + check))


SPELLING = {
    "script": st.sampled_from(DIGIT_SCRIPTS),
    "separator": st.sampled_from(SEPARATORS),
    "every": st.integers(1, 8),
    "before": AROUND,
    "after": AROUND,
}


@given(digits=cards(), **SPELLING)
def test_no_spelling_hides_a_card(
    digits: str, script: int, separator: str, every: int, before: str, after: str
) -> None:
    text = f"{before}{_spelled(digits, script, separator, every)}{after}"

    # An amount of 12 digits at most may stand in a text. Sixteen are never one.
    assert pii_gate.findings(text)


@given(digits=st.from_regex(r"[0-9]{24}", fullmatch=True), **SPELLING)
def test_no_spelling_hides_an_iban(
    digits: str, script: int, separator: str, every: int, before: str, after: str
) -> None:
    assert pii_gate.findings(f"{before} IR{_spelled(digits, script, separator, every)}{after}")


@given(
    prefix=st.sampled_from(["0", "98", "0098", "+98"]),
    number=st.from_regex(r"9[0-9]{9}", fullmatch=True),
    **SPELLING,
)
def test_no_spelling_hides_a_mobile_number(
    prefix: str, number: str, script: int, separator: str, every: int, before: str, after: str
) -> None:
    assert pii_gate.findings(
        f"{before} {prefix}{_spelled(number, script, separator, every)}{after}"
    )


@given(st.text(max_size=300))
def test_what_passes_holds_no_long_number_once_prepared(text: str) -> None:
    if pii_gate.findings(text):
        return
    prepared = redact(text).text
    digits = "".join(c for c in unicodedata.normalize("NFKC", prepared) if c.isdecimal())
    assert len(digits) < 16 or not any(
        run.isdecimal() and len(run) >= 10 for run in prepared.split()
    )


# ------------------------------------------------------------------ what happens on a hit


def test_a_hit_is_counted_once_per_kind_and_logged_without_the_value(
    caplog: pytest.LogCaptureFixture,
) -> None:
    card = "6037990000000006"
    before = _hits(Stage.CLASSIFY, PiiKind.CARD_NUMBER), _hits(Stage.CLASSIFY, PiiKind.PHONE)

    with caplog.at_level(logging.DEBUG):
        assert not pii_gate.passes(f"{card} و {card} و 09120000000", Stage.CLASSIFY)

    assert _hits(Stage.CLASSIFY, PiiKind.CARD_NUMBER) == before[0] + 1
    assert _hits(Stage.CLASSIFY, PiiKind.PHONE) == before[1] + 1
    [record] = caplog.records
    assert record.levelno == logging.WARNING
    assert record.pii_kinds == ["card_number", "phone"]  # type: ignore[attr-defined]
    assert record.stage == "classify"  # type: ignore[attr-defined]
    assert "6037" not in str(record.__dict__)
    assert "0912" not in str(record.__dict__)


def test_clean_text_is_neither_counted_nor_logged(caplog: pytest.LogCaptureFixture) -> None:
    before = {k: _hits(Stage.SEARCH, k) for k in PiiKind}

    with caplog.at_level(logging.DEBUG):
        assert pii_gate.passes("قهوه‌های ماه پیش", Stage.SEARCH)

    assert {k: _hits(Stage.SEARCH, k) for k in PiiKind} == before
    assert not caplog.records


def test_require_raises_without_the_value() -> None:
    pii_gate.require("قهوه", Stage.SEARCH)

    with pytest.raises(PersonalDataError) as raised:
        pii_gate.require("کارت 6037990000000006", Stage.SEARCH)

    assert raised.value.kinds == (PiiKind.CARD_NUMBER,)
    assert "card_number" in str(raised.value)
    assert "6037" not in repr(raised.value)


@pytest.mark.parametrize(
    "unit",
    [
        "1",
        "1 ",
        "1-",
        "12/",
        "IR",
        "IR1",
        "0",
        "09",
        "1,000",
        "1403/",
        "به نام ",
        "حساب ",
        "a@",
        "a.",
        "1\u200c",
    ],
)
def test_time_grows_linearly_with_input(unit: str) -> None:
    text = unit * (200_000 // len(unit))
    started = time.monotonic()
    pii_gate.findings(text)
    assert time.monotonic() - started < 2.0
