"""Merchant retrieval: CPU sentence embeddings and a vector index of labeled merchants."""

from smartfinance_ai.retrieval.embedding import Embedder, OnnxEmbedder, Vectors, embedding_text
from smartfinance_ai.retrieval.index import (
    IndexEntry,
    InMemoryVectorIndex,
    Neighbour,
    VectorIndex,
    build_entries,
    index_pairs,
)
from smartfinance_ai.retrieval.model import (
    MULTILINGUAL_E5_SMALL,
    ModelFileError,
    ModelSpec,
    download_model,
    missing_files,
)

__all__ = [
    "MULTILINGUAL_E5_SMALL",
    "Embedder",
    "InMemoryVectorIndex",
    "IndexEntry",
    "ModelFileError",
    "ModelSpec",
    "Neighbour",
    "OnnxEmbedder",
    "VectorIndex",
    "Vectors",
    "build_entries",
    "download_model",
    "embedding_text",
    "index_pairs",
    "missing_files",
]
