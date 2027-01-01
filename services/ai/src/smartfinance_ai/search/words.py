"""The words of a query, and the text that is left when some of them are used up.

The date and money readers work on single words. What they do not use goes to the embedding
model, which needs it as it was written: «قهوه‌های» and not «قهوه های».
"""

import re
from collections.abc import Set
from dataclasses import dataclass

from smartfinance_ai.normalization import normalize_text
from smartfinance_ai.normalization.text import ZWNJ
from smartfinance_ai.search.numbers import separate_numbers

_WORD = re.compile(
    r"\d{4}[/-]\d{1,2}[/-]\d{1,2}(?!\d)"  # 1405/07/01
    r"|\d+(?:[.,/]\d+)*"  # 200, 200,000, 1.5, 1/5
    r"|[^\W\d_]+"
)


@dataclass(frozen=True, slots=True)
class Words:
    texts: tuple[str, ...]
    # True for a word that follows the one before it without a space.
    glued: tuple[bool, ...]

    def without(self, used: Set[int]) -> str:
        """The text of the words whose positions are not in ``used``."""
        text = ""
        for i, word in enumerate(self.texts):
            if i not in used:
                joined = self.glued[i] and i - 1 not in used
                text += (ZWNJ if joined else " ") + word
        return text.strip(f" {ZWNJ}")


def split_words(text: str) -> Words:
    clean = separate_numbers(normalize_text(text).casefold())
    matches = list(_WORD.finditer(clean))
    return Words(
        texts=tuple(m.group() for m in matches),
        glued=tuple(clean[m.start() - 1 : m.start()] == ZWNJ for m in matches),
    )
