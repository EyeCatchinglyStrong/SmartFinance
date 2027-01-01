"""A query about the ledger → a filter that the device applies to its own rows (007 US5).

Cheapest first, like the classification cascade (ADR-0005):

1. Rules read dates and amounts. The LLM never sees them, so it cannot get them wrong.
2. The catalog: words that are a category, a synonym, a kind of business, or a well-known
   merchant.
3. The LLM, only for words that are left. It chooses among the categories and merchants that
   retrieval found close to them (RAG), and its answer is checked against that list.

Without the LLM the closest categories are the answer, with a lower confidence.

A name the catalog does not know, of a shop or a person, is searched as text: the user wants
that one, and not every row of its kind.

A row has to pass every part of the filter, so a part that is wrong or that repeats another one
hides rows the user asked for. That is why a filter has names, or categories, and never both.

A query that holds personal data is refused. No query is logged or stored.
"""

import asyncio
import json
import logging
from collections.abc import Iterable, Sequence
from dataclasses import dataclass
from typing import Any

from smartfinance_ai.knowledge.dictionary import MerchantDictionary, seed_entries
from smartfinance_ai.knowledge.taxonomy import CategoryKind
from smartfinance_ai.llm import CompletionRequest, LlmGateway, LlmUnavailableError, Message
from smartfinance_ai.normalization import MerchantKey, merchant_key, normalize_text
from smartfinance_ai.privacy import Stage, pii_gate, redact, strip_placeholders
from smartfinance_ai.prompts import Prompt, load_prompt
from smartfinance_ai.search.jalali_ranges import DateRange, JalaliDate, describe_dates, find_dates
from smartfinance_ai.search.money_phrases import AmountRange, describe_amounts, find_amounts
from smartfinance_ai.search.query_words import is_noise, is_someone, stated_direction, stem
from smartfinance_ai.search.semantic import (
    MAX_QUERY_CHARS,
    MerchantMatch,
    SearchResult,
    SemanticSearch,
    search_terms,
)
from smartfinance_ai.search.words import split_words

logger = logging.getLogger(__name__)

# ``model_id`` of a filter that no model had a part in.
RULES = "rules"
RULES_CONFIDENCE = 0.95
LLM_CONFIDENCE = 0.9
RETRIEVAL_CONFIDENCE = 0.6
TEXT_CONFIDENCE = 0.3

DEBIT, CREDIT = "debit", "credit"
_KIND_DIRECTION = {CategoryKind.INCOME: CREDIT, CategoryKind.EXPENSE: DEBIT}
_TRANSFER_DIRECTION = {"transfer.to_person": DEBIT, "transfer.from_person": CREDIT}
# The words of the ledger screen.
_DIRECTION_TEXT = {DEBIT: "هزینه‌ها", CREDIT: "واریزها"}

_JOINERS = frozenset({"و", "یا", "and", "or"})
_MAX_PHRASE_WORDS = 4
_MAX_TEXT_TERMS = 3
# The right category is among this many for 98.5% of queries the LLM itself worded for every
# category, and among the first 6 for 93%.
_CATEGORIES_OFFERED = 15
_MERCHANTS_OFFERED = 10


@dataclass(frozen=True, slots=True)
class LedgerFilter:
    category_ids: tuple[str, ...] = ()
    merchants: tuple[MerchantMatch, ...] = ()
    direction: str = ""
    dates: DateRange | None = None
    amounts: AmountRange | None = None
    text_terms: tuple[str, ...] = ()

    @property
    def is_empty(self) -> bool:
        return self == LedgerFilter()


@dataclass(frozen=True, slots=True)
class Interpretation:
    filter: LedgerFilter
    explanation_fa: str
    confidence: float
    model_id: str
    prompt_version: str = ""
    retrieved_ids: tuple[str, ...] = ()


@dataclass(frozen=True, slots=True)
class _Merchant:
    """One business and every way its name is written in bank messages."""

    names: tuple[str, ...]
    category_id: str
    score: float = 1.0

    @property
    def name(self) -> str:
        return self.names[0]

    def matches(self) -> list[MerchantMatch]:
        return [
            MerchantMatch(merchant_key(name), name, self.category_id, self.score)
            for name in self.names
        ]


@dataclass(frozen=True, slots=True)
class _Reading:
    """What the catalog knows about the words of a query."""

    category_ids: tuple[str, ...]
    merchants: tuple[_Merchant, ...]
    # Words that nothing accounts for.
    left: tuple[str, ...]

    def is_complete(self, things: int) -> bool:
        """Whether the words need no model: all are known, and they belong together."""
        if self.left:
            return False
        meanings = {*self.category_ids, *(m.category_id for m in self.merchants)}
        return things > 1 or len(meanings) <= 1 or not self.category_ids


@dataclass(frozen=True, slots=True)
class _Choice:
    category_ids: tuple[str, ...] = ()
    merchants: tuple[_Merchant, ...] = ()
    direction: str = ""
    text_terms: tuple[str, ...] = ()


class LedgerQueryInterpreter:
    def __init__(
        self,
        search: SemanticSearch,
        dictionary: MerchantDictionary,
        gateway: LlmGateway,
        *,
        prompt: Prompt | None = None,
        timeout_s: float | None = None,
    ) -> None:
        self._search = search
        self._dictionary = dictionary
        self._taxonomy = dictionary.taxonomy
        self._gateway = gateway
        self._prompt = prompt or load_prompt("search")
        self._timeout_s = timeout_s

        self._terms = {
            merchant_key(phrase): category for phrase, category in search_terms(self._taxonomy)
        }
        self._spellings: dict[MerchantKey, tuple[str, ...]] = {}
        for merchant in seed_entries(self._taxonomy.version):
            keys = [merchant_key(name) for name in merchant.names]
            if merchant.is_generic:
                self._terms = dict.fromkeys(keys, merchant.category_id) | self._terms
            else:
                self._spellings |= dict.fromkeys(keys, merchant.names)

    async def interpret(
        self, query: str, today: JalaliDate, *, allow_llm: bool = True
    ) -> Interpretation:
        """Raises ``PersonalDataError`` for a query that holds personal data."""
        query = query[:MAX_QUERY_CHARS]
        pii_gate.require(query, Stage.SEARCH)

        # An empty word keeps the words around a date or an amount apart.
        words = split_words(query)
        dates, date_words = find_dates(words.texts, today)
        rest = ["" if i in date_words else word for i, word in enumerate(words.texts)]
        amounts, amount_words = find_amounts(rest)
        rest = ["" if i in amount_words else word for i, word in enumerate(rest)]

        reading = self._look_up(rest)
        ruled = LedgerFilter(direction=stated_direction(rest), dates=dates, amounts=amounts)
        things = 1 + sum(word in _JOINERS for word in rest)  # «اسنپ و رستوران» is two
        # «هزینه عیدی»: the catalog knows it as income, but this one was given.
        fits = self._direction(reading.category_ids) in ("", ruled.direction) or not ruled.direction
        if fits and reading.is_complete(things):
            choice = _Choice(reading.category_ids, reading.merchants)
            known = (*reading.category_ids, *_keys(reading.merchants))
            chosen = _one_kind(choice, things)
            return self._result(ruled, chosen, RULES_CONFIDENCE, RULES, "", known)

        used = date_words | amount_words
        noise = {i for i, word in enumerate(rest) if is_noise(word)}
        text = _clean(words.without(used))
        # Both: «سفر» is clearer without «چقدر خرج برداشت», «پول برگشتی» is not without «پول».
        texts = list(dict.fromkeys([text, _clean(words.without(used | noise)) or text]))
        found = await asyncio.to_thread(
            self._search.nearest, texts, _CATEGORIES_OFFERED, _MERCHANTS_OFFERED
        )
        offered = self._offer(reading, found)
        retrieved = (*offered.category_ids, *_keys(offered.merchants))

        if allow_llm and text:
            try:
                async with asyncio.timeout(self._timeout_s):
                    answer = await self._gateway.complete(self._request(text, offered))
            except (LlmUnavailableError, TimeoutError) as exc:
                reason = str(exc) or "deadline"
                logger.info("query interpreted without the llm", extra={"reason": reason})
            else:
                provenance = (answer.model_id, self._prompt.ref, retrieved)
                if not answer.data.get("about_transactions"):
                    return Interpretation(LedgerFilter(), "", 0.0, *provenance)
                chosen = _one_kind(self._checked(answer.data, offered, text), things)
                return self._result(ruled, chosen, LLM_CONFIDENCE, *provenance)

        closest = self._closest(reading, found)
        confidence = TEXT_CONFIDENCE if closest.text_terms else RETRIEVAL_CONFIDENCE
        return self._result(ruled, closest, confidence, found.model_id, "", retrieved)

    def _look_up(self, words: Sequence[str]) -> _Reading:
        """Catalog phrases among ``words``, the longest first."""
        free = [bool(word) for word in words]
        categories: dict[int, str] = {}
        merchants: dict[int, _Merchant] = {}
        for size in range(min(_MAX_PHRASE_WORDS, len(words)), 0, -1):
            for start in range(len(words) - size + 1):
                phrase = words[start : start + size]
                if not all(free[start : start + size]) or all(map(is_noise, phrase)):
                    continue
                for text in (" ".join(phrase), " ".join([*phrase[:-1], stem(phrase[-1])])):
                    key = merchant_key(text)
                    if key in self._terms:
                        categories[start] = self._terms[key]
                    elif category_id := self._dictionary.lookup(key):
                        merchants[start] = self._merchant(key, text, category_id)
                    else:
                        continue
                    free[start : start + size] = [False] * size
                    break
        return _Reading(
            category_ids=tuple(dict.fromkeys(categories[start] for start in sorted(categories))),
            merchants=tuple(dict.fromkeys(merchants[start] for start in sorted(merchants))),
            left=tuple(
                word
                for word, is_free in zip(words, free, strict=True)
                if is_free and not is_noise(word)
            ),
        )

    def _merchant(
        self, key: MerchantKey, text: str, category_id: str, score: float = 1.0
    ) -> _Merchant:
        return _Merchant(self._spellings.get(key, (text,)), category_id, score)

    def _offer(self, reading: _Reading, found: SearchResult) -> _Choice:
        """What the LLM chooses from: everything the catalog and retrieval came up with."""
        merchants = {m.name: m for m in reading.merchants}
        for match in self._search.close_merchants(found.merchants):
            key = MerchantKey(match.merchant_key)
            if key not in self._terms:
                merchant = self._merchant(key, match.text, match.category_id, match.score)
                merchants.setdefault(merchant.name, merchant)
        categories = [*reading.category_ids, *(c.category_id for c in found.categories)]
        return _Choice(tuple(dict.fromkeys(categories)), tuple(merchants.values()))

    def _request(self, text: str, offered: _Choice) -> CompletionRequest:
        payload = {
            "query": text,
            "categories": [{"id": c, "label": self._label(c)} for c in offered.category_ids],
            "merchants": [{"name": m.name, "category": m.category_id} for m in offered.merchants],
        }
        user = self._prompt.user.replace("{input}", json.dumps(payload, ensure_ascii=False))
        return CompletionRequest(
            messages=(Message("system", self._prompt.system), Message("user", user)),
            json_schema=_output_schema(offered),
            schema_name="ledger_filter",
            max_output_tokens=300,
        )

    def _label(self, category_id: str) -> str:
        """«سفر › بلیت (Travel › Tickets)»: "tickets" alone could be for a concert."""
        category = self._taxonomy.get(category_id)
        path = [self._taxonomy.get(category.parent_id)] if category.parent_id else []
        path.append(category)
        label_fa, label_en = (
            " › ".join(c.label_fa for c in path),
            " › ".join(c.label_en for c in path),
        )
        return f"{label_fa} ({label_en})"

    def _checked(self, answer: dict[str, Any], offered: _Choice, text: str) -> _Choice:
        """The LLM's choice without anything that was not offered or not in the query."""
        categories, merchants = answer.get("category_ids", []), answer.get("merchants", [])
        names = []
        for name in map(str, answer.get("names", [])):
            if category := self._terms.get(merchant_key(name)):
                categories = [*categories, category]
            elif found := self._name_in(text, name):
                names.append(found)
        direction = answer.get("direction")
        return _Choice(
            category_ids=tuple(c for c in offered.category_ids if c in categories),
            merchants=tuple(
                m
                for m in offered.merchants
                if m.name in merchants and not any(_is_part(m.name, of=name) for name in names)
            ),
            direction=direction if direction in (DEBIT, CREDIT) else "",
            text_terms=tuple(dict.fromkeys(names))[:_MAX_TEXT_TERMS],
        )

    def _name_in(self, text: str, name: str) -> str:
        """``name`` the way ``text`` writes it, without its kind («کافه»), or empty."""
        words, wanted = split_words(text), split_words(name).texts
        if all(is_noise(word) or is_someone(word) for word in wanted):
            return ""
        for start in range(len(words.texts) - len(wanted) + 1):
            if words.texts[start : start + len(wanted)] == wanted:
                end = start + len(wanted)
                while start < end - 1 and merchant_key(words.texts[start]) in self._terms:
                    start += 1
                return words.without(set(range(len(words.texts))) - set(range(start, end)))
        return ""

    def _closest(self, reading: _Reading, found: SearchResult) -> _Choice:
        """The answer without the LLM: the most certain evidence there is, and only that."""
        if reading.merchants:
            return _Choice(merchants=reading.merchants)
        close = (c.category_id for c in self._search.close(found.categories))
        if categories := reading.category_ids or tuple(close):
            return _Choice(category_ids=categories)
        return _Choice(text_terms=reading.left[:_MAX_TEXT_TERMS])

    def _result(
        self,
        ruled: LedgerFilter,
        choice: _Choice,
        confidence: float,
        model_id: str,
        prompt_version: str = "",
        retrieved_ids: tuple[str, ...] = (),
    ) -> Interpretation:
        chosen = set(choice.category_ids)
        widest = {c for c in chosen if self._taxonomy.get(c).parent_id not in chosen}
        category_ids = tuple(c.id for c in self._taxonomy if c.id in widest)
        result = LedgerFilter(
            category_ids=category_ids,
            merchants=tuple(match for m in choice.merchants for match in m.matches()),
            direction=self._direction(category_ids) or ruled.direction or choice.direction,
            dates=ruled.dates,
            amounts=ruled.amounts,
            text_terms=choice.text_terms,
        )
        if result.is_empty:
            confidence = 0.0
        text = self._explain(result, [m.name for m in choice.merchants])
        return Interpretation(result, text, confidence, model_id, prompt_version, retrieved_ids)

    def _direction(self, category_ids: Iterable[str]) -> str:
        directions = {
            _TRANSFER_DIRECTION.get(c) or _KIND_DIRECTION.get(self._taxonomy.get(c).kind, "")
            for c in category_ids
        }
        return directions.pop() if len(directions) == 1 else ""

    def _explain(self, result: LedgerFilter, merchants: Sequence[str]) -> str:
        parts = [self._taxonomy.get(c).label_fa for c in result.category_ids]
        parts += merchants
        parts += [f"«{term}»" for term in result.text_terms]
        if not parts and result.direction:
            parts.append(_DIRECTION_TEXT[result.direction])
        if result.dates:
            parts.append(describe_dates(result.dates))
        if result.amounts:
            parts.append(describe_amounts(result.amounts))
        return "، ".join(parts)


def _one_kind(choice: _Choice, things: int) -> _Choice:
    """Names, or categories: a row would have to pass both.

    ``things`` is how many the query lists. Too many rows can be narrowed down. No rows look like
    a broken search.
    """
    own = [m.category_id for m in choice.merchants]
    named = len(choice.merchants) + len(choice.text_terms)
    if choice.category_ids and named < things:
        # «اسنپ و رستوران»: every ride is more than asked, but it hides nothing.
        categories = tuple(dict.fromkeys([*choice.category_ids, *own]))
        return _Choice(category_ids=categories, direction=choice.direction)
    if choice.text_terms:
        # One of them is enough for a row. A merchant too many only looked like the name.
        merchants = choice.merchants if named <= things else ()
        spellings = [name for m in merchants for name in m.names]
        return _Choice(text_terms=(*choice.text_terms, *spellings), direction=choice.direction)
    # The other words describe the merchant: «اشتراک فیلیمو».
    return _Choice(merchants=choice.merchants, direction=choice.direction)


def _clean(text: str) -> str:
    """Without long numbers: an order or a tracking number means nothing to a model."""
    return normalize_text(strip_placeholders(redact(text).text))


def _is_part(name: str, *, of: str) -> bool:
    return f" {' '.join(split_words(name).texts)} " in f" {' '.join(split_words(of).texts)} "


def _keys(merchants: Iterable[_Merchant]) -> list[str]:
    return [merchant_key(m.name) for m in merchants]


def _output_schema(offered: _Choice) -> dict[str, Any]:
    def some_of(values: Sequence[str]) -> dict[str, Any]:
        return {"type": "array", "items": {"type": "string", "enum": list(values)}}

    properties = {
        "about_transactions": {"type": "boolean"},
        "category_ids": some_of(offered.category_ids),
        "direction": {"type": "string", "enum": [DEBIT, CREDIT, "any"]},
        "names": {"type": "array", "items": {"type": "string"}},
    }
    if offered.merchants:  # an empty enum is not valid
        properties["merchants"] = some_of([m.name for m in offered.merchants])
    return {
        "type": "object",
        "properties": properties,
        "required": list(properties),
        "additionalProperties": False,
    }
