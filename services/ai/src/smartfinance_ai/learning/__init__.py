"""Learning from user corrections: votes, k-anonymous promotion (architecture §7.4)."""

from smartfinance_ai.learning.feedback import (
    Conflict,
    DictionaryChange,
    Feedback,
    FeedbackAggregator,
    InMemoryLearningStore,
    LearningStore,
    Outcome,
    PromotionRecord,
    SubmitResult,
)

__all__ = [
    "Conflict",
    "DictionaryChange",
    "Feedback",
    "FeedbackAggregator",
    "InMemoryLearningStore",
    "LearningStore",
    "Outcome",
    "PromotionRecord",
    "SubmitResult",
]
