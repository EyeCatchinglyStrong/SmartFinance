"""Answers questions about the app from its help articles (RAG).

Retrieval decides whether a question is in scope: nothing close enough means no LLM
call and an honest "I don't know", which keeps the assistant from becoming a general
chatbot that spends the token budget. The LLM then answers from the retrieved articles
only and must cite them; a citation to anything else is dropped, and an answer left
with no citation is not shown. If the LLM is down or slow, the top article itself is the
answer if it is a close match, since no model is left to catch a question the retrieval
threshold let through by mistake: less polished, still grounded (QA-6).

The corpus is public product documentation. No user data is involved, and a question that
holds personal data is refused before it reaches the model or the LLM.
"""

import asyncio
import json
import logging
from collections.abc import Sequence
from dataclasses import dataclass
from importlib import resources
from typing import Any

from smartfinance_ai.llm import CompletionRequest, LlmGateway, LlmUnavailableError, Message
from smartfinance_ai.privacy import Stage, pii_gate, redact
from smartfinance_ai.prompts import Prompt, load_prompt
from smartfinance_ai.retrieval import Embedder, embedding_text
from smartfinance_ai.retrieval.csls import CslsScorer

logger = logging.getLogger(__name__)

MAX_QUESTION_CHARS = 300
# On the CSLS score; chosen on the tune split of evals/datasets/help_questions_v1.jsonl.
DEFAULT_MIN_SCORE = 0.0
# With no LLM to refuse, showing an article needs a score no out-of-scope question reached.
DEFAULT_EXTRACTIVE_MIN_SCORE = 0.03
DEFAULT_TOP_K = 3


@dataclass(frozen=True, slots=True)
class HelpArticle:
    id: str
    title: str
    text: str


@dataclass(frozen=True, slots=True)
class Citation:
    doc_id: str
    title: str
    score: float


@dataclass(frozen=True, slots=True)
class Answer:
    text: str
    answered: bool
    citations: tuple[Citation, ...] = ()
    # Provenance (INV-6). Empty on an extractive answer: no model wrote it.
    model_id: str = ""
    prompt_version: str = ""
    extractive: bool = False


NOT_ANSWERED = Answer("", answered=False)


def load_articles(version: int = 1) -> list[HelpArticle]:
    resource = resources.files("smartfinance_ai.knowledge") / "data" / f"help_v{version}.jsonl"
    rows = [json.loads(line) for line in resource.read_text(encoding="utf-8").splitlines() if line]
    return [HelpArticle(row["id"], row["title"], row["text"]) for row in rows]


def _output_schema(doc_ids: Sequence[str]) -> dict[str, Any]:
    return {
        "type": "object",
        "properties": {
            "answerable": {"type": "boolean"},
            "answer": {"type": "string"},
            "citations": {"type": "array", "items": {"type": "string", "enum": list(doc_ids)}},
        },
        "required": ["answerable", "answer", "citations"],
        "additionalProperties": False,
    }


class HelpAssistant:
    def __init__(
        self,
        embedder: Embedder,
        gateway: LlmGateway,
        articles: Sequence[HelpArticle],
        *,
        min_score: float = DEFAULT_MIN_SCORE,
        extractive_min_score: float = DEFAULT_EXTRACTIVE_MIN_SCORE,
        top_k: int = DEFAULT_TOP_K,
        prompt: Prompt | None = None,
        timeout_s: float | None = None,
    ) -> None:
        if not articles:
            raise ValueError("need at least one article")
        self._embedder = embedder
        self._gateway = gateway
        self._articles = list(articles)
        self._min_score = min_score
        self._extractive_min_score = extractive_min_score
        self._top_k = top_k
        self._prompt = prompt or load_prompt("answer")
        self._timeout_s = timeout_s
        self._scorer = CslsScorer(
            embedder.embed([embedding_text(f"{a.title}. {a.text}") for a in self._articles])
        )
        self._schema = _output_schema([a.id for a in self._articles])

    def retrieve(self, question: str) -> list[tuple[HelpArticle, float]]:
        """In-scope articles for ``question``, best first. Blocking."""
        text = embedding_text(question)
        if not text:
            return []
        scores = self._scorer.scores(self._embedder.embed([text]))
        ranked = sorted(zip(self._articles, scores, strict=True), key=lambda r: r[1], reverse=True)
        return [(a, float(s)) for a, s in ranked[: self._top_k] if s >= self._min_score]

    async def answer(self, question: str) -> Answer:
        """Raises ``PersonalDataError`` for a question that holds personal data."""
        question = question[:MAX_QUESTION_CHARS]
        pii_gate.require(question, Stage.HELP)
        question = redact(question).text

        found = await asyncio.to_thread(self.retrieve, question)
        if not found:
            return NOT_ANSWERED

        try:
            async with asyncio.timeout(self._timeout_s):
                result = await self._gateway.complete(self._build_request(question, found))
        except (LlmUnavailableError, TimeoutError) as exc:
            reason = str(exc) or "deadline"
            logger.info("assistant answering without the llm", extra={"reason": reason})
            if found[0][1] < self._extractive_min_score:
                return NOT_ANSWERED
            return _extractive(found)

        by_id = {article.id: (article, score) for article, score in found}
        cited = [c for c in result.data.get("citations", []) if c in by_id]
        text = str(result.data.get("answer", "")).strip()
        if not result.data.get("answerable") or not text or not cited:
            return NOT_ANSWERED
        return Answer(
            text=text,
            answered=True,
            citations=tuple(
                Citation(doc_id, by_id[doc_id][0].title, by_id[doc_id][1])
                for doc_id in dict.fromkeys(cited)
            ),
            model_id=result.model_id,
            prompt_version=self._prompt.ref,
        )

    def _build_request(
        self, question: str, found: Sequence[tuple[HelpArticle, float]]
    ) -> CompletionRequest:
        articles = json.dumps(
            [{"id": a.id, "title": a.title, "text": a.text} for a, _ in found],
            ensure_ascii=False,
            indent=1,
        )
        user = self._prompt.user.replace("{articles}", articles).replace(
            "{question}", json.dumps(question, ensure_ascii=False)
        )
        return CompletionRequest(
            messages=(Message("system", self._prompt.system), Message("user", user)),
            json_schema=self._schema,
            schema_name="help_answer",
            max_output_tokens=400,
        )


def _extractive(found: Sequence[tuple[HelpArticle, float]]) -> Answer:
    article, score = found[0]
    return Answer(
        text=article.text,
        answered=True,
        citations=(Citation(article.id, article.title, score),),
        extractive=True,
    )
