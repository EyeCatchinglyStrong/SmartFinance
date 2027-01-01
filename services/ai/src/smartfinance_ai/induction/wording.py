"""The words bank messages are built from, after ``normalize_text``.

Only words that tell two formats apart or say what a number is. Everything else in a message,
the bank's own name included, counts as text until enough devices sent the same.
"""

MONEY_OUT = frozenset({"برداشت", "خرید", "پرداخت", "کسر", "پرید"})
MONEY_IN = frozenset({"واریز", "دریافت", "برگشت", "حقوق", "سود", "نشست"})
TRANSFER = frozenset({"انتقال", "حواله"})  # in or out, by the word that follows
DIRECTIONS = MONEY_OUT | MONEY_IN | TRANSFER

AMOUNT_LABELS = frozenset({"مبلغ"})
BALANCE_LABELS = frozenset({"مانده", "موجودی"})
FEE_LABELS = frozenset({"کارمزد"})
CARD_LABELS = frozenset({"کارت"})
ACCOUNT_LABELS = frozenset({"حساب", "سپرده"})
OTHER_LABELS = frozenset({"تاریخ", "ساعت", "زمان", "کد", "پیگیری", "ارجاع", "مرجع", "سند", "شبا"})
VALUE_LABELS = (
    AMOUNT_LABELS | BALANCE_LABELS | FEE_LABELS | CARD_LABELS | ACCOUNT_LABELS | OTHER_LABELS
)
# «فروشگاه» is missing on purpose: it is a label in one format and part of a name in the next.
MERCHANT_LABELS = frozenset({"پذیرنده", "فروش"})

# Belong to what follows them: «از حساب» is wording, «از دیجی کالا» is not.
CONNECTORS = frozenset({"از", "به", "در", "با", "و", "برای", "شماره"})

WORDING = DIRECTIONS | VALUE_LABELS | MERCHANT_LABELS | CONNECTORS | frozenset({"پایانه"})

# Never part of a shape: the device takes the unit away together with digits that touch it.
UNITS = frozenset({"ریال", "تومان", "IRR"})
