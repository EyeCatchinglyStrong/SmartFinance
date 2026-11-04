"""Global knowledge: category taxonomy (ADR-0009), merchant dictionary."""

from smartfinance_ai.knowledge.taxonomy import (
    Category,
    CategoryKind,
    Taxonomy,
    TaxonomyError,
    load_taxonomy,
)

__all__ = ["Category", "CategoryKind", "Taxonomy", "TaxonomyError", "load_taxonomy"]
