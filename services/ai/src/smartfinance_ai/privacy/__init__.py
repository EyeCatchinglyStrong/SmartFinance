"""Second privacy wall (INV-2, architecture §8.3 and §11.3).

The device scrubs before sending, and core-api scrubs again. This package assumes both can be
wrong. ``pii_gate`` refuses a text that still holds personal data, before it is normalized,
cached, logged, or sent to an LLM. ``redact`` then takes out the numbers the gate lets through,
and is all there is for speech, which nobody could scrub before it was transcribed here.
``mask`` guards what operators read: logs and error reports.
"""

from smartfinance_ai.privacy.masking import mask, mask_fields
from smartfinance_ai.privacy.pii import (
    Finding,
    PiiKind,
    Redaction,
    holds_a_mask,
    luhn_valid,
    redact,
    strip_placeholders,
)
from smartfinance_ai.privacy.pii_gate import PersonalDataError, Stage

__all__ = [
    "Finding",
    "PersonalDataError",
    "PiiKind",
    "Redaction",
    "Stage",
    "holds_a_mask",
    "luhn_valid",
    "mask",
    "mask_fields",
    "redact",
    "strip_placeholders",
]
