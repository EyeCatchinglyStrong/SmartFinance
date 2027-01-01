"""A template read off the messages of one format (018 T020, research R7)."""

import hashlib
import re
from collections import defaultdict
from collections.abc import Mapping, Sequence
from typing import Any

import pytest
import yaml
from hypothesis import given
from hypothesis import strategies as st

from smartfinance_ai.induction.cluster import Member, shape_key
from smartfinance_ai.induction.draft import MAX_BYTES, draft
from smartfinance_ai.induction.lint import lint_pattern
from smartfinance_ai.induction.pattern import (
    Meaning,
    NoTemplateError,
    Reading,
    Template,
    build,
    confidence,
    open_places,
)
from smartfinance_ai.induction.pii_gate_skeleton import admit
from smartfinance_ai.induction.rows import rows_of
from tests.induction.catalog_messages import CatalogMessage, catalog_messages, templates
from tests.induction.device import ascii_digits, device_skeleton

K = 3
WORDING, MERCHANT, PERSON = Meaning.WORDING, Meaning.MERCHANT, Meaning.PERSON
ACCOUNT, OTHER = Meaning.ACCOUNT, Meaning.OTHER

POS = (
    "بانک ملت\nبرداشت از حساب ****4567\nمبلغ: 2,840,000 ریال\n"
    "خرید پایانه فروش: {}\nمانده: 425,660,000 ریال\n1405/09/16-10:27"
)


def _who(n: int) -> str:
    return hashlib.sha256(str(n).encode()).hexdigest()


def _members(messages: Sequence[str]) -> list[Member]:
    """One device for each message."""
    members = []
    for n, message in enumerate(messages):
        skeleton = device_skeleton(message)
        assert skeleton is not None
        text = admit(skeleton)
        assert text is not None, skeleton
        members.append(Member(text, _who(n)))
    assert len({shape_key(member.text) for member in members}) == 1, "one format"
    return members


def _template(
    messages: Sequence[str],
    *meanings: Meaning,
    kind: str = "purchase",
    direction: str = "debit",
) -> Template:
    """``meanings`` are what the LLM says about the open places, from left to right."""
    rows = rows_of(_members(messages))
    places = open_places(rows)
    assert len(places) == len(meanings), "one meaning for each open place"
    return build(rows, Reading(kind, direction, dict(zip(places, meanings, strict=True))), K)


def _read(template: Template, message: str) -> Mapping[str, Any] | None:
    """What a phone gets out of the real message."""
    return template.read(ascii_digits(message))


def _formats() -> dict[str, list[CatalogMessage]]:
    """The catalog's messages by format. Few have three that differ, so the devices repeat."""
    found: dict[str, list[CatalogMessage]] = defaultdict(list)
    for sample in catalog_messages():
        text = admit(sample.skeleton)
        if text is not None:
            found[f"{sample.template_id} {shape_key(text)}"].append(sample)
    return found


def _merchant(sample: CatalogMessage) -> str:
    """What the template written by hand reads. Its fixtures leave the merchant out."""
    template = templates()[sample.template_id]
    match = re.search(template["pattern"], ascii_digits(sample.message))
    assert match is not None
    return match["merchant"].strip()


# What the LLM has to say about the open places of a format, by what the key shows of them.
_ANSWERS = {
    "bank-en.account_alert.v1": (ACCOUNT, WORDING, OTHER),
    "bank-mellat.purchase.v1": (MERCHANT,),
    "bank-mellat.pos_multiline.v1": (WORDING, MERCHANT),
    "bank-mellat.account_alert.v1": (ACCOUNT,),
    "bank-melli.purchase.v1": (WORDING, MERCHANT),
    "bank-pasargad.purchase.v1": (WORDING, MERCHANT),
    "bank-pasargad.account_transfer.v1": (WORDING,),
    "bank-pasargad.wepod_notification.v1": (WORDING, MERCHANT),
    "bank-saderat.purchase.v1": (WORDING, MERCHANT),
    "bank-saderat.account_alert.v1": (WORDING,),
    "bank-saman.purchase.v1": (WORDING, MERCHANT),
    "bank-sepah.account_alert.v1": (WORDING,),
    "bank-tejarat.purchase.v1": (WORDING, MERCHANT),
    "bank-tejarat.account_alert.v1": (WORDING,),
    "blubank.purchase.v1": (MERCHANT,),
    "blubank.pos_multiline.v1": (WORDING, MERCHANT),
}


@pytest.mark.parametrize("name", sorted(_formats()))
def test_it_reads_the_messages_behind_todays_templates(name: str) -> None:
    """Nobody tells it about these templates: it sees masked messages and has to come to a
    pattern that gets the same out of the messages as the one written by hand."""
    samples = _formats()[name]
    messages = [samples[n % len(samples)].message for n in range(max(K, len(samples)))]
    template = _template(
        messages, *_ANSWERS[samples[0].template_id], direction=samples[0].expect["direction"]
    )

    for sample in samples:
        found = _read(template, sample.message)
        assert found is not None, template.pattern
        expected = {
            "amount": sample.expect["amount_minor"],
            "direction": sample.expect["direction"],
            "balance": sample.expect.get("balance_after_minor"),
        }
        # The device hides how many digits are behind a separator: «201.8000.12345678».
        if "last4" in found:
            expected["last4"] = sample.expect["last4"]
        assert {field: found.get(field) for field in expected} == expected
        if MERCHANT in _ANSWERS[sample.template_id]:
            merchant = _merchant(sample)
            # The template written by hand takes «از حساب پس انداز» for one.
            assert found.get("merchant", "حساب پس انداز") == merchant


class TestPattern:
    def test_what_stands_under_every_message_is_no_merchant(self) -> None:
        """Said by the LLM of a bank's call centre, in two of four runs."""
        message = "{} 5,000 ریال\nمانده: 9,000 ریال\nمرکز آوای نوین:02100000"

        for before in ("برداشت", "همراه بانک برداشت"):
            meanings = [MERCHANT] * (1 + (before != "برداشت"))
            template = _template([message.format(before)] * 3, *meanings, OTHER)

            assert "merchant" not in template.fields

    @pytest.mark.parametrize(
        "message",
        ["برداشت 5,000 ریال از {}", "خرید {} مبلغ 5,000 ریال", "خرید 5,000 ریال\nپذیرنده: {}"],
    )
    def test_three_phones_that_bought_at_the_same_shop(self, message: str) -> None:
        template = _template([message.format("اسنپ فود")] * 3, MERCHANT)

        found = _read(template, message.format("کافه لمیز"))

        assert found is not None
        assert found["merchant"] == "کافه لمیز"

    def test_wording_stays_and_values_become_groups(self) -> None:
        template = _template(
            [POS.format(shop) for shop in ("اسنپ فود", "کافه لمیز", "ایرانسل")], WORDING, MERCHANT
        )

        assert template.pattern == (
            r"بانک\s+ملت\s+(?P<dir>برداشت)\s+از\s+حساب\s+\*+[0-9]*(?P<card_last>[0-9]{4})\s+"
            r"مبلغ\s*:\s*(?P<amount>[0-9,]+)\s*(?:ريال|ریال)\s+خرید\s+پایانه\s+فروش\s*:\s*"
            r"(?P<merchant>[^\n]+?)\s+مانده\s*:\s*(?P<balance>[0-9,]+)\s*(?:ريال|ریال)"
        )

    def test_it_reads_a_merchant_it_has_never_seen(self) -> None:
        template = _template(
            [POS.format(shop) for shop in ("اسنپ فود", "کافه لمیز", "ایرانسل")], WORDING, MERCHANT
        )

        found = _read(template, POS.format("رستوران شماره ۲۴ (شعبه ونک)"))

        assert found == {
            "amount": 2_840_000,
            "direction": "debit",
            "last4": "4567",
            "merchant": "رستوران شماره 24 (شعبه ونک)",
            "balance": 425_660_000,
        }

    def test_a_merchant_all_devices_paid_is_still_free_text(self) -> None:
        template = _template([POS.format("اسنپ فود")] * 3, WORDING, MERCHANT)

        found = _read(template, POS.format("کافه لمیز"))

        assert found is not None
        assert found["merchant"] == "کافه لمیز"

    def test_a_bank_that_sounds_like_a_shop_stays_wording(self) -> None:
        """Two places called a merchant: the one that never changes is the bank's own name."""
        template = _template(
            [f"ویپاد خرید 640,000 ریال در {shop}" for shop in ("اسنپ فود", "دیجی کالا", "کافه")],
            MERCHANT,
            MERCHANT,
        )

        assert template.pattern.startswith("ویپاد")
        found = _read(template, "ویپاد خرید 9,000 ریال در هایپراستار")
        assert found is not None
        assert found["merchant"] == "هایپراستار"

    def test_a_label_in_front_of_every_name_is_no_part_of_it(self) -> None:
        template = _template(
            [f"خرید 420,000 ریال فروشگاه {shop}" for shop in ("بهار", "شهروند", "رفاه")], MERCHANT
        )

        found = _read(template, "خرید 1,000 ریال فروشگاه کوروش")

        assert found is not None
        assert found["merchant"] == "کوروش"

    def test_what_the_bank_writes_in_front_of_a_name_on_the_same_line(self) -> None:
        template = _template(
            [
                f"همراه بانک - {shop}\nبرداشت 5,000 ریال"
                for shop in ("اسنپ فود", "کافه لمیز", "افق")
            ],
            MERCHANT,
        )

        found = _read(template, "همراه بانک - دیجی کالا\nبرداشت 1,000 ریال")

        assert found is not None
        assert found["merchant"] == "دیجی کالا"

    def test_what_the_bank_writes_behind_a_name_on_the_same_line(self) -> None:
        for note in ("www.bank.example", "با موفقیت انجام شد", "- سامانه", "bank.example خرید"):
            template = _template(
                [f"خرید 5,000 ریال از {shop} {note}" for shop in ("اسنپ فود", "کافه لمیز", "افق")],
                MERCHANT,
            )

            found = _read(template, f"خرید 1,000 ریال از دیجی کالا {note}")

            assert found is not None
            assert found["merchant"] == "دیجی کالا"

    @pytest.mark.parametrize("date", ["1405/09/16", "9/16-10:27", "1405.09.16", "10:27"])
    def test_a_number_in_a_name_is_not_the_date_behind_it(self, date: str) -> None:
        shops = ("اسنپ فود", "رستوران شماره 24", "افق")
        template = _template([f"خرید 5,000 ریال از {shop} {date}" for shop in shops], MERCHANT)

        found = _read(template, f"خرید 1,000 ریال از کافه 24 {date}")

        assert found is not None
        assert found["merchant"] == "کافه 24"

    @pytest.mark.parametrize("shop", ["شهر کتاب (تجریش)", "«دیجی کالا»", "کافه 24", "Snapp!"])
    def test_brackets_and_quotes_belong_to_the_name(self, shop: str) -> None:
        for form in (POS, "خرید 5,000 ریال از {} مانده 1,000 ریال", "خرید 5,000 ریال\nپذیرنده {}"):
            messages = [form.format(s) for s in ("شهر کتاب (ونک)", "کافه لمیز", "«ایرانسل»")]
            template = _template(messages, *([WORDING] if form == POS else []), MERCHANT)

            found = _read(template, form.format(shop))

            assert found is not None
            assert found["merchant"] == shop

    def test_spaces_stars_and_spellings_that_differ(self) -> None:
        template = _template(
            [
                "بانک صادرات واریز 420,000 ریال کارت ****6037\nمانده: 1,000,000 ریال",
                "بانک صادرات واريز 9,000 ريال کارت 6037\nمانده :1,000,000 ریال",
                "بانک صادرات  واریز 500ریال کارت **6037\nمانده:1,000,000ریال",
            ],
            WORDING,
            kind="transfer_in",
            direction="credit",
        )

        for message in (
            "بانک صادرات واريز 7,000ریال کارت ***1234\n\nمانده : 5,000 ريال",
            "بانک صادرات واریز 7,000 ریال کارت 1234\nمانده: 5,000ریال",
        ):
            assert _read(template, message) == {
                "amount": 7000,
                "direction": "credit",
                "last4": "1234",
                "balance": 5000,
            }

    def test_a_long_account_number_gives_its_last_four_digits(self) -> None:
        template = _template(
            [f"حساب: 0105{n}2345678\nبرداشت: 5,000 ریال" for n in range(3)], kind="transfer_out"
        )

        found = _read(template, "حساب: 020999884321\nبرداشت: 1,000 ریال")

        assert found is not None
        assert found["last4"] == "4321"

    def test_a_number_the_llm_recognizes(self) -> None:
        messages = [f"00100112{n}45678\nمبلغ:5,000+\nکد رهگیری: 7788{n}" for n in range(3)]

        template = _template(messages, ACCOUNT)

        found = _read(template, "00200299884567\nمبلغ:9,000-\nکد رهگیری: 123456")
        assert found == {
            "last4": "4567",
            "amount": 9000,
            "direction": "debit",
            "reference": "123456",
        }

    @pytest.mark.parametrize(
        ("usual", "odd"),
        [
            ("بانک ملت", "سلام دوست"),
            ("بانک ملت", "بانـــــــــک ملت"),
            ("بانک ملت", "بانک * ! ملت"),
            ("برداشت از", "بَرداشت ... از"),
            ("مبلغ: ", "مبلغ: (#) "),
            ("2,840,000 ریال", "2٬840٬000 ريال"),
            ("2,840,000 ریال", "2,840,000 تومان"),
        ],
    )
    def test_what_only_one_device_writes_does_not_change_it(self, usual: str, odd: str) -> None:
        same = [POS.format(shop) for shop in ("اسنپ فود", "کافه لمیز", "ایرانسل")] * 4

        template = _template(
            [POS.format("شاتل").replace(usual, odd), *same, same[0]], WORDING, MERCHANT
        )

        assert template.pattern == _template(same, WORDING, MERCHANT).pattern

    def test_a_name_that_every_device_masked_is_free_text(self) -> None:
        text = "انتقال <AMOUNT> ریال از طرف <NAME> مانده <BALANCE> ریال"
        rows = rows_of([Member(text, _who(n)) for n in range(K)])

        for meaning, name in ((PERSON, {"counterparty": "مریم رضایی"}), (WORDING, {})):
            reading = Reading("transfer_in", "credit", {open_places(rows)[0]: meaning})
            template = build(rows, reading, K)

            message = "انتقال 9,000 ریال از طرف مریم رضایی مانده 50,000 ریال"
            assert template.read(message) == {
                "amount": 9000,
                "direction": "credit",
                "balance": 50_000,
                **name,
            }

    def test_free_text_everywhere_is_no_template(self) -> None:
        """Each one multiplies the time a phone needs for a message that does not match."""
        rows = rows_of(
            [
                Member("خرید <AMOUNT> ریال " + " کد ".join(["<TEXT>"] * 5) + " حساب 1", _who(n))
                for n in range(K)
            ]
        )
        places = open_places(rows)

        with pytest.raises(NoTemplateError, match="free text"):
            build(rows, Reading("other", "debit", {places[4]: MERCHANT}), K)


class TestAmounts:
    def test_toman_becomes_rial(self) -> None:
        template = _template([f"خرید {n},000 تومان" for n in (12, 480, 9)])

        assert _read(template, "خرید 25,000 تومان") == {"amount": 250_000, "direction": "debit"}
        assert _read(template, "خرید 25,000 ریال") is None

    def test_one_device_cannot_change_the_unit(self) -> None:
        honest = ["خرید 12,000 ریال مانده 5,000 ریال"] * 9
        template = _template([*honest, "خرید 12,000 تومان مانده 5,000 تومان"])

        assert _read(template, "خرید 25,000 ریال مانده 1,000 ریال") == {
            "amount": 25_000,
            "direction": "debit",
            "balance": 1_000,
        }

    def test_a_unit_that_is_sometimes_left_out(self) -> None:
        template = _template(
            [
                "واریز:5,500,000\nمانده:10,090,000",
                "واریز:5,500,000 ریال\nمانده:10,090,000 ریال",
                "واریز:500ریال\nمانده:10,090,000",
            ],
            kind="transfer_in",
            direction="credit",
        )

        for message in ("واریز:9,000\nمانده:1,000", "واریز:9,000ریال\nمانده:1,000 ریال"):
            assert _read(template, message) == {
                "amount": 9000,
                "direction": "credit",
                "balance": 1000,
            }

    def test_a_unit_behind_the_sign(self) -> None:
        for unit, rials in ((" ریال", 1), ("ریال", 1), (" تومان", 10), ("تومان", 10)):
            template = _template([f"مبلغ: 5,000{sign}{unit}" for sign in "+-+"], kind="other")

            assert _read(template, f"مبلغ: 2,000-{unit}") == {
                "amount": 2000 * rials,
                "direction": "debit",
            }
            other = "ریال" if rials == 10 else "تومان"
            assert _read(template, f"مبلغ: 2,000- {other}") is None

    def test_a_unit_in_another_place(self) -> None:
        template = _template(
            ["برداشت (ریال): 5,000", "برداشت (ريال) : 5,000", "برداشت(ریال):5,000"]
        )

        assert _read(template, "برداشت (ریال): 2,000") == {"amount": 2000, "direction": "debit"}
        with pytest.raises(NoTemplateError, match="amount"):
            _template(["برداشت (تومان): 5,000"] * 3)

    def test_a_sign_that_touches_no_number(self) -> None:
        """A pattern that ignores it would take money out for money in."""
        for message in ("انتقال {} 5,000 ریال", "انتقال 5,000 ریال {}"):
            for signs in ("+-+", "+++"):
                with pytest.raises(NoTemplateError, match="amount"):
                    _template([message.format(sign) for sign in signs])

    def test_toman_that_the_phone_took_away_with_the_digits(self) -> None:
        """Another number in the message still shows it."""
        template = _template(["برداشت 5,000تومان مانده 9,000 تومان"] * 3)

        found = _read(template, "برداشت 2,000تومان مانده 1,000 تومان")
        assert found == {"amount": 20_000, "direction": "debit", "balance": 10_000}
        assert _read(template, "برداشت 2,000ریال مانده 1,000 تومان") is None

    def test_persian_thousands_separators(self) -> None:
        template = _template(["خرید ۱۲٬۰۰۰ ریال", "خرید ۱٬۲۵۰٬۰۰۰ ریال", "خرید ۵۰۰ ریال"])

        assert _read(template, "خرید ۳٬۴۰۰٬۰۰۰ ریال") == {
            "amount": 3_400_000,
            "direction": "debit",
        }

    @pytest.mark.parametrize(
        "amount", ["1.250.000", "1.250.000 ریال", "1/250/000 ریال", "1 250 000", "1 250 000 ریال"]
    )
    def test_an_amount_that_no_engine_can_read(self, amount: str) -> None:
        for message in (f"مبلغ: {amount} برداشت", f"{amount} برداشت شد"):
            with pytest.raises(NoTemplateError, match="amount"):
                _template([message] * 3, *([WORDING] if message.endswith("شد") else []))

    def test_an_amount_with_its_start_masked_as_a_time(self) -> None:
        with pytest.raises(NoTemplateError, match="amount"):
            _template(["برداشت از **12:45،500 ريال"] * 3)

    @pytest.mark.parametrize("unit", ["ریال", ""])  # the phone takes the first one away
    def test_two_numbers_with_nothing_but_a_space_between_them(self, unit: str) -> None:
        message = f"مانده: 9,000,000{unit} 5,000+{unit}"

        found = _read(_template([message] * 3, direction="unclear"), message)

        assert found == {"balance": 9_000_000, "amount": 5000, "direction": "credit"}

    def test_an_amount_at_the_start_is_read_from_its_first_digit(self) -> None:
        """These phones had small amounts, and nobody saw that the bank writes dots."""
        template = _template(["500 ریال برداشت"] * 3)

        assert _read(template, "9,000 ریال برداشت") == {"amount": 9000, "direction": "debit"}
        assert _read(template, "1.250.000 ریال برداشت") is None

    def test_a_message_without_an_amount_is_not_worth_asking_about(self) -> None:
        with pytest.raises(NoTemplateError, match="amount"):
            open_places(rows_of(_members(["رمز پویا شما 553917 است"] * 3)))


class TestBalance:
    @pytest.mark.parametrize("between", [" ", ": ", " شما "])
    def test_behind_the_account_it_is_of(self, between: str) -> None:
        """Not 4567, which has the same label in front of it."""
        message = f"برداشت 5,000 ریال\nمانده حساب ****4567{between}9,000 ریال"
        meanings = [WORDING] * (between == " شما ")

        found = _read(_template([message] * 3, *meanings, kind="other"), message)

        assert found == {"amount": 5000, "direction": "debit", "last4": "4567", "balance": 9000}


class TestDirection:
    def test_the_sign_of_another_number(self) -> None:
        message = "انتقال 5,000 ریال {}3,000 ریال"

        template = _template([message.format(sign) for sign in "+-+"], direction="debit")

        for sign in "+-":
            found = _read(template, message.format(sign))
            assert found == {"amount": 5000, "direction": "debit"}

    @pytest.mark.parametrize("message", ["مبلغ:{}{}\nمانده:47,189,000", "مانده:1,000\n{1}{0}"])
    def test_a_sign_at_the_amount_tells_it(self, message: str) -> None:
        template = _template([message.format("5,000,000", sign) for sign in "++-"], kind="other")

        assert template.type == "from_direction"
        for sign, direction in (("+", "credit"), ("-", "debit")):
            found = _read(template, message.format("800,000", sign))
            assert found is not None
            assert (found["amount"], found["direction"]) == (800_000, direction)

    def test_a_word_and_a_sign_do_not_contradict_each_other_in_a_fixture(self) -> None:
        template = _template(["برداشت:5,000-\nمانده:47,000"] * 3, kind="transfer_out")

        fixtures = yaml.safe_load(draft(template, "bank-mellat", "0f" * 16))["fixtures"]

        assert template.type == "transfer_out"
        assert {f["expect"]["direction"] for f in fixtures} == {"debit"}

    def test_a_word_that_is_clear_needs_no_llm(self) -> None:
        template = _template(["واریز 5,000 ریال"] * 3, kind="transfer_out", direction="unclear")

        assert _read(template, "واریز 1,000 ریال") == {"amount": 1000, "direction": "credit"}
        assert template.type == "other"  # not «transfer_out» of money that came in

    def test_when_the_llm_reads_the_opposite_nothing_is_proposed(self) -> None:
        """Money booked the wrong way is worse than a message nobody can read."""
        with pytest.raises(NoTemplateError, match="direction"):
            _template(["واریز 5,000 ریال"] * 3, kind="transfer_out", direction="debit")

    def test_a_word_that_is_not_clear_is_left_to_the_llm(self) -> None:
        for word in ("انتقال", "پرداخت"):
            for direction, kind in (("debit", "transfer_out"), ("credit", "transfer_in")):
                template = _template([f"{word} 5,000 ریال"] * 3, kind=kind, direction=direction)

                found = _read(template, f"{word} 1,000 ریال")
                assert found == {"amount": 1000, "direction": direction}
                assert template.type == kind

    def test_the_llm_contradicts_itself(self) -> None:
        """It read «دریافت وجه از خودپرداز» as cash from a machine, and as money in."""
        with pytest.raises(NoTemplateError, match="direction"):
            _template(["دریافت 5,000 ریال"] * 3, kind="atm", direction="credit")

    def test_a_refund_is_money_in_although_it_says_purchase(self) -> None:
        template = _template(["برگشت خرید 5,000 ریال"] * 3, kind="refund", direction="credit")

        assert _read(template, "برگشت خرید 1,000 ریال") == {"amount": 1000, "direction": "credit"}

    @pytest.mark.parametrize(
        ("message", "right", "wrong"),
        [
            ("مبلغ 5,000 ریال از حساب شما وصول شد", "debit", "credit"),
            ("مبلغ 5,000 ریال از کارت ****1234 شما کم شد", "debit", "credit"),
            ("مبلغ 5,000 ریال به حساب شما منظور شد", "credit", "debit"),
            ("برگشت خرید 5,000 ریال به کارت شما", "credit", "debit"),
        ],
    )
    def test_whose_account_it_was(self, message: str, right: str, wrong: str) -> None:
        """Of a cheque that was cashed from the account, the LLM said four times «credit»."""
        meanings = [WORDING] * len(open_places(rows_of(_members([message] * 3))))

        found = _read(_template([message] * 3, *meanings, direction="unclear"), message)

        assert found is not None
        assert found["direction"] == right
        with pytest.raises(NoTemplateError, match="direction"):
            _template([message] * 3, *meanings, direction=wrong)

    def test_from_one_account_of_the_user_to_another(self) -> None:
        message = "انتقال 5,000 ریال از حساب شما به کارت شما"

        with pytest.raises(NoTemplateError, match="direction"):
            _template([message] * 3, WORDING, WORDING, direction="unclear")

    def test_nothing_says_which_way(self) -> None:
        with pytest.raises(NoTemplateError, match="direction"):
            _template(["انتقال 5,000 ریال"] * 3, kind="other", direction="unclear")


class TestYaml:
    def _yaml(self, template: Template, cluster: str = "0f" * 16) -> str:
        return draft(template, "bank-mellat", cluster)

    def _pos(self) -> Template:
        return _template(
            [POS.format(shop) for shop in ("اسنپ فود", "کافه لمیز", "ایرانسل")], WORDING, MERCHANT
        )

    def test_it_is_one_template_in_the_catalogs_format(self) -> None:
        template = self._pos()

        found = yaml.safe_load(self._yaml(template))

        assert re.fullmatch(r"bank-mellat\.[a-z_]+\.v[0-9]+", found.pop("id"))
        fixtures = found.pop("fixtures")
        assert found == {
            "bank_id": "bank-mellat",
            "channel": "any",
            "priority": 200,
            "pattern": template.pattern,
            "fields": {
                "amount": {"group": "amount", "normalize": ["strip_separators"]},
                "direction": {"group": "dir", "map": {"برداشت": "debit"}},
                "last4": {"group": "card_last"},
                "merchant": {"group": "merchant", "normalize": ["trim"]},
                "balance": {"group": "balance", "normalize": ["strip_separators"]},
            },
            "type": "purchase",
        }
        assert len(fixtures) == 3
        assert set(fixtures[0]["expect"]) == {
            "amount_minor",
            "direction",
            "last4",
            "merchant_text",
            "balance_after_minor",
        }

    def test_two_formats_of_a_bank_get_two_names(self) -> None:
        template = self._pos()

        names = {
            yaml.safe_load(self._yaml(template, hashlib.sha256(bytes([n])).hexdigest()[:32]))["id"]
            for n in range(50)
        }

        assert len(names) == 50

    def test_the_fixtures_are_invented(self) -> None:
        text = self._yaml(self._pos())

        for real in ("اسنپ", "لمیز", "ایرانسل", "4567", "2,840,000", "425,660,000"):
            assert real not in text
        assert "کافه نمونه" in text
        assert "1405/10/11" in text  # the whole message, also what no field is read from

    def test_the_fixtures_show_the_ways_it_is_written(self) -> None:
        template = _template(
            ["واریز:5,000\nمانده:10,000", "واریز: 5,000 ریال\nمانده: 10,000 ریال"] * 2,
            kind="transfer_in",
            direction="credit",
        )

        inputs = [f["input"] for f in yaml.safe_load(self._yaml(template))["fixtures"]]

        assert sum("ریال" in text for text in inputs) in {1, 2}

    def test_money_in_and_out_both_get_a_fixture(self) -> None:
        template = _template(["مبلغ:5,000+\nمانده:47,000"] * 3, kind="other")

        fixtures = yaml.safe_load(self._yaml(template))["fixtures"]

        assert {f["expect"]["direction"] for f in fixtures} == {"debit", "credit"}

    def test_invisible_characters_can_be_seen(self) -> None:
        template = _template(["خرید\u200f 5,000 ریال\u200f از حساب 1234"] * 3)

        text = self._yaml(template)

        assert "\u200f" not in text
        assert "\\u200f" in text
        assert yaml.safe_load(text)["pattern"] == template.pattern

    def test_spaces_that_only_one_engine_takes_for_spaces(self) -> None:
        """RE2 knows the ASCII ones. The banks write others."""
        template = _template(["بانک\u00a0ملت خرید\u202f5,000 ریال"] * 3, WORDING)

        fixtures = yaml.safe_load(self._yaml(template))["fixtures"]

        assert "بانک ملت خرید 1,250,000 ریال" in [f["input"] for f in fixtures]

    @pytest.mark.parametrize("odd", ["\U000e0041", "\U0001f4b3", "\uffff", "\x85", '"', "\\"])
    def test_any_character_comes_back_from_the_yaml(self, odd: str) -> None:
        text = f"خرید {odd} <AMOUNT> ریال"
        rows = rows_of([Member(text, _who(n)) for n in range(K)])
        template = build(rows, Reading("purchase", "debit", {}), K)

        assert yaml.safe_load(self._yaml(template))["pattern"] == template.pattern

    def test_a_long_message_is_cut_to_what_is_read(self) -> None:
        tail = "\n" + "اطلاعات بیشتر در سایت بانک و شعبه های ما " * 8
        template = _template(["خرید 5,000 ریال مانده 9,000 ریال" + tail] * 3, WORDING)

        text = self._yaml(template)

        assert len(text.encode()) <= MAX_BYTES
        assert "سایت" not in text

    def test_too_long_for_the_studio(self) -> None:
        head = "اطلاعیه بانک برای شما مشتری گرامی این پیام " * 9
        template = _template([head + "خرید 5,000 ریال مانده 9,000 ریال"] * 3, WORDING)

        with pytest.raises(NoTemplateError, match="long"):
            self._yaml(template)

    def test_a_bank_without_a_proper_id(self) -> None:
        with pytest.raises(NoTemplateError, match="bank"):
            draft(self._pos(), "Bank Mellat", "0f" * 16)


class TestConfidence:
    def _confidence(self, messages: Sequence[str], *meanings: Meaning) -> float:
        rows = rows_of(_members(messages))
        reading = Reading("purchase", "debit", dict(zip(open_places(rows), meanings, strict=True)))
        return confidence(rows, reading, K)

    def test_it_grows_with_the_devices_that_agree(self) -> None:
        shops = ["اسنپ فود", "کافه لمیز", "ایرانسل"]

        three = self._confidence([POS.format(shop) for shop in shops], WORDING, MERCHANT)
        twelve = self._confidence([POS.format(shop) for shop in shops * 4], WORDING, MERCHANT)

        assert three == pytest.approx(4 / 5)
        assert twelve == pytest.approx(13 / 14)

    def test_it_falls_when_a_device_counts_in_another_unit(self) -> None:
        rial, toman = "خرید 5,000 ریال", "خرید 5,000 تومان"

        assert self._confidence([rial, rial, rial, rial, toman]) == pytest.approx(5 / 7)
        assert self._confidence([toman, toman, rial, rial, rial]) == pytest.approx(4 / 7)

    def test_it_falls_when_the_others_do_not_predict_a_device(self) -> None:
        """Wording that only looks fixed: without the third device nobody would know."""
        same = "خرید 5,000 ریال نوع اینترنتی موجودی 9,000 ریال"
        other = same.replace("اینترنتی", "حضوری")

        assert self._confidence([same, same, other], WORDING) == pytest.approx(3 / 5)


class TestPrivacy:
    def test_words_of_fewer_than_k_devices_are_nowhere(self) -> None:
        """The gate does not know every name. This one reaches the cluster."""
        name = "شهربانو"
        messages = [f"خرید 5,000 ریال {who} مانده 9,000 ریال" for who in (name, name, "پرویزخان")]
        template = _template(messages, WORDING)

        assert name not in template.pattern
        assert name not in draft(template, "bank-mellat", "0f" * 16)

    def test_a_format_below_k_gives_nothing(self) -> None:
        with pytest.raises(NoTemplateError, match="devices"):
            _template(["خرید 5,000 ریال"] * 2)


_SAID = ("برداشت", "واریز", "خرید", "مبلغ", "مانده", "کارت", "حساب", "از", "به", "پذیرنده")
_NAMES = ("بانک", "کافه", "لمیز", "(ونک)", "ریال", "تومان")
_SIGNS = (":", "\n", "،", "****", "+", "-", "*", "[", "\\")
_MASKED = ("<AMOUNT>", "<AMOUNT> ریال", "<CARD>", "<DATE>", "<TIME>", "<IBAN>", "<PHONE>", "<NAME>")
_NUMBERS = ("<NUM>", "<NUM>,<NUM>", "<NUM>.<NUM>", "<NUM>/<NUM>", "<TEXT>", "<BALANCE>", "<FEE>")
_WORDS = st.sampled_from((*_SAID, *_NAMES, *_SIGNS, *_MASKED, *_NUMBERS))
_ANYTHING = st.lists(_WORDS, max_size=7).map(" ".join)
_MESSAGE = st.one_of(
    st.tuples(_ANYTHING, st.just("<AMOUNT> ریال"), _ANYTHING).map(" ".join),
    st.tuples(_ANYTHING, _ANYTHING).map(" ".join),
)


@given(_MESSAGE, st.lists(st.sampled_from(Meaning), min_size=12, max_size=12))
def test_whatever_comes_out_follows_the_rules(text: str, meanings: list[Meaning]) -> None:
    """Crafted skeletons may give no template, but never one that an engine would refuse or
    that does not get its own fixtures right."""
    rows = rows_of([Member(text, _who(n)) for n in range(K)])
    try:
        places = open_places(rows)
        reading = Reading("other", "debit", dict(zip(places, meanings, strict=False)))
        template = build(rows, reading, K)
        made = yaml.safe_load(draft(template, "bank-x", "ab" * 16))
    except NoTemplateError:
        return

    lint_pattern(made["pattern"])
    for fixture in made["fixtures"]:
        found = template.read(fixture["input"])
        assert found is not None
        assert found["amount"] == fixture["expect"]["amount_minor"] > 0
        assert found["direction"] == fixture["expect"]["direction"]
