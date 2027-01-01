"""The gate in front of ``ai.template_skeletons`` (018 T018, FR-021)."""

import logging

import pytest
from hypothesis import given
from hypothesis import strategies as st
from prometheus_client import REGISTRY

from smartfinance_ai.induction import pii_gate_skeleton as gate
from smartfinance_ai.induction.placeholders import PLACEHOLDERS
from smartfinance_ai.privacy import PiiKind
from smartfinance_ai.privacy.given_names import GIVEN_NAMES
from tests.induction.catalog_messages import catalog_messages
from tests.induction.test_device import VECTORS
from tests.privacy.redteam import RedTeamCase, red_team
from tests.timing import assert_linear

SKELETON = "بانک ملت\nبرداشت از حساب ****<NUM>\nمبلغ: <AMT> ریال\nمانده: <AMT> ریال"


def _hits(kind: str) -> float:
    labels = {"stage": "skeleton", "kind": kind}
    return REGISTRY.get_sample_value("pii_gate_hits_total", labels) or 0.0


class TestWhatPasses:
    @pytest.mark.parametrize("vector", VECTORS, ids=lambda v: v["id"])
    def test_every_skeleton_the_device_may_send(self, vector: dict[str, str]) -> None:
        if vector["expected"] != "drop":
            assert gate.findings(vector["expected"]) == ()

    def test_every_catalog_message_whose_values_the_device_masked(self) -> None:
        """Refused are the ones with digits the device missed, and with the customer's name."""
        passed = {m.template_id for m in catalog_messages() if not gate.findings(m.skeleton)}
        refused = [m.skeleton for m in catalog_messages() if gate.findings(m.skeleton)]

        assert {m.template_id for m in catalog_messages()} - passed == {
            "blubank.transfer_debit.v1",
            "blubank.transfer_debit_round.v1",
            "blubank.transfer_credit.v1",
        }
        assert all("عزیز" in text or any(ch.isdigit() for ch in text) for text in refused)

    @pytest.mark.parametrize(
        ("written", "read"),
        [
            ("مبلغ <AMT> در <DATE> <TIME>", "مبلغ <AMOUNT> در <DATE> <TIME>"),
            ("مبلغ [مبلغ] مانده [مانده]", "مبلغ <AMOUNT> مانده <BALANCE>"),
            ("[مبلغ] به [كارت] در [تاريخ]", "<AMOUNT> به <CARD> در <DATE>"),
            ("[مبلغ] [ساعت] [کد] [نام] [متن]", "<AMOUNT> <TIME> <NUM> <NAME> <TEXT>"),
            ("{amount} {card} {account}", "<AMOUNT> <CARD> <ACCOUNT>"),
            ("{balance} {merchant} {date} {time}", "<BALANCE> <MERCHANT> <DATE> <TIME>"),
        ],
    )
    def test_three_spellings_of_one_vocabulary(self, written: str, read: str) -> None:
        assert gate.admit(written) == read

    def test_everything_but_the_placeholders_stays_as_it_was_sent(self) -> None:
        # A template has to match the message as the bank writes it, Arabic letters included.
        text = "واريز پول به كارت‌ شما\nمبلغ:  <AMT>\u200f ريال"

        assert gate.admit(text) == text.replace("<AMT>", "<AMOUNT>")

    def test_reading_it_twice_changes_nothing(self) -> None:
        once = gate.admit(SKELETON)
        assert once is not None
        assert gate.admit(once) == once

    @pytest.mark.parametrize(
        "text",
        [
            "مشتری گرامی، مبلغ <AMT> ریال واریز شد",
            "مشتري عزيز <AMT> ریال",
            "انتقال به نام <NAME> مبلغ <AMT> ریال",
            "واریز از طرف [نام] مبلغ <AMT>",
            "آقای <NAME> مبلغ <AMT>",
        ],
    )
    def test_wording_around_a_masked_name(self, text: str) -> None:
        assert gate.findings(text) == ()


class TestWhatIsRefused:
    @pytest.mark.parametrize("case", red_team(), ids=lambda c: f"{c.kind}-{c.text[:24]}")
    def test_every_red_team_string_inside_a_skeleton(self, case: RedTeamCase) -> None:
        assert gate.admit(f"{SKELETON}\n{case.text}") is None

    @pytest.mark.parametrize("digit", ["5", "۵", "٥", "५", "５", "𝟓", "²", "⑤", "Ⅳ", "½"])
    def test_a_single_digit_of_any_script(self, digit: str) -> None:
        assert gate.findings(f"{SKELETON} {digit}") == (PiiKind.DIGIT_RUN,)

    @pytest.mark.parametrize(
        "text",
        [
            "<سارا>",
            "[محمدی]",
            "{password}",
            "<6037>",
            "<amt>",
            "<<AMT>>",
            "<AMT",
            "AMT>",
            "[<NUM>]",
            "<AMT >",
            "<>",
        ],
    )
    def test_brackets_around_anything_but_a_known_placeholder(self, text: str) -> None:
        assert gate.UNKNOWN_PLACEHOLDER in gate.findings(f"{SKELETON} {text}")

    @pytest.mark.parametrize("name", sorted(GIVEN_NAMES))
    def test_every_name_of_the_lexicon_wherever_it_stands(self, name: str) -> None:
        assert gate.findings(f"خرید {name} <AMT> ریال") == (PiiKind.PERSON_NAME,)

    @pytest.mark.parametrize(
        "name", ["علي", "عَلی", "ع\u200dلی", "علی\u200cرضا", "«علی»", "علی،", "علـــی", "(سارا)"]
    )
    def test_other_ways_to_write_a_name(self, name: str) -> None:
        assert gate.findings(f"خرید {name} <AMT> ریال") == (PiiKind.PERSON_NAME,)

    @pytest.mark.parametrize(
        "text",
        [
            "آرمیتا عزیز، <AMT> ریال از حساب شما پرید",
            "خانم راستگو <AMT> ریال",
            "جناب آقای نیک‌پور مبلغ <AMT>",
            "سرکار خانم راستگو <AMT>",
            "راستگوی گرامی <AMT>",
            "به نام راستگو مبلغ <AMT>",
        ],
    )
    def test_a_name_the_lexicon_does_not_know(self, text: str) -> None:
        assert gate.findings(text) == (PiiKind.PERSON_NAME,)

    @pytest.mark.parametrize("text", ["فردا ساعت چند میای", "", "  \n ", "کارت <CARD> در <DATE>"])
    def test_a_text_without_an_amount_is_not_a_masked_transaction(self, text: str) -> None:
        assert gate.findings(text) == (gate.FREE_TEXT,)


class TestSource:
    """The bank and the sender arrive next to the text and are stored with it."""

    @pytest.mark.parametrize("bank_id", ["bank-mellat", "blubank", "unknown", "bank_24"])
    @pytest.mark.parametrize(
        "sender_id",
        [
            "BankMellat",
            "B.Saderat",
            "+98200033",
            "+989000258",
            "30008528000000",
            "com.bmi.bam",
            "بانک ملت",
        ],
    )
    def test_banks_and_their_numbers(self, bank_id: str, sender_id: str) -> None:
        assert gate.admit_source(bank_id, sender_id)

    @pytest.mark.parametrize(
        "sender_id",
        [
            "09120000000",
            "+98 912 000 0000",
            "00989120000000",
            "۰۹۱۲۰۰۰۰۰۰۰",
            "9120000000",
            "x" * 65,
        ],
    )
    def test_a_personal_number_is_not_a_bank(self, sender_id: str) -> None:
        assert not gate.admit_source("bank-mellat", sender_id)

    @pytest.mark.parametrize("case", red_team(), ids=lambda c: f"{c.kind}-{c.text[:24]}")
    def test_every_red_team_string_as_the_sender(self, case: RedTeamCase) -> None:
        assert not gate.admit_source("bank-mellat", case.text)

    @pytest.mark.parametrize(
        "sender_id", ["سارا احمدی", "Ali 6037990000000006", "به نام راستگو", "\u200b"]
    )
    def test_a_sender_is_read_like_any_text(self, sender_id: str) -> None:
        assert not gate.admit_source("bank-mellat", sender_id)

    @pytest.mark.parametrize(
        "bank_id", ["Bank Mellat", "سارا", "6037990000000006", "a1234", "-", "b" * 65]
    )
    def test_a_bank_id_is_a_short_slug(self, bank_id: str) -> None:
        assert not gate.admit_source(bank_id, "BankMellat")


class TestCounting:
    def test_a_hit_is_counted_by_kind_and_logged_without_the_text(
        self, caplog: pytest.LogCaptureFixture
    ) -> None:
        before = {k: _hits(k) for k in (PiiKind.DIGIT_RUN, PiiKind.PERSON_NAME)}

        with caplog.at_level(logging.WARNING):
            assert gate.admit("سارا <AMT> ریال 4821") is None

        assert _hits(PiiKind.DIGIT_RUN) == before[PiiKind.DIGIT_RUN] + 1
        assert _hits(PiiKind.PERSON_NAME) == before[PiiKind.PERSON_NAME] + 1
        assert [r.getMessage() for r in caplog.records] == ["pii gate blocked a text"]
        assert "4821" not in str(caplog.records[0].__dict__)
        assert "سارا" not in str(caplog.records[0].__dict__)

    def test_a_refused_source_is_counted_too(self) -> None:
        before = _hits(PiiKind.PHONE)

        assert not gate.admit_source("bank-mellat", "09120000000")

        assert _hits(PiiKind.PHONE) == before + 1

    def test_what_passes_is_not_counted(self) -> None:
        before = REGISTRY.get_sample_value(
            "pii_gate_hits_total", {"stage": "skeleton", "kind": "x"}
        )

        assert gate.admit(SKELETON) is not None

        assert (
            REGISTRY.get_sample_value("pii_gate_hits_total", {"stage": "skeleton", "kind": "x"})
            == before
        )


_PIECES = st.one_of(
    st.sampled_from(
        ["<AMT>", "<NUM>", "<CARD>", "[مبلغ]", "{amount}", "مانده", "برداشت", "\n", ":"]
    ),
    st.sampled_from(["<", ">", "[", "]", "{", "}", "<AMT", "سارا", "علی", "IR", "۵", "٣", "1"]),
    st.text(max_size=8),
)


@given(st.lists(_PIECES, max_size=12).map(" ".join))
def test_whatever_passes_holds_placeholders_and_words_only(text: str) -> None:
    admitted = gate.admit(text)

    if admitted is not None:
        assert gate.admit(admitted) == admitted
        rest = admitted
        for placeholder in PLACEHOLDERS:
            rest = rest.replace(placeholder, " ")
        assert not any(ch.isnumeric() for ch in rest)
        assert not set(rest) & set("<>[]{}")
        assert not {"سارا", "علی"} & set(rest.split())


@pytest.mark.parametrize(
    "unit", ["<", "[", "<AMT>", "<AMT", "عزیز ", "آقای ", "ا", "به نام ", "{a}"]
)
def test_crafted_text_takes_linear_time(unit: str) -> None:
    assert_linear(gate.findings, unit)
