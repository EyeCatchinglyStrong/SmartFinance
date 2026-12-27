"""Spoken phrase → a proposal to label one transaction (feature 022, ADR-0017).

The order of work: recognize the audio, scrub the transcript, read it literally,
shortlist the user's rows, then ask the LLM which row the phrase means. The LLM is what
makes a loose phrase work — "دیروز یه چیزی حدود صد و بیست اسنپ شدم" names no row and no
exact amount — and the deterministic matcher is what answers when the LLM is down, over
budget, or returns something unusable.

Safety properties:
- Candidate rows are the device's own, scrubbed on the device, used for this request
  only: nothing here stores or logs them (INV-1, INV-3).
- The answer schema restricts the chosen row to an enum of this request's refs and the
  category to taxonomy ids, so the model cannot invent either. Answers are re-validated.
- Refs are request-local (``r0``, ``r1``, …); device row ids never reach the model.
- The transcript, and each row's merchant and note, go through the PII gate before they
  reach a prompt (INV-2). The device scrubs them too; this does not rely on it.
- Nothing is written. The result is a proposal, and one that replaces a label the user
  set themselves says so (INV-6 provenance travels with it).
"""

import asyncio
import json
import logging
from collections.abc import Sequence, Set
from dataclasses import replace
from datetime import datetime
from typing import Any

from smartfinance_ai.knowledge import Taxonomy
from smartfinance_ai.llm import CompletionRequest, LlmGateway, LlmUnavailableError, Message
from smartfinance_ai.observability.metrics import PII_GATE_HITS
from smartfinance_ai.privacy import Stage, redact
from smartfinance_ai.prompts import load_prompt
from smartfinance_ai.voice import matcher
from smartfinance_ai.voice.cache import VoiceResultCache, result_key
from smartfinance_ai.voice.merchants import CatalogMerchantResolver, MerchantResolution
from smartfinance_ai.voice.transcribe import (
    DEFAULT_LOCALE,
    SttError,
    Transcriber,
    Transcript,
    vocabulary_prompt,
)
from smartfinance_ai.voice.types import (
    Candidate,
    LabelSource,
    Proposal,
    VoiceLabelResult,
    VoiceOutcome,
)
from smartfinance_ai.voice.utterance import RIALS_PER_TOMAN, ParsedUtterance, parse

logger = logging.getLogger(__name__)

MAX_CANDIDATES = 25
MAX_TRANSCRIPT_CHARS = 300
# How many rows the LLM is shown. The shortlist is already ranked.
LLM_CANDIDATES = 12
# A proposal from the deterministic matcher alone is a guess about a loose phrase.
DETERMINISTIC_CONFIDENCE = 0.55
NONE_REF = "none"


class VoiceLabelError(ValueError):
    """The request cannot be answered at all. The caller reports INVALID_ARGUMENT."""


def _ref(index: int) -> str:
    return f"r{index}"


def _answer_schema(refs: Sequence[str], category_ids: Sequence[str]) -> dict[str, Any]:
    return {
        "type": "object",
        "properties": {
            "ref": {"type": "string", "enum": [*refs, NONE_REF]},
            "alternatives": {"type": "array", "items": {"type": "string", "enum": list(refs)}},
            "merchant": {"type": "string"},
            "category_id": {"type": "string", "enum": ["", *category_ids]},
            "confidence": {"type": "number"},
            "reason_fa": {"type": "string"},
        },
        # Strict structured output requires every property to be required; optional
        # answers are expressed as an empty string or an empty list, not as an absent
        # key. A schema that leaves a property out of "required" does not come back as
        # a 400 from the gateway, it hangs until the timeout.
        "required": [
            "ref",
            "alternatives",
            "merchant",
            "category_id",
            "confidence",
            "reason_fa",
        ],
        "additionalProperties": False,
    }


def _as_toman(amount_minor: int) -> int:
    """Minor units are Rials; people speak and read Toman (INV-7: integers only)."""
    return amount_minor // RIALS_PER_TOMAN


class VoiceLabelResolver:
    def __init__(
        self,
        taxonomy: Taxonomy,
        merchants: CatalogMerchantResolver,
        *,
        transcriber: Transcriber | None = None,
        gateway: LlmGateway | None = None,
        vocabulary: str = "",
        prompt_major: int = 1,
        cache: VoiceResultCache | None = None,
        taxonomy_version: int = 0,
        timeout_s: float = 22.0,
    ) -> None:
        self._taxonomy = taxonomy
        self._merchants = merchants
        self._transcriber = transcriber
        self._gateway = gateway
        self._vocabulary = vocabulary
        self._cache = cache
        self._taxonomy_version = taxonomy_version
        self._timeout_s = timeout_s
        self._prompt = load_prompt("voice_label", prompt_major)
        self._category_ids = [c.id for c in taxonomy]

    @property
    def stt_available(self) -> bool:
        return self._transcriber is not None

    async def resolve(
        self,
        *,
        candidates: Sequence[Candidate],
        now: datetime,
        audio: bytes | None = None,
        mime_type: str = "",
        locale: str = DEFAULT_LOCALE,
        transcript: str = "",
    ) -> VoiceLabelResult:
        self._validate(candidates, audio, transcript)
        # One limit for everything that waits on somebody else's server: recognition, its
        # fallback model, the LLM and its retries.
        deadline = asyncio.get_running_loop().time() + self._timeout_s

        stt_model_id = ""
        if not transcript:
            heard = await self._hear(audio or b"", mime_type, locale, deadline)
            transcript, stt_model_id = heard.text, heard.model_id

        clean = self._scrub(transcript)
        parsed = parse(clean)
        if not parsed.usable:
            return VoiceLabelResult(
                transcript=clean, outcome=VoiceOutcome.NOT_UNDERSTOOD, stt_model_id=stt_model_id
            )

        # Off the event loop: a name the dictionary lacks is embedded and searched for.
        merchant = await asyncio.to_thread(self._merchants.resolve, parsed.merchant_text)
        shortlist = self._shortlist(candidates, parsed, now)
        if not shortlist:
            return VoiceLabelResult(
                transcript=clean,
                outcome=VoiceOutcome.NOT_FOUND,
                spoken_amount_minor=parsed.amount_minor,
                spoken_merchant_text=parsed.merchant_text,
                stt_model_id=stt_model_id,
            )

        # Cached from here on: everything above is cheap, and the transcript and the
        # shortlist are what the key is made of.
        key = self._cache_key(clean, candidates, now)
        if key is not None and self._cache is not None:
            hit = self._cache.get(key)
            if hit is not None:
                # The recognizer still ran if audio was sent, so its model id belongs to
                # this answer rather than to the one that was cached.
                return replace(hit, stt_model_id=stt_model_id or hit.stt_model_id)

        named = await asyncio.to_thread(self._rows_naming, merchant, parsed, shortlist)
        exact = self._exact_pointer(parsed, shortlist, named)
        chosen = await self._ask_llm(clean, parsed, shortlist, now, deadline)
        if chosen is None:
            result = self._deterministic(clean, parsed, merchant, shortlist, stt_model_id, exact)
        else:
            result = self._from_llm(
                clean, parsed, merchant, shortlist, chosen, stt_model_id, named, exact
            )
        # A deterministic answer is the fallback for an LLM that was unreachable; caching
        # it would keep serving the worse answer after the gateway recovers.
        if key is not None and self._cache is not None and result.level == "llm":
            self._cache.put(key, result)
        return result

    async def _hear(self, audio: bytes, mime_type: str, locale: str, deadline: float) -> Transcript:
        if self._transcriber is None:
            raise SttError("speech recognition is not configured")
        try:
            async with asyncio.timeout_at(deadline):
                return await self._transcriber.transcribe(
                    audio,
                    mime_type,
                    locale=locale,
                    vocabulary=self._vocabulary or vocabulary_prompt([]),
                )
        except TimeoutError as exc:
            raise SttError("speech recognition took too long") from exc

    def _cache_key(
        self, transcript: str, candidates: Sequence[Candidate], now: datetime
    ) -> str | None:
        if self._cache is None:
            return None
        return result_key(
            # The prompt's own ref, so a prompt bump invalidates every cached answer
            # rather than serving one the current prompt would not give.
            namespace=self._prompt.ref,
            transcript=transcript,
            candidates=candidates,
            now=now,
            taxonomy_version=self._taxonomy_version,
        )

    # ---------------------------------------------------------------- input

    def _validate(
        self, candidates: Sequence[Candidate], audio: bytes | None, transcript: str
    ) -> None:
        if not audio and not transcript.strip():
            raise VoiceLabelError("send audio or a transcript")
        if len(candidates) > MAX_CANDIDATES:
            raise VoiceLabelError(f"at most {MAX_CANDIDATES} candidates, got {len(candidates)}")
        seen: set[str] = set()
        for c in candidates:
            if not c.row_id:
                raise VoiceLabelError("every candidate needs a row_id")
            if c.row_id in seen:
                raise VoiceLabelError(f"duplicate row_id {c.row_id!r}")
            if c.amount_minor <= 0:
                raise VoiceLabelError(f"candidate {c.row_id!r} has a non-positive amount")
            seen.add(c.row_id)

    def _rows_naming(
        self,
        merchant: MerchantResolution,
        parsed: ParsedUtterance,
        shortlist: Sequence[Candidate],
    ) -> frozenset[str]:
        """Ids of the rows whose merchant already is the spoken one. Blocking."""
        if not merchant.merchant_key:
            return frozenset()
        keys = {parsed.merchant_text: merchant.merchant_key}
        for row in shortlist:
            if row.merchant_display and row.merchant_display not in keys:
                keys[row.merchant_display] = self._merchants.resolve(
                    row.merchant_display
                ).merchant_key
        return frozenset(
            row.row_id
            for row in shortlist
            if row.merchant_display and keys[row.merchant_display] == merchant.merchant_key
        )

    @staticmethod
    def _exact_pointer(
        parsed: ParsedUtterance, shortlist: Sequence[Candidate], named: Set[str]
    ) -> Candidate | None:
        """The one row the phrase names outright, if there is one.

        Someone who says "۱۱۵ اسنپ" when exactly one row is 115,000 Toman *and already
        says اسنپ* means that row, even though it is labelled and the ranking would
        otherwise prefer an unlabelled neighbour. Nothing is written either way: this
        only decides which row the sheet offers, and it still asks twice for a label the
        user set themselves.
        """
        if parsed.amount_minor is None:
            return None
        hits = [c for c in shortlist if c.amount_minor == parsed.amount_minor and c.row_id in named]
        return hits[0] if len(hits) == 1 else None

    @staticmethod
    def _is_no_op(row: Candidate, parsed: ParsedUtterance, named: Set[str]) -> bool:
        """Labelling this row with the spoken merchant would change nothing.

        Only judged when an amount was heard: then the shortlist is the amount window and
        every row in it is a real alternative. Without an amount the shortlist is the
        whole recent window, and overruling the model there would be a blind guess.
        """
        return parsed.amount_minor is not None and row.row_id in named

    @staticmethod
    def _first_change(shortlist: Sequence[Candidate], named: Set[str]) -> Candidate | None:
        """The best-ranked row in the amount window that the label would actually change."""
        return next((c for c in shortlist if c.row_id not in named), None)

    def _scrub(self, transcript: str) -> str:
        redacted = redact(transcript[:MAX_TRANSCRIPT_CHARS])
        for kind, count in redacted.counts().items():
            PII_GATE_HITS.labels(Stage.VOICE, kind).inc(count)
        return redacted.text.strip()

    def _shortlist(
        self, candidates: Sequence[Candidate], parsed: ParsedUtterance, now: datetime
    ) -> list[Candidate]:
        """Rows worth showing the model: the amount window when an amount was heard,
        otherwise the day window, most recent first.

        A day word narrows the window, but only while that leaves something. "دیروز" said
        about a transaction two days old is the kind of slip the feature exists to absorb:
        the row comes back in the shortlist with its ``days_ago``, and the model weighs it.
        """
        if parsed.amount_minor is not None:
            found = matcher.match(
                candidates,
                amount_minor=parsed.amount_minor,
                now=now,
                days_back_from=parsed.days_back_from,
                days_back_to=parsed.days_back_to,
            )
            if found or parsed.days_back_to is None:
                return found
            return matcher.match(candidates, amount_minor=parsed.amount_minor, now=now)
        window = matcher.eligible(
            candidates,
            amount_minor=None,
            now=now,
            days_back_from=parsed.days_back_from,
            days_back_to=parsed.days_back_to,
        )
        return sorted(window, key=lambda c: -c.occurred_at.timestamp())

    # ---------------------------------------------------------------- llm

    async def _ask_llm(
        self,
        transcript: str,
        parsed: ParsedUtterance,
        shortlist: Sequence[Candidate],
        now: datetime,
        deadline: float,
    ) -> dict[str, Any] | None:
        if self._gateway is None:
            return None
        shown = list(shortlist[:LLM_CANDIDATES])
        refs = [_ref(i) for i in range(len(shown))]
        rows = [
            {
                "ref": ref,
                "amount_toman": _as_toman(c.amount_minor),
                "days_ago": max((now - c.occurred_at).days, 0),
                "merchant": self._scrub(c.merchant_display) if c.merchant_display else "",
                "note": self._scrub(c.note) if c.note else "",
                "category": c.category_id,
                "labelled_by": str(c.label_source),
            }
            for ref, c in zip(refs, shown, strict=True)
        ]
        system = self._prompt.system.format(categories=", ".join(self._category_ids))
        user = self._prompt.user.format(
            said=json.dumps(transcript, ensure_ascii=False),
            heard_amount=(
                "null" if parsed.amount_minor is None else _as_toman(parsed.amount_minor)
            ),
            candidates=json.dumps(rows, ensure_ascii=False, indent=1),
        )
        request = CompletionRequest(
            messages=(Message("system", system), Message("user", user)),
            json_schema=_answer_schema(refs, self._category_ids),
            schema_name="voice_label",
            max_output_tokens=200,
        )
        try:
            async with asyncio.timeout_at(deadline):
                result = await self._gateway.complete(request)
        except (LlmUnavailableError, TimeoutError):
            logger.info("voice labelling fell back to the deterministic matcher")
            return None
        answer = dict(result.data)
        answer["_refs"] = refs
        answer["_model_id"] = result.model_id
        return answer

    def _from_llm(
        self,
        transcript: str,
        parsed: ParsedUtterance,
        merchant: MerchantResolution,
        shortlist: Sequence[Candidate],
        answer: dict[str, Any],
        stt_model_id: str,
        named: Set[str],
        exact: Candidate | None = None,
    ) -> VoiceLabelResult:
        refs: list[str] = answer["_refs"]
        by_ref = dict(zip(refs, shortlist, strict=False))
        picked = by_ref.get(str(answer.get("ref", NONE_REF)))
        if exact is not None:
            if picked is None or picked.row_id != exact.row_id:
                # The phrase named this row's amount and its merchant; that outranks a guess.
                picked = exact
                answer = {**answer, "reason_fa": self._exact_reason(exact)}
        elif picked is not None and self._is_no_op(picked, parsed, named):
            instead = self._first_change(shortlist, named)
            if instead is not None:
                picked = instead
                answer = {**answer, "reason_fa": self._reason(instead, parsed)}
        if picked is None:
            return VoiceLabelResult(
                transcript=transcript,
                outcome=VoiceOutcome.NOT_FOUND,
                spoken_amount_minor=parsed.amount_minor,
                spoken_merchant_text=parsed.merchant_text,
                level="llm",
                stt_model_id=stt_model_id,
                model_id=answer["_model_id"],
                prompt_version=self._prompt.ref,
            )

        confidence = self._confidence(answer.get("confidence"))
        rows = [picked]
        for ref in answer.get("alternatives") or []:
            other = by_ref.get(str(ref))
            if (
                other is not None
                and other.row_id not in {r.row_id for r in rows}
                and not self._is_no_op(other, parsed, named)
            ):
                rows.append(other)
        proposals = tuple(
            self._proposal(row, merchant, answer, confidence if i == 0 else confidence / 2)
            for i, row in enumerate(rows)
        )
        outcome = VoiceOutcome.AMBIGUOUS if len(proposals) > 1 else VoiceOutcome.MATCHED
        return VoiceLabelResult(
            transcript=transcript,
            outcome=outcome,
            proposals=proposals,
            spoken_amount_minor=parsed.amount_minor,
            spoken_merchant_text=parsed.merchant_text,
            level="llm",
            stt_model_id=stt_model_id,
            model_id=answer["_model_id"],
            prompt_version=self._prompt.ref,
        )

    def _proposal(
        self,
        row: Candidate,
        merchant: MerchantResolution,
        answer: dict[str, Any],
        confidence: float,
    ) -> Proposal:
        spoken_name = str(answer.get("merchant") or "").strip()
        category_id = str(answer.get("category_id") or "").strip()
        if category_id and category_id not in self._taxonomy:
            category_id = ""
        return Proposal(
            row_id=row.row_id,
            merchant_key=merchant.merchant_key,
            merchant_display_fa=merchant.display_name_fa or spoken_name,
            category_id=merchant.category_id or category_id,
            confidence=confidence,
            replaces_user_label=row.label_source is LabelSource.USER,
            reason_fa=str(answer.get("reason_fa") or "").strip(),
        )

    @staticmethod
    def _confidence(raw: object) -> float:
        try:
            value = float(raw)  # type: ignore[arg-type]
        except (TypeError, ValueError):
            return DETERMINISTIC_CONFIDENCE
        return min(max(value, 0.0), 1.0)

    # ---------------------------------------------------------------- fallback

    def _deterministic(
        self,
        transcript: str,
        parsed: ParsedUtterance,
        merchant: MerchantResolution,
        shortlist: Sequence[Candidate],
        stt_model_id: str,
        exact: Candidate | None = None,
    ) -> VoiceLabelResult:
        """No LLM: the ranked matcher answers, and says when it cannot tell two rows apart."""
        if parsed.amount_minor is None:
            return VoiceLabelResult(
                transcript=transcript,
                outcome=VoiceOutcome.NOT_FOUND,
                spoken_merchant_text=parsed.merchant_text,
                level="none",
                stt_model_id=stt_model_id,
            )
        if exact is not None:
            rows, tied = [exact], False
            answer = {"merchant": merchant.display_name_fa, "reason_fa": self._exact_reason(exact)}
        else:
            tied = matcher.is_ambiguous(shortlist, parsed.amount_minor)
            rows = list(shortlist[:2]) if tied else [shortlist[0]]
            answer = {
                "merchant": merchant.display_name_fa,
                "reason_fa": self._reason(shortlist[0], parsed),
            }
        proposals = tuple(
            self._proposal(row, merchant, answer, DETERMINISTIC_CONFIDENCE) for row in rows
        )
        return VoiceLabelResult(
            transcript=transcript,
            outcome=VoiceOutcome.AMBIGUOUS if tied else VoiceOutcome.MATCHED,
            proposals=proposals,
            spoken_amount_minor=parsed.amount_minor,
            spoken_merchant_text=parsed.merchant_text,
            level="dictionary" if merchant.source == "dictionary" else "none",
            stt_model_id=stt_model_id,
        )

    @staticmethod
    def _exact_reason(row: Candidate) -> str:
        toman = f"{_as_toman(row.amount_minor):,}".replace(",", "٬")
        return f"مبلغ و نام گفته‌شده دقیقاً با این تراکنش می‌خواند: {toman} تومان"

    @staticmethod
    def _reason(row: Candidate, parsed: ParsedUtterance) -> str:
        toman = f"{_as_toman(row.amount_minor):,}".replace(",", "٬")
        state = "بدون برچسب" if row.label_source is LabelSource.NONE else "برچسب‌خورده"
        return f"نزدیک‌ترین تراکنش {state} به مبلغ گفته‌شده: {toman} تومان"
