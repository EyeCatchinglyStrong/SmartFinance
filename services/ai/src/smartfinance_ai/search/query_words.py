"""Words of a query that say nothing about what the money was for.

They are noise to the embedding model: «سفر پارسال چقدر خرج برداشت» is closer to cash
withdrawals than to travel until «چقدر خرج برداشت» is gone. Some of them do say which way the
money went, and that is read here too.
"""

from collections.abc import Iterable

from smartfinance_ai.search.numbers import CURRENCY_WORDS

_DEBIT = frozenset(
    {
        *("خرید", "خریدم", "خریدن", "خریدامو", "خرج", "هزینه", "مخارج", "برداشت", "پرداخت"),
        *("پرداختی", "دادم", "bought", "buy", "expense", "expenses", "paid", "pay", "payments"),
        *("purchase", "purchases", "spend", "spending", "spent"),
    }
)
_CREDIT = frozenset(
    {
        *("واریز", "واریزی", "دریافت", "دریافتی", "deposit", "deposits", "earned", "received"),
    }
)
_FILLER = frozenset(
    {
        # what is asked for
        *("تراکنش", "تراکنشا", "پول", "مبلغ", "چقدر", "چقد", "چه", "قدر", "چند", "مجموع", "جمع"),
        *("کل", "همه", "تمام", "لیست", "گزارش", "نشون", "نشان", "بده", "ببینم", "پیدا", "کن"),
        *("how", "much", "many", "show", "list", "find", "all", "total", "transactions", "money"),
        # glue
        *("از", "تا", "به", "با", "در", "تو", "توی", "و", "یا", "که", "را", "رو", "برای", "واسه"),
        *("من", "خودم", "این", "اون", "آن", "هر", "هم", "فقط", "مربوط", "بابت", "مال"),
        *("a", "and", "at", "did", "do", "for", "from", "i", "in", "me", "my", "of", "on", "or"),
        *("the", "to", "was", "were", "what", "with"),
        # what was done
        *("کردم", "کرده", "شد", "شده", "بود", "بوده", "داشتم", "دارم", "است", "رفت", "رفته"),
        # a plural or a suffix that is written apart
        *("ها", "های", "هایی", "هایم", "هام", "هامو", "ای", "ام", "م", "ی"),
    }
)
_RELATIVES = frozenset(
    {
        *("مامان", "مادر", "بابا", "پدر", "خواهر", "برادر", "همسر", "شوهر", "زن", "خانم", "آقا"),
        *("دوست", "رفیق", "بچه", "پسر", "دختر", "فامیل", "خانواده", "همکار"),
        *("mom", "dad", "friend", "friends", "wife", "husband", "brother", "sister", "family"),
    }
)
_NOISE = _DEBIT | _CREDIT | _FILLER | CURRENCY_WORDS
# Written without a space: «خریدها», «خریدهای», «خریدام».
_ENDINGS = ("هایی", "هایم", "هام", "های", "ها", "ای", "ام")
_MIN_STEM = 3


def stem(word: str) -> str:
    """``word`` without its plural ending: «رستوران‌ها», «رستورانها» → «رستوران»."""
    for ending in _ENDINGS:
        if word.endswith(ending) and len(word) - len(ending) >= _MIN_STEM:
            return word.removesuffix(ending)
    return word


def is_noise(word: str) -> bool:
    return any(w in _NOISE for w in (word, stem(word)))


def is_someone(word: str) -> bool:
    """«مامان», «دوستم»: a person, but not by name."""
    return any(w in _RELATIVES for w in (word, word.removesuffix("م"), stem(word)))


def stated_direction(words: Iterable[str]) -> str:
    """ "debit" or "credit" when the words say one of them, or empty."""
    stems = {w for word in words for w in (word, stem(word))}
    debit, credit = bool(stems & _DEBIT), bool(stems & _CREDIT)
    if debit == credit:
        return ""
    return "debit" if debit else "credit"
