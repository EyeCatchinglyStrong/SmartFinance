"""Second privacy wall (INV-2, architecture §8.3 and §11.3).

The device scrubs before sending. This package assumes the device can be wrong and
redacts anything identifying that still arrives, before the text is normalized,
cached, logged, or sent to an LLM. ``mask`` guards what operators read instead: logs and
error reports.
"""

from smartfinance_ai.privacy.masking import mask, mask_fields
from smartfinance_ai.privacy.pii import (
    Finding,
    PiiKind,
    Redaction,
    luhn_valid,
    redact,
    strip_placeholders,
)

__all__ = [
    "Finding",
    "PiiKind",
    "Redaction",
    "luhn_valid",
    "mask",
    "mask_fields",
    "redact",
    "strip_placeholders",
]
