"""Retrieval quality of the help assistant, which decides what the LLM may say.

Needs no LLM. A question with no expected article is out of scope, and retrieval must
return nothing for it, because that is what keeps the assistant from answering it.
Thresholds are chosen on the ``tune`` split; the numbers to quote are ``holdout``.
"""

import json
from collections.abc import Sequence
from dataclasses import dataclass
from pathlib import Path

from smartfinance_ai.rag import HelpAssistant
from smartfinance_ai.rag.assistant import MAX_QUESTION_CHARS


@dataclass(frozen=True, slots=True)
class HelpCase:
    id: str
    question: str
    expected: str | None
    split: str = "holdout"


@dataclass(frozen=True, slots=True)
class RagReport:
    n: int
    hit_at_1: float
    hit_at_3: float
    no_result_rate: float
    out_of_scope_answered: float
    misses: tuple[str, ...]

    def to_markdown(self) -> str:
        return "\n".join(
            [
                "| metric | value |",
                "|---|---|",
                f"| questions | {self.n} |",
                f"| right article first | {self.hit_at_1:.1%} |",
                f"| right article in top 3 | {self.hit_at_3:.1%} |",
                f"| in-scope question refused | {self.no_result_rate:.1%} |",
                f"| out-of-scope question reaches the LLM | {self.out_of_scope_answered:.1%} |",
            ]
        )


def load_help_cases(path: Path, article_ids: Sequence[str]) -> list[HelpCase]:
    cases: list[HelpCase] = []
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.strip():
            row = json.loads(line)
            if row["expected"] is not None and row["expected"] not in article_ids:
                raise ValueError(f"{row['id']}: unknown article {row['expected']}")
            cases.append(HelpCase(row["id"], row["question"], row["expected"], row["split"]))
    return cases


def evaluate_retrieval(assistant: HelpAssistant, cases: Sequence[HelpCase]) -> RagReport:
    found = {c.id: assistant.retrieve(c.question[:MAX_QUESTION_CHARS]) for c in cases}
    ids = {key: [article.id for article, _ in value] for key, value in found.items()}
    scoped = [c for c in cases if c.expected is not None]
    outside = [c for c in cases if c.expected is None]
    return RagReport(
        n=len(cases),
        hit_at_1=sum(ids[c.id][:1] == [c.expected] for c in scoped) / max(len(scoped), 1),
        hit_at_3=sum(c.expected in ids[c.id] for c in scoped) / max(len(scoped), 1),
        no_result_rate=sum(not ids[c.id] for c in scoped) / max(len(scoped), 1),
        out_of_scope_answered=sum(bool(ids[c.id]) for c in outside) / max(len(outside), 1),
        misses=tuple(c.id for c in scoped if c.expected not in ids[c.id]),
    )
