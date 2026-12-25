import pytest

from smartfinance_ai.voice.utterance import SpokenScale, parse


class TestAmount:
    @pytest.mark.parametrize(
        ("transcript", "expected"),
        [
            ("۱۲۰ اسنپ", 1_200_000),
            ("120 اسنپ", 1_200_000),
            ("صد و بیست اسنپ", 1_200_000),
            ("صد و بیست هزار تومان اسنپ", 1_200_000),
            ("۱۲۳۵۰۰ تومان اسنپ", 1_235_000),
            ("دو میلیون و پانصد هزار تومان دیجی کالا", 25_000_000),
            ("۱۲۰۰۰۰ ریال تاکسی", 120_000),
            ("پنجاه تومان شیر", 500_000),
            ("یه میلیون تومان اجاره", 10_000_000),
            # A small group after a millions multiplier is thousands, as it is said.
            ("۲ میلیون و ۳۵۰ دیجی کالا", 23_500_000),
            ("دو میلیون و سیصد و پنجاه هزار تومان دیجی کالا", 23_500_000),
        ],
    )
    def test_reads_the_amount_in_rials(self, transcript: str, expected: int) -> None:
        assert parse(transcript).amount_minor == expected

    def test_a_bare_number_is_thousands_of_toman(self) -> None:
        assert parse("۱۲۰ اسنپ").scale is SpokenScale.THOUSANDS_OF_TOMAN

    def test_rial_is_taken_at_face_value(self) -> None:
        assert parse("۱۲۰۰۰۰ ریال تاکسی").scale is SpokenScale.RIAL

    def test_a_phrase_with_no_number_has_no_amount(self) -> None:
        parsed = parse("قبض اینترنت شاتل")

        assert parsed.amount_minor is None
        assert parsed.scale is None

    def test_currency_is_always_rials(self) -> None:
        assert parse("۱۲۰ اسنپ").currency == "IRR"


class TestMerchant:
    @pytest.mark.parametrize(
        ("transcript", "expected"),
        [
            ("۱۲۰ اسنپ", "اسنپ"),
            ("صد و بیست تومن اسنپ گرفتم", "اسنپ"),
            ("دیروز یه چیزی حدود صد و بیست هزار تومان اسنپ شدم همون رو بزن اسنپ", "اسنپ"),
            ("اون قبض اینترنت شاتل رو دسته بندی کن", "قبض اینترنت شاتل"),
            ("۲۰۰ دیجی کالا", "دیجی کالا"),
        ],
    )
    def test_keeps_only_the_words_that_name_a_merchant(
        self, transcript: str, expected: str
    ) -> None:
        assert parse(transcript).merchant_text == expected

    def test_an_amount_alone_leaves_no_merchant(self) -> None:
        assert parse("صد و بیست تومان").merchant_text == ""


class TestDayHint:
    @pytest.mark.parametrize(
        ("transcript", "expected"),
        [
            ("دیروز ۱۲۰ اسنپ", (1, 1)),
            ("امروز ۱۲۰ اسنپ", (0, 0)),
            ("پریروز ۱۲۰ اسنپ", (2, 2)),
            ("هفته پیش ۱۲۰ اسنپ", (0, 7)),
            ("ماه پیش اجاره", (0, 31)),
        ],
    )
    def test_reads_a_relative_day(self, transcript: str, expected: tuple[int, int]) -> None:
        parsed = parse(transcript)

        assert (parsed.days_back_from, parsed.days_back_to) == expected

    def test_no_day_word_means_no_hint(self) -> None:
        parsed = parse("۱۲۰ اسنپ")

        assert parsed.days_back_from is None
        assert parsed.days_back_to is None


class TestRobustness:
    @pytest.mark.parametrize(
        "transcript",
        ["", "   ", "؟؟؟", "a" * 500, "۹" * 40, "صفر تومان", "و و و", "۰ اسنپ"],
    )
    def test_noise_never_raises_and_never_invents_an_amount(self, transcript: str) -> None:
        parsed = parse(transcript)

        assert parsed.amount_minor is None or parsed.amount_minor > 0

    def test_an_absurd_amount_is_refused(self) -> None:
        assert parse("نهصد میلیارد میلیارد تومان اسنپ").amount_minor is None

    def test_usable_needs_an_amount_or_a_merchant(self) -> None:
        assert parse("۱۲۰ اسنپ").usable
        assert parse("اسنپ").usable
        assert not parse("و و و").usable
