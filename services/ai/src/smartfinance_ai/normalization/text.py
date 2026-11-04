"""Persian-aware text normalization.

``normalize_text`` keeps text human-readable (it is what we show in prompts and
logs). It only removes variation that carries no meaning:

- Unicode compatibility forms (Arabic presentation forms, full-width Latin)
- Arabic vs Persian letter variants (ي/ى → ی, ك → ک, ...)
- Persian and Arabic-Indic digits → ASCII
- diacritics, tatweel, bidi and other invisible control characters
- repeated whitespace and zero-width non-joiners
"""

import re
import unicodedata

ZWNJ = "‌"

_LETTER_MAP = str.maketrans(
    {
        "ي": "ی",  # ARABIC YEH → FARSI YEH
        "ى": "ی",  # ALEF MAKSURA → FARSI YEH
        "ك": "ک",  # ARABIC KAF → KEHEH
        "ة": "ه",  # TEH MARBUTA → HEH
        "ۀ": "ه",  # HEH WITH YEH ABOVE → HEH
        "أ": "ا",  # ALEF WITH HAMZA ABOVE → ALEF
        "إ": "ا",  # ALEF WITH HAMZA BELOW → ALEF
        "ٱ": "ا",  # ALEF WASLA → ALEF
        "ؤ": "و",  # WAW WITH HAMZA → WAW
    }
)

_DIGIT_MAP = str.maketrans(
    {
        **{chr(0x06F0 + i): str(i) for i in range(10)},  # Extended Arabic-Indic (Persian)
        **{chr(0x0660 + i): str(i) for i in range(10)},  # Arabic-Indic
        "٫": ".",  # ARABIC DECIMAL SEPARATOR
        "٬": ",",  # ARABIC THOUSANDS SEPARATOR
    }
)

# Harakat, superscript alef, Quranic marks, and tatweel.
_DIACRITICS = re.compile("[ً-ٰٟۖ-ۭـ]")
# LRM/RLM, ZWJ, bidi embeddings and isolates, BOM, soft hyphen.
_INVISIBLE = re.compile("[​‍-‏‪-‮⁦-⁩﻿­]")
_SPACES = re.compile(r"\s+")
# ZWNJ is only meaningful between two letters; elsewhere (or repeated) it is noise.
_ZWNJ_RUNS = re.compile(f"{ZWNJ}+")
_ZWNJ_EDGE = re.compile(rf"(?<!\w){ZWNJ}|{ZWNJ}(?!\w)")


def normalize_digits(text: str) -> str:
    """Convert Persian and Arabic-Indic digits and separators to ASCII."""
    return text.translate(_DIGIT_MAP)


def normalize_text(text: str) -> str:
    """Canonical, still readable form of ``text``. Idempotent."""
    text = unicodedata.normalize("NFKC", text)
    text = text.translate(_LETTER_MAP)
    text = normalize_digits(text)
    text = _DIACRITICS.sub("", text)
    text = _INVISIBLE.sub("", text)
    text = _ZWNJ_RUNS.sub(ZWNJ, text)
    text = _ZWNJ_EDGE.sub("", text)
    text = _SPACES.sub(" ", text)
    return text.strip()
