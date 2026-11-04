"""Learning from user corrections: votes, k-anonymous promotion (architecture §7.4)."""

from smartfinance_ai.learning.feedback import (
    Conflict,
    ConflictQueue,
    DictionaryChange,
    Feedback,
    FeedbackAggregator,
    InMemoryLearningStore,
    LearningStore,
    Outcome,
    PromotionRecord,
    Resolution,
    SubmitResult,
)

__all__ = [
    "Conflict",
    "ConflictQueue",
    "DictionaryChange",
    "Feedback",
    "FeedbackAggregator",
    "InMemoryLearningStore",
    "LearningStore",
    "Outcome",
    "PromotionRecord",
    "Resolution",
    "SubmitResult",
]
