"""Sentence embeddings on CPU with ONNX Runtime.

The runtime needs only ``onnxruntime``, ``tokenizers``, and ``numpy``: no torch,
no transformers. Vectors are mean-pooled over real tokens and L2-normalized, so a
dot product is the cosine similarity.

Texts are run through the model one at a time. The int8 export quantizes
activations with one scale per tensor, so in a batch every text's vector depends
on the other texts (and their padding): the same merchant would score slightly
differently per request and could cross a threshold. One text per call makes a
vector a function of its text only; at merchant-name lengths it costs ~3 ms each.

Only redacted, normalized merchant text is ever embedded (INV-2).
"""

import threading
from collections import OrderedDict
from collections.abc import Sequence
from pathlib import Path
from typing import Protocol

import numpy as np
import numpy.typing as npt
from tokenizers import Tokenizer

from smartfinance_ai.normalization import normalize_text
from smartfinance_ai.privacy import strip_placeholders
from smartfinance_ai.retrieval._ort import onnxruntime as ort
from smartfinance_ai.retrieval.model import ModelFileError, ModelSpec, missing_files

Vectors = npt.NDArray[np.float32]


class Embedder(Protocol):
    @property
    def model_id(self) -> str: ...

    @property
    def dim(self) -> int: ...

    def embed(self, texts: Sequence[str]) -> Vectors:
        """One unit-length row per text, shape ``(len(texts), dim)``. Blocking."""
        ...


def embedding_text(redacted: str) -> str:
    """What gets embedded for a merchant: normalized, without PII placeholders.

    Unlike the merchant key, spacing is kept: the tokenizer needs word boundaries.
    """
    return normalize_text(strip_placeholders(redacted))


def normalize_rows(vectors: Vectors) -> Vectors:
    norms = np.linalg.norm(vectors, axis=1, keepdims=True)
    return (vectors / np.maximum(norms, 1e-12)).astype(np.float32)


class RememberingEmbedder:
    """Keeps the vectors of the last ``size`` texts: a vector depends on its text alone.

    The model is where the service spends most of its processor time, and it gets the same
    merchants twice in a row: the LLM level wants examples for those that retrieval has just
    looked at.
    """

    def __init__(self, inner: Embedder, size: int) -> None:
        self._inner = inner
        self._size = size
        self._known: OrderedDict[str, Vectors] = OrderedDict()
        self._lock = threading.Lock()

    @property
    def model_id(self) -> str:
        return self._inner.model_id

    @property
    def dim(self) -> int:
        return self._inner.dim

    def embed(self, texts: Sequence[str]) -> Vectors:
        if not texts:
            return self._inner.embed(texts)
        found: dict[str, Vectors] = {}
        with self._lock:
            for text in texts:
                if text in self._known:
                    self._known.move_to_end(text)
                    found[text] = self._known[text]
        missing = [text for text in dict.fromkeys(texts) if text not in found]
        if missing:
            new = dict(zip(missing, self._inner.embed(missing), strict=True))
            found |= new
            with self._lock:
                self._known.update(new)
                while len(self._known) > self._size:
                    self._known.popitem(last=False)
        return np.stack([found[text] for text in texts])


class OnnxEmbedder:
    def __init__(self, spec: ModelSpec, directory: Path, *, threads: int = 1) -> None:
        missing = missing_files(spec, directory)
        if missing:
            raise ModelFileError(f"model files missing in {directory}: {', '.join(missing)}")
        self._spec = spec
        self._tokenizer = Tokenizer.from_file(str(directory / spec.tokenizer.name))
        self._tokenizer.enable_truncation(spec.max_tokens)
        options = ort.SessionOptions()
        options.intra_op_num_threads = threads
        options.inter_op_num_threads = 1
        self._session = ort.InferenceSession(
            str(directory / spec.onnx.name), options, providers=["CPUExecutionProvider"]
        )
        self._inputs = {i.name for i in self._session.get_inputs()}

    @property
    def model_id(self) -> str:
        return self._spec.model_id

    @property
    def dim(self) -> int:
        return self._spec.dim

    def embed(self, texts: Sequence[str]) -> Vectors:
        if not texts:
            return np.zeros((0, self.dim), dtype=np.float32)
        return normalize_rows(np.vstack([self._embed_one(t) for t in texts]))

    def _embed_one(self, text: str) -> Vectors:
        ids = np.array([self._tokenizer.encode(self._spec.prefix + text).ids], dtype=np.int64)
        feed = {"input_ids": ids, "attention_mask": np.ones_like(ids)}
        if "token_type_ids" in self._inputs:
            feed["token_type_ids"] = np.zeros_like(ids)
        hidden = np.asarray(self._session.run(None, feed)[0], dtype=np.float32)
        return hidden.mean(axis=1).astype(np.float32)  # no padding: every token is real
