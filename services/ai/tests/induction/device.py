"""What the device sends: a port of ``SkeletonBuilder`` (apps/mobile, 018 T031).

Tests feed it invented messages, so the service is tested on what it really receives and not
on tidy skeletons written by hand. ``test_device.py`` holds it to the shared vectors.
"""

import re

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


def device_skeleton(message: str) -> str | None:
    """``None`` when the device keeps the message to itself."""
    if any(word in message for word in _DROPPED):
        return None
    for pattern, placeholder in _STEPS:
        message = pattern.sub(placeholder, message)
    # A unit written right behind the digits goes with them: «۵۰۰ریال» is one placeholder.
    message = _AMOUNT.sub(lambda m: "<AMT>" + "".join(re.findall(r"[ \t].*", m[0])[:1]), message)
    return _NUMBER.sub("<NUM>", message)
