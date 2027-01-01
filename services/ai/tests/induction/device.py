"""What the device sends: a port of ``SkeletonBuilder`` (apps/mobile, 018 T031).

Tests feed it invented messages, so the service is tested on what it really receives and not
on tidy skeletons written by hand. ``test_device.py`` holds it to the shared vectors.
"""

import re
import unicodedata

_DIGITS = str.maketrans("۰۱۲۳۴۵۶۷۸۹٠١٢٣٤٥٦٧٨٩", "0123456789" * 2)
_DROPPED = ("تبلیغ", "کد ورود", "OTP")
_STEPS = (
    (re.compile(r"IR[0-9]{24}"), "<IBAN>"),
    (re.compile(r"\b[0-9]{16}\b"), "<CARD>"),
    (re.compile(r"\b09[0-9]{9}\b"), "<PHONE>"),
    (re.compile(r"[0-9]{4}/[0-9]{2}/[0-9]{2}"), "<DATE>"),
    (re.compile(r"[0-9]{2}:[0-9]{2}(?::[0-9]{2})?"), "<TIME>"),
)
_AMOUNT = re.compile(r"[0-9,]+\s*(?:ریال|تومان|IRR)")
_NUMBER = re.compile(r"[0-9]+")


def ascii_digits(message: str) -> str:
    """Both template engines do this to a message first. Separators stay what they are."""
    return message.translate(_DIGITS)


def device_skeleton(message: str) -> str | None:
    """``None`` when the device keeps the message to itself."""
    if any(word in message for word in _DROPPED):
        return None
    message = ascii_digits(message)
    for pattern, placeholder in _STEPS:
        message = pattern.sub(placeholder, message)
    # A unit written right behind the digits goes with them: «۵۰۰ریال» is one placeholder.
    message = _AMOUNT.sub(lambda m: "<AMT>" + "".join(re.findall(r"[ \t].*", m[0])[:1]), message)
    skeleton = _NUMBER.sub("<NUM>", message)
    return None if any(unicodedata.category(ch)[0] == "N" for ch in skeleton) else skeleton
