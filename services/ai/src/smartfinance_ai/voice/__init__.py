"""Voice labelling (feature 022, ADR-0015): a spoken Persian phrase becomes a
proposal to label a transaction the user already has.

The pipeline is: recognize the audio (``transcribe``), read the phrase
(``utterance``), shortlist the rows (``matcher``), then let the resolver choose
(``resolver``). Nothing is written here: the answer is a proposal the user confirms.
"""

from smartfinance_ai.voice.types import (
    Candidate,
    Direction,
    LabelSource,
    Proposal,
    VoiceLabelResult,
    VoiceOutcome,
)
from smartfinance_ai.voice.utterance import ParsedUtterance, SpokenScale, parse

__all__ = [
    "Candidate",
    "Direction",
    "LabelSource",
    "ParsedUtterance",
    "Proposal",
    "SpokenScale",
    "VoiceLabelResult",
    "VoiceOutcome",
    "parse",
]
