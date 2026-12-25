"""Short-lived cache for voice-label answers.

Resolving one phrase costs a speech recognition call and an LLM call, and the same
phrase is asked twice more often than it looks: the user mishears the confirmation
sheet and taps again, the app retries after a dropped connection, someone repeats
themselves because the first answer scrolled away. None of that should be paid for
twice.

The key is a digest, never the phrase. A transcript is a person talking about their
own money, so what is kept is a SHA-256 of it together with the shortlist it was
asked against; the phrase itself cannot be read back out of the key. The cached
*value* does hold the transcript, because the app shows the user what was heard, so
the TTL is deliberately short - minutes, not hours.

Everything that can change the answer is in the key: the rows offered (their ids,
amounts and label sources), the user's day (so «دیروز» does not resolve against
yesterday's cache), the taxonomy version, and a namespace carrying the prompt and
model identity. A prompt change therefore invalidates the cache instead of serving
answers the current prompt would not give.

The cache never turns a refusal into a match or the other way round: a hit returns
the stored outcome unchanged, with only the provenance level rewritten to say the
answer came from here (INV-6).
"""

import hashlib
import threading
import time
from collections import OrderedDict
from collections.abc import Callable, Sequence
from dataclasses import replace
from datetime import datetime

from smartfinance_ai.voice.types import Candidate, VoiceLabelResult

# A phrase repeated within this window is the same question. Past it, the ledger has
# probably moved on.
DEFAULT_TTL_S = 300.0
DEFAULT_MAX_ENTRIES = 512

CACHE_LEVEL = "cache"


def result_key(
    *,
    namespace: str,
    transcript: str,
    candidates: Sequence[Candidate],
    now: datetime,
    taxonomy_version: int,
) -> str:
    """A digest of everything that decides the answer.

    Row order does not change the answer, so the rows are sorted: the same shortlist
    in a different order is the same question.
    """
    rows = sorted(
        f"{c.row_id}:{c.amount_minor}:{c.label_source}:{c.merchant_display}" for c in candidates
    )
    material = "\u0000".join(
        [
            namespace,
            str(taxonomy_version),
            # The user's own day, not the instant: two phrases a minute apart are the
            # same question, and the day is what day words resolve against.
            now.date().isoformat(),
            transcript.strip(),
            *rows,
        ]
    )
    return hashlib.sha256(material.encode("utf-8")).hexdigest()


class VoiceResultCache:
    """Bounded LRU with per-entry expiry. Safe to share across event loops."""

    def __init__(
        self,
        *,
        max_entries: int = DEFAULT_MAX_ENTRIES,
        ttl_s: float = DEFAULT_TTL_S,
        clock: Callable[[], float] = time.monotonic,
    ) -> None:
        self._max_entries = max_entries
        self._ttl_s = ttl_s
        self._clock = clock
        self._data: OrderedDict[str, tuple[float, VoiceLabelResult]] = OrderedDict()
        self._lock = threading.Lock()

    def __len__(self) -> int:
        return len(self._data)

    def get(self, key: str) -> VoiceLabelResult | None:
        with self._lock:
            found = self._data.get(key)
            if found is None:
                return None
            expires_at, result = found
            if self._clock() >= expires_at:
                del self._data[key]
                return None
            self._data.move_to_end(key)
        # The row and the label are the stored ones; only the provenance changes, so a
        # reader can tell a cached answer from a fresh one.
        return replace(result, level=CACHE_LEVEL)

    def put(self, key: str, result: VoiceLabelResult) -> None:
        with self._lock:
            self._data[key] = (self._clock() + self._ttl_s, result)
            self._data.move_to_end(key)
            while len(self._data) > self._max_entries:
                self._data.popitem(last=False)

    def clear(self) -> None:
        with self._lock:
            self._data.clear()
