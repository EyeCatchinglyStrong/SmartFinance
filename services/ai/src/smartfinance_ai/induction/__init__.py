"""Template induction: proposes parser templates for unknown SMS formats (§7.5)."""

from smartfinance_ai.induction.inducer import (
    InMemorySkeletonStore,
    SkeletonStore,
    TemplateInducer,
    TemplateProposal,
)
from smartfinance_ai.induction.lint import PatternRejectedError, lint_pattern
from smartfinance_ai.induction.skeleton import cluster, instantiate, tokens

__all__ = [
    "InMemorySkeletonStore",
    "PatternRejectedError",
    "SkeletonStore",
    "TemplateInducer",
    "TemplateProposal",
    "cluster",
    "instantiate",
    "lint_pattern",
    "tokens",
]
