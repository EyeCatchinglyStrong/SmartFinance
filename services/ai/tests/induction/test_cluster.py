"""Which skeletons are one format, and what of it may be shown (018 T019, research R7)."""

import hashlib
import re
from collections import defaultdict

import pytest
from hypothesis import given
from hypothesis import strategies as st

from smartfinance_ai.induction.cluster import (
    Member,
    cluster_id,
    parts,
    representative,
    shape_key,
)
from smartfinance_ai.induction.pii_gate_skeleton import admit, findings
from smartfinance_ai.induction.placeholders import PLACEHOLDERS, canonical
from smartfinance_ai.induction.wording import WORDING
from tests.induction.catalog_messages import CatalogMessage, catalog_messages
from tests.induction.device import device_skeleton
from tests.timing import assert_linear

MESSAGE = (
    "بانک ملت\nبرداشت از حساب ****4567\nمبلغ: {amount} ریال\n"
    "خرید پایانه فروش: {merchant}\nمانده: {balance} ریال"
)


ADMITTED = [m for m in catalog_messages() if findings(m.skeleton) == ()]


def _skeleton(message: str) -> str:
    skeleton = device_skeleton(message)
    assert skeleton is not None
    admitted = admit(skeleton)
    assert admitted is not None, skeleton
    return admitted


def _key(message: str) -> str:
    return shape_key(_skeleton(message))


def _purchase(merchant: str = "اسنپ فود", amount: str = "2,840,000") -> str:
    return MESSAGE.format(amount=amount, merchant=merchant, balance="425,660,000")


def _who(n: int) -> str:
    return hashlib.sha256(str(n).encode()).hexdigest()


class TestOneFormatOneKey:
    @pytest.mark.parametrize(
        "merchant",
        [
            "کافه لمیز",
            "پرداخت الکترونیک پارس",
            "شارژ اینترنت ایرانسل",
            "رستوران شماره 24",
            "دیجی‌کالا - تهران",
            "SNAPP (TAXI)",
            "مرکز خرید پالادیوم‌سنتر",
            "نان و شیرینی، شعبه ونک",
        ],
    )
    def test_whatever_the_merchant_is_called(self, merchant: str) -> None:
        assert _key(_purchase(merchant)) == _key(_purchase())

    @pytest.mark.parametrize("amount", ["500", "9,000", "840,000", "1,250,000,000"])
    def test_whatever_the_size_of_the_amount(self, amount: str) -> None:
        # Without a unit behind it the device masks each group of three by itself.
        sent = "واریز:{}+\nحساب:12345\nمانده:{}\n0915-10:27"

        assert _key(sent.format(amount, amount)) == _key(sent.format("1,250,000", "47,189,000"))

    @pytest.mark.parametrize("comma", ["٬", "،"])
    def test_whatever_separates_the_thousands(self, comma: str) -> None:
        # The device knows only the ASCII comma, and takes the last group with the unit.
        sent = "واریز: {} ریال\nمانده: {} ریال"
        amounts = ("1,250,000", "47,189,000")

        assert _key(sent.format(*(a.replace(",", comma) for a in amounts))) == _key(
            sent.format(*amounts)
        )

    def test_money_in_and_out_when_only_the_sign_tells(self) -> None:
        assert _key("مبلغ:5,000,000+\nمانده:47,189,000") == _key("مبلغ:800,000-\nمانده:9,000")

    def test_a_sign_between_the_number_and_its_unit(self) -> None:
        assert (
            _key("مبلغ: 5,000,000+ریال") == _key("مبلغ: 800,000- ریال") == "مبلغ : <AMOUNT> <SIGN>"
        )

    def test_a_sign_in_front_of_a_comma(self) -> None:
        assert _key("مبلغ: 5,000,000+، مانده 1,000") == "مبلغ : <AMOUNT> <SIGN> مانده <BALANCE>"
        assert "<SIGN>" not in _key("مبلغ: 5,000-10:27")

    def test_spacing_and_the_form_of_a_letter(self) -> None:
        written = "واریز پول\nمبلغ: <AMOUNT> ریال\nمانده: <BALANCE>"

        for other in (
            "واريز پول\n مبلغ :<AMOUNT>  ريال \n\nمانده:<BALANCE>",
            "واریز  پول\r\nمبلغ:\u00a0<AMOUNT> ریال\r\nمانده : <BALANCE>",
        ):
            assert shape_key(canonical(other)) == shape_key(canonical(written))

    def test_the_messages_behind_each_template(self) -> None:
        """One key per template and direction, and no key for two templates of a bank."""
        keys: dict[tuple[str, str], set[str]] = defaultdict(set)
        owners: dict[tuple[str, str], set[str]] = defaultdict(set)
        for sample in catalog_messages():
            text = admit(sample.skeleton)
            if text is None:
                continue
            key = shape_key(text)
            keys[sample.template_id, sample.expect["direction"]].add(key)
            owners[sample.bank_id, key].add(sample.template_id)

        assert all(len(templates) == 1 for templates in owners.values())
        # «خرید» and «برداشت» for one purchase: invented to cover both words, two real formats.
        assert {t for t, found in keys.items() if len(found) > 1} == {
            ("bank-pasargad.wepod_notification.v1", "debit"),
            ("bank-saderat.purchase.v1", "debit"),
            ("bank-tejarat.purchase.v1", "debit"),
        }


class TestWhatTellsFormatsApart:
    def test_money_in_and_money_out(self) -> None:
        assert _key("بانک سپه\nبرداشت: 5,000 ریال") != _key("بانک سپه\nواریز: 5,000 ریال")

    def test_a_direction_word_is_never_taken_for_text(self) -> None:
        assert "برداشت" in _key("بلو برداشت پول 5,000 ریال")
        assert "واریز" in _key("نوع عملیات: واریز نقدی شعبه ونک 5,000 ریال")

    @pytest.mark.parametrize(
        "name", ["دیجی کالا", "مرکز خرید پالادیوم", "رستوران شماره 24", "پرداخت الکترونیک پارس"]
    )
    def test_a_statement_behind_a_name(self, name: str) -> None:
        for colon in (":", ""):
            said = f"پذیرنده{colon} {name} "
            key = f"پذیرنده {colon} <TEXT> ".replace("  ", " ")
            assert _key(said + "برداشت 5,000 ریال") == key + "برداشت <AMOUNT>"
            assert _key(said + "واریز از حساب 1234") == key + "واریز از حساب <ACCOUNT>"
            assert _key(said + "خرید 5,000 ریال") == key + "خرید <AMOUNT>"
            assert _key(said + "- انتقال مبلغ 5,000 ریال") == key + "انتقال مبلغ <AMOUNT>"

    def test_the_bank(self) -> None:
        key = _key(_purchase())

        assert cluster_id("bank-mellat", key) != cluster_id("bank-melli", key)
        assert cluster_id("bank-mellat", key) == cluster_id("bank-mellat", key)

    @pytest.mark.parametrize(
        ("message", "numbers"),
        [
            ("برداشت از حساب 4567 مبلغ 5,000 ریال مانده 9,000", "<ACCOUNT> <AMOUNT> <BALANCE>"),
            ("مبلغ 5000000 از کارت 4821 مانده حساب 4700 ریال", "<AMOUNT> <CARD> <BALANCE>"),
            ("برداشت 5,000 ریال کارمزد 600 ریال موجودی 9,000", "<AMOUNT> <FEE> <BALANCE>"),
            ("واریز 5,000 ریال 4/20-9:56 کد پیگیری 778899", "<AMOUNT> <DATE> <TIME> <NUM>"),
            ("واریز 5,000 ریال 1405/08/12 14:37", "<AMOUNT> <DATE> <TIME>"),
            ("واریز 5,000 ریال\n1405.09.15", "<AMOUNT> <DATE>"),
            ("حساب: 1234.567.890 واریز: 5,000 ریال", "<ACCOUNT> <AMOUNT>"),
            ("واریز: 0100-112-345678-1 مبلغ 5,000 ریال", "<NUM> <AMOUNT>"),
            ("کارت 6037****1234 خرید 5,000 ریال", "<CARD> <AMOUNT>"),
            ("پذیرنده کافه 24 مبلغ 500 ريال", "<TEXT> <AMOUNT>"),
            ("1.250.000 ريال واریز شد", "<AMOUNT> <TEXT>"),
            ("همراه بانک 99000- ریال", "<TEXT> <AMOUNT> <SIGN>"),
            ("همراه بانک +99000", "<TEXT> <SIGN> <AMOUNT>"),
            ("رستوران شماره 24 -5,000 ریال", "<TEXT> <SIGN> <AMOUNT>"),
            ("حساب کوتاه مدت 4567 برداشت 5,000 ریال", "<TEXT> <ACCOUNT> <AMOUNT>"),
            ("خرید 5,000 مانده حساب ****1234: 9,000 ریال", "<AMOUNT> <ACCOUNT> <BALANCE>"),
            ("خرید 5,000 مانده حساب 1234567 9,000 ریال", "<AMOUNT> <ACCOUNT> <BALANCE>"),
            ("خرید 5,000 مانده حساب ****1234:9,000", "<AMOUNT> <ACCOUNT> <BALANCE>"),
            ("خرید 5,000 مانده حساب 1234567:9,000", "<AMOUNT> <ACCOUNT> <BALANCE>"),
            # The phone masks «34:56» and «67:56» as a time.
            ("خرید 5,000 مانده حساب ****1234:56,000 ریال", "<AMOUNT> <ACCOUNT> <BALANCE>"),
            ("خرید 5,000 مانده حساب 1234567:56،000", "<AMOUNT> <ACCOUNT> <BALANCE>"),
            ("خرید 5,000 مانده حساب ****1234", "<AMOUNT> <ACCOUNT>"),
            ("خرید 5,000 ریال 12:30:45", "<AMOUNT> <TIME>"),
            ("خرید 5,000 مانده حساب 1234\n9,000 ریال", "<AMOUNT> <BALANCE> <AMOUNT>"),
            ("موجودی کارت ****1234 شما 9,000 ریال است", "<CARD> <TEXT> <BALANCE> <TEXT>"),
            ("کارمزد کارت ****1234: 9,000 ریال", "<CARD> <AMOUNT>"),
            ("برداشت ****1234 مبلغ 5,000 ریال", "<NUM> <AMOUNT>"),
            ("مانده حساب: 880000", "<BALANCE>"),
            ("مانده حساب 880000 کد پیگیری 123456", "<BALANCE> <NUM>"),
            ("مانده حساب 880000 - مبلغ 5,000 ریال", "<BALANCE> <AMOUNT>"),
            ("مانده حساب 1234567: 880000 برداشت 5000 ریال", "<ACCOUNT> <BALANCE> <AMOUNT>"),
            ("مانده حساب شماره 1234567: 9,000", "<ACCOUNT> <BALANCE>"),
            ("مانده حساب 1234567 مبلغ 9,000 ریال است", "<ACCOUNT> <BALANCE> <TEXT>"),
            ("مانده حساب 1234567 به مبلغ 9,000", "<ACCOUNT> <BALANCE>"),
            ("مانده 1234567: 9,000", "<NUM> <BALANCE>"),
            # The first number can be either.
            ("مانده حساب 1234567 مبلغ 880000", "<NUM> <AMOUNT>"),
        ],
    )
    def test_what_a_number_is(self, message: str, numbers: str) -> None:
        found = [word for word in _key(message).split() if word.startswith("<")]

        assert " ".join(found) == numbers


@pytest.mark.parametrize(
    ("message", "written"),
    [
        ("مبلغ:5,000,000+", ["<NUM>,<NUM>,<NUM>"]),
        ("مبلغ: 5٬000 ریال", ["<NUM>٬<AMOUNT>"]),
        ("واریز: 100-200-1234567-1", ["<NUM>-<NUM>-<NUM>-<NUM>"]),
        ("حساب: 201.8000.12345678", ["<NUM>.<NUM>.<NUM>"]),
        ("4/20-9:56", ["<NUM>/<NUM>", "<NUM>:<NUM>"]),
        ("1405.10.11-9:56", ["<NUM>.<NUM>.<NUM>", "<NUM>:<NUM>"]),
        ("0915-10:27", ["<NUM>", "<TIME>"]),
        ("کارت 603799******1234", ["<NUM>******<NUM>"]),
        ("کارت ****1234", ["<NUM>"]),
    ],
)
def test_a_part_remembers_how_its_number_was_written(message: str, written: list[str]) -> None:
    """The key does not care, but a pattern has to match the separators."""
    found = parts(_skeleton(message))

    assert [part.written for part in found if part.written] == written


_PIECES = st.one_of(
    st.sampled_from(sorted(PLACEHOLDERS)),
    st.sampled_from(["برداشت", "واریز", "مبلغ", "مانده", "ریال", "خرید", "کافه", "لمیز"]),
    st.sampled_from([" ", "\n", ":", "،", "-", ".", "+", "*", "****"]),
    st.text(alphabet="ابپ \u200c\u064e\u200fAb", max_size=6),
)


@given(st.lists(_PIECES, max_size=25).map("".join))
def test_a_key_holds_wording_and_nothing_a_person_wrote(text: str) -> None:
    for word in shape_key(text).split():
        letters = [ch for ch in word if ch.isalpha()]
        assert not letters or word.startswith("<") or word in WORDING


@pytest.mark.parametrize(
    "unit", ["ا", "ا ", "<NUM>", "<NUM>,", "<NUM>-", "<NUM>/", "*", "a:", "خرید ", "ا-"]
)
def test_crafted_text_takes_linear_time(unit: str) -> None:
    assert_linear(shape_key, unit)


class TestWhatAnAdminSees:
    """Only what k devices have in common (INV-9, INV-2)."""

    @staticmethod
    def _members(*merchants: str) -> list[Member]:
        return [Member(_skeleton(_purchase(m)), _who(n)) for n, m in enumerate(merchants)]

    def test_a_merchant_of_few_is_hidden_and_the_wording_stays(self) -> None:
        (sample,) = representative(self._members("کافه لمیز", "اسنپ فود", "نانوایی"), k=3, limit=5)

        assert sample.device_count == 3
        assert sample.text == (
            "بانک ملت\nبرداشت از حساب ****<ACCOUNT>\nمبلغ: <AMOUNT> ریال\n"
            "خرید پایانه فروش: <TEXT>\nمانده: <BALANCE> ریال"
        )

    def test_a_word_that_k_devices_share_is_shown(self) -> None:
        members = self._members("فروشگاه بهار", "فروشگاه رفاه", "فروشگاه ستاره")

        (sample,) = representative(members, k=3, limit=5)

        assert "خرید پایانه فروش: فروشگاه <TEXT>\n" in sample.text

    def test_shared_words_on_both_sides_of_a_hidden_one(self) -> None:
        message = "خرید 5,000 ریال از {} ({}) انجام شد"
        names = [("کافه لمیز", "ونک"), ("اسنپ فود", "آنلاین"), ("نانوایی", "تجریش")]
        members = [Member(_skeleton(message.format(*n)), _who(i)) for i, n in enumerate(names)]

        (sample,) = representative(members, k=3, limit=5)

        assert sample.text == "خرید <AMOUNT> ریال از <TEXT> انجام شد"

    def test_a_bracket_is_hidden_with_what_it_holds(self) -> None:
        """Otherwise one format looks like many, and its samples push out the others."""
        members = self._members("شهر کتاب (ونک)", "کافه لمیز", "«نان سحر»", "رفاه (غرب) «ولیعصر»")

        samples = representative(members, k=3, limit=5)

        assert [(s.text.splitlines()[3], s.device_count) for s in samples] == [
            ("خرید پایانه فروش: <TEXT>", 3),
            ("خرید پایانه فروش: «<TEXT>»", 1),
        ]

    def test_one_device_cannot_make_a_word_common(self) -> None:
        skeleton = _skeleton(_purchase("آرایشگاه راستگو"))
        others = self._members("کافه لمیز", "اسنپ فود", "نانوایی")
        mine = [Member(skeleton + " " * n, _who(99)) for n in range(5)]

        for sample in representative([*others, *mine], k=3, limit=5):
            assert "راستگو" not in sample.text

    def test_most_common_first_and_no_more_than_asked_for(self) -> None:
        plus = [Member(_skeleton("مبلغ:5,000+\nمانده:9,000"), _who(n)) for n in range(2)]
        minus = [Member(_skeleton("مبلغ:5,000-\nمانده:9,000"), _who(n)) for n in range(4)]

        samples = representative([*plus, *minus], k=3, limit=5)

        assert [(s.text.splitlines()[0], s.device_count) for s in samples] == [
            ("مبلغ:<AMOUNT>-", 4),
            ("مبلغ:<AMOUNT>+", 2),
        ]
        assert len(representative([*plus, *minus], k=3, limit=1)) == 1

    def test_a_device_counts_once_for_two_messages_that_look_the_same(self) -> None:
        members = self._members("کافه لمیز", "اسنپ فود", "نانوایی")
        again = Member(_skeleton(_purchase("داروخانه")), _who(0))

        (sample,) = representative([*members, again], k=3, limit=5)

        assert sample.device_count == 3

    @pytest.mark.parametrize("sample", ADMITTED, ids=lambda m: m.template_id)
    def test_what_everyone_sent_reads_like_the_message(self, sample: CatalogMessage) -> None:
        text = admit(sample.skeleton)
        assert text is not None

        (shown,) = representative([Member(text, _who(n)) for n in range(3)], k=3, limit=5)

        assert _plain_words(shown.text) == _plain_words(text)
        assert findings(shown.text) == ()

    @given(st.lists(st.sampled_from(["الف", "بامداد", "تابان", "ثمین"]), min_size=3, max_size=12))
    def test_a_word_of_fewer_than_k_devices_is_never_shown(self, merchants: list[str]) -> None:
        members = self._members(*merchants)

        shown = " ".join(s.text for s in representative(members, k=3, limit=20))

        for merchant in set(merchants):
            assert (merchant in shown) == (merchants.count(merchant) >= 3)


def _plain_words(text: str) -> list[str]:
    return re.findall(r"[^\W\d_]{2,}", re.sub(r"<[A-Z]+>", " ", text))
