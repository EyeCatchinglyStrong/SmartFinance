"""What a template reads is right, whatever format a bank comes up with (018 T020).

The test invents a format and messages in it, so it knows every value. Three phones mask their
messages, a template is made from that, and has to read the messages themselves, also some that
no phone has sent.
"""

import hashlib
import random
from collections.abc import Mapping
from dataclasses import dataclass

from hypothesis import given, settings
from hypothesis import strategies as st

from smartfinance_ai.induction.cluster import Member, shape_key
from smartfinance_ai.induction.draft import draft
from smartfinance_ai.induction.pattern import Meaning, Reading, build, open_places
from smartfinance_ai.induction.pii_gate_skeleton import admit
from smartfinance_ai.induction.placeholders import NUM
from smartfinance_ai.induction.rows import Row, agreeing, rows_of
from tests.induction.device import ascii_digits, device_skeleton

K = 3
SHOPS = (
    "اسنپ فود",
    "کافه لمیز",
    "رستوران شماره 24",
    "شهر کتاب (ونک)",
    "«دیجی کالا»",
    "کافه-رستوران سنتی",
    "Snapp",
)
_PERSIAN = str.maketrans("0123456789", "۰۱۲۳۴۵۶۷۸۹")


@dataclass(frozen=True)
class Format:
    order: tuple[str, ...]
    between: str
    colon: str
    comma: str
    unit: str
    sign: str  # before or behind the number, or nowhere
    word: str
    amount_label: str
    shop_label: str
    balance_label: str
    persian_digits: bool

    def message(self, rng: random.Random, shop: str) -> tuple[str, Mapping[str, int | str]]:
        """A message, and what has to be read from it."""
        rials = 10 if "تومان" in self.unit else 1
        money = [1000 * rng.randint(1, 10 ** rng.randint(1, 6)) for _ in range(2)]
        amount, balance = (f"{n:,}".replace(",", self.comma) for n in money)
        last4 = f"{rng.randint(0, 9999):04d}"
        direction = {"واریز": "credit", "انتقال": "debit", "": "debit"}.get(self.word, "debit")
        if self.sign:
            sign = "+" if direction == "credit" else "-"
            if self.word in {"انتقال", ""}:
                sign = rng.choice("+-")
                direction = "credit" if sign == "+" else "debit"
            amount = sign + amount if self.sign == "before" else amount + sign
        pieces = {
            "bank": "بانک نمونه",
            "amount": f"{self.word} {self.amount_label}{amount}{self.unit}".strip(),
            "card": f"کارت{self.colon}{rng.choice(('****', '**'))}{last4}",
            "account": f"حساب{self.colon}{rng.randint(1000, 10**8)}{last4}",
            "shop": self.shop_label + shop,
            "balance": f"{self.balance_label}{self.colon}{balance}{self.unit}".replace("N", last4),
            "date": f"1405/{rng.randint(1, 12):02d}/{rng.randint(1, 29):02d}",
            "time": f"{rng.randint(1, 12)}/{rng.randint(1, 29)}-{rng.randint(10, 23)}:15",
            "note": "با تشکر از شما",
        }
        values: dict[str, int | str] = {"amount": money[0] * rials, "direction": direction}
        if "shop" in self.order:
            values["merchant"] = shop
        if {"card", "account"} & set(self.order):
            values["last4"] = last4
        if "balance" in self.order:
            values["balance"] = money[1] * rials
            values |= {"last4": last4} if "N" in self.balance_label else {}
        text = self.between.join(pieces[name] for name in self.order)
        return (text.translate(_PERSIAN) if self.persian_digits else text), values


@st.composite
def formats(draw: st.DrawFn) -> Format:
    sign = draw(st.sampled_from(["", "before", "behind"]))
    comma = draw(st.sampled_from([",", "٬", "،", ""]))
    units = [" ریال", "ریال", " ريال", " تومان"]
    words = ["برداشت", "خرید", "واریز", "انتقال"]
    if comma:  # Without one some messages can be read in two ways:
        units.append("")  # «پذیرنده: مرکز خرید 24000»
        words += [""] if sign else []  # «کارت: 1234 24000-»
    colon = draw(st.sampled_from([": ", ":", " : ", " "]))
    balance_labels = ["مانده", "مانده حساب", "موجودی کارت ****N"]
    if ":" in colon:  # «12345 9,000 ریال» could be one number, so it is not read.
        balance_labels.append("مانده حساب 12345N")
    chosen = draw(st.sets(st.sampled_from(["shop", "balance", "note"])))
    chosen |= {"amount", *draw(st.sampled_from([(), ("card",), ("account",)]))}
    chosen |= set(draw(st.sampled_from([(), ("date",), ("time",)])))
    return Format(
        order=("bank", *draw(st.permutations(sorted(chosen)))),
        between=draw(st.sampled_from(["\n", " ", "، ", " - "])),
        colon=colon,
        comma=comma,
        # Not «5,000تومان»: the phone takes that unit away, see TestAmounts.
        unit=draw(st.sampled_from(units)),
        sign=sign,
        word=draw(st.sampled_from(words)),
        amount_label=draw(st.sampled_from(["", "مبلغ: ", "مبلغ "])),
        shop_label=draw(st.sampled_from(["پذیرنده: ", "پذیرنده ", "فروشگاه ", "در ", "از "])),
        balance_label=draw(st.sampled_from(balance_labels)),
        persian_digits=draw(st.booleans()),
    )


def _reading(rows: list[Row], *, shops: bool) -> Reading:
    """A faultless LLM. It knows a shop by text that is not the same for everybody."""
    found = agreeing(rows)
    meanings = {}
    for place in open_places(rows):
        cells = {row.cells[place].text for row in found}
        if found[0].cells[place].key == NUM:
            meanings[place] = Meaning.OTHER
        else:
            meanings[place] = Meaning.MERCHANT if shops and len(cells) > 1 else Meaning.WORDING
    return Reading("other", "unclear", meanings)


@given(formats(), st.integers(0, 2**32))
@settings(max_examples=200)
def test_every_value_is_read_right(invented: Format, seed: int) -> None:
    rng = random.Random(seed)  # noqa: S311
    shops = rng.sample(SHOPS, k=len(SHOPS))
    messages = [invented.message(rng, shop) for shop in shops]
    members = []
    for n, (text, _) in enumerate(messages[:K]):
        skeleton = admit(device_skeleton(text) or "")
        assert skeleton is not None
        members.append(Member(skeleton, hashlib.sha256(bytes([n])).hexdigest()))
    assert len({shape_key(member.text) for member in members}) == 1

    rows = rows_of(members)
    reading = _reading(rows, shops="shop" in invented.order)
    if invented.word == "انتقال":
        reading = Reading("transfer_out", "debit", reading.meanings)
    template = build(rows, reading, K)

    for text, values in messages:
        assert template.read(ascii_digits(text)) == values, template.pattern
    assert draft(template, "bank-x", "0f" * 16)
