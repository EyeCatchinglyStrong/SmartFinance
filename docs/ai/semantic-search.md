# Natural-language search over the ledger

«قهوه‌های ماه پیش بالای ۲۰۰ هزار تومان» is a question about rows that exist only on the phone
(ADR-0001). So the AI service does not search anything. It turns the sentence into a **filter**,
and the app applies that filter to its own encrypted database.

Spec: [007 US5](../../specs/007-classification-cascade/spec.md), FR-038, SC-007. Code:
[`services/ai/src/smartfinance_ai/search/`](../../services/ai/src/smartfinance_ai/search/).
Contract: `KnowledgeService.InterpretLedgerQuery` in
[`knowledge.proto`](../../proto/smartfinance/ai/v1/knowledge.proto).

## What happens to a query

```mermaid
sequenceDiagram
    actor U as User
    participant App as App (ledger on the device)
    participant Core as core-api
    participant AI as ai-api
    participant V as Vectors (categories in memory, merchants in pgvector)
    participant L as LLM

    U->>App: «سفر پارسال چقدر خرج برداشت»
    App->>Core: POST /v1/search/interpret (scrubbed query, today in Jalali)
    Core->>AI: InterpretLedgerQuery
    AI->>AI: PII gate: refuse a query with personal data
    AI->>AI: Rules read dates and amounts («پارسال» is 1404-01-01 to 1404-12-29)
    AI->>AI: Catalog: categories, synonyms, kinds of business, merchant names
    alt every word is accounted for
        Note over AI: done, no model is called
    else words are left
        AI->>V: Embed the words, fetch the nearest 15 categories and close merchant names
        V-->>AI: Candidates (retrieval)
        AI->>L: The words and the candidates, answer limited to the candidates
        L-->>AI: Chosen categories or merchants, and names it does not know (generation)
        AI->>AI: Check the answer against the candidates and the query
    end
    AI-->>Core: Filter, explanation, confidence, model, prompt version, candidates
    Core-->>App: The same as JSON
    App->>App: Apply the filter to its own rows
    App-->>U: Rows, and what was understood: «سفر، سال ۱۴۰۴»
```

This is retrieval-augmented generation (RAG) with a closed answer: the LLM sees only what
retrieval found in our catalog, and its JSON schema lists those ids as the only possible values.
It cannot invent a category, a merchant it picks exists in the dictionary, and a name it reads has
to stand in the query word for word. The help assistant
(`KnowledgeService.Answer`) is the other RAG path: it answers in sentences, from the help
articles, with citations.

| Step | Reads | Why there |
|---|---|---|
| Rules (`jalali_ranges.py`, `money_phrases.py`) | «سه ماه اخیر», «از ۵ تا ۱۲ آبان», «بالای دو و نیم میلیون», Persian or Latin digits, Toman or Rial | Arithmetic is exact in code and unreliable in an LLM. The LLM never sees these words |
| Catalog (`interpreter.py`) | labels, [`synonyms.fa.yaml`](../../catalog/taxonomy/synonyms.fa.yaml), the merchant dictionary | Free and instant. Answers 62% of the labeled queries alone |
| Retrieval (`semantic.py`) | `multilingual-e5-small` vectors, hubness-corrected (CSLS) | Finds «لاته» near cafés without the word being listed |
| LLM (`prompts/search.v1.toml`) | the words that are left and the candidates | Knows that «شام بیرون با بچه‌ها» is a restaurant, and that «شیدا» in «کافه شیدا» is a name |

Without the LLM (turned off, over budget, down, or slower than `SF_AI_SEARCH_TIMEOUT_S`) the
nearest categories are the answer, with a confidence of 0.6 instead of 0.9.

### How the parts of a filter combine

A row has to pass **every** part. Too many rows can be narrowed down, but no rows look like a
broken search, so a part that is uncertain or repeats another one is left out:

- Merchants, or names to search for in the text, or categories, never a mix. «اشتراک فیلیمو» is the
  merchant Filimo. «اسنپ و رستوران» is two categories, because no row is both.
- A kind of business («تاکسی») is its category. A name from the catalog («اسنپ») is a merchant, with
  every spelling that bank messages use. A name the catalog does not know («شیدا», «موسوی») is
  searched as text: the user wants that one, and all cafés would bury it.
- Each list holds alternatives: a row needs one of the merchants, one of the categories.
- The category decides the direction. A merchant alone sets none: a refund from it counts too.

## Keyword search against semantic search

The same queries through the keyword search this replaces (categories whose labels or synonyms
share the most words with the query) and through the new path. Measured on 2027-01-01,
`gpt-5.4-mini` as the LLM.

| | keyword (old) | semantic, no LLM | semantic with LLM |
|---|---|---|---|
| Right categories, labeled queries, held-out split (37) | 51.4% | 86.5% | 97.3% |
| Right category, queries worded by an LLM for 45 categories (135) | 36.3% | 72.6% | 85.2% |
| A shop or person the catalog does not know: its name is searched (46) | - | 21.7% | 97.8% |

Ranking categories only (`make eval-search`, 36 held-out queries): the right category is among the
first three for 76.9% with keywords and 92.3% with vectors, and 70.0% against 90.0% for
paraphrases that avoid the listed words.

The whole filter on the labeled held-out split:

| | no LLM | with LLM (three runs, same result) |
|---|---|---|
| dates, amounts | 100% | 100% |
| categories | 86.5% | 97.3% |
| merchants | 100% | 97.3% |
| direction | 94.6% | 100% |
| words to search for | 94.6% | 100% |
| every part of the filter right | 83.8% | 97.3% |
| median / p95 time | 0 / 9 ms | 1 / 1,353 to 1,501 ms |

SC-007 asks for 85% on categories and 90% on dates.

**Read these with care.**

- The labeled set is small, and the author of the rules wrote it. 100% on dates and amounts says
  that the rules do what they were written for.
- So further tests let the LLM do the wording. For dates and amounts it was asked for 50 date
  ranges and 32 amounts, eight phrasings each, in three batches. Each batch was scored before the
  rules were fixed for what it had missed: 118 of 144, 112 of 128, and 119 of 128 dates, and 82 of
  96, 74 of 80, and 78 of 80 amounts. Many of the misses say something else than what was asked
  for, such as «بهمن ۱۴۰۲» for "last year".
- The 135 queries for categories and the 46 with names were not used to change anything. First
  batches of both were. They led to 15 candidates instead of 6, labels with their parent
  («سفر › بلیت»), the `generic` mark in the merchant seed, and the search for unknown names.
- Most misses among the 135 are labels that overlap. Netflix is a subscription and streaming, and
  with the LLM it is now searched by name, which counts as a miss here.
- The held-out split was scored three times: 100%, then 97.3% twice with a different miss (q37,
  q35), after each of the changes above. Neither miss was looked into.

## Run it

```bash
make ai-eval-search                       # both search evals, no LLM, as in CI
cd services/ai && uv run smartfinance-ai eval-ledger-search --split holdout   # LLM if SF_AI_LLM_* is set
```

CI runs them without an LLM and fails below 80% on categories or 90% on dates. The first is under
the 85% of SC-007 on purpose: the int8 embedding model scores borderline queries differently on the
CI runner, and one query is 2.7 points.

## Privacy and cost

- The query is scrubbed on the device and again in core-api. The PII gate **refuses** one that
  still holds personal data. Queries are never logged or stored; the log line has counts only.
- The ledger never leaves the phone. Neither the service nor the LLM learns what the search found.
- One short LLM call at most, for the 38% of labeled queries with words the catalog does not know.

## Known limits

- A first and a last name together («واریز از علی ...») are personal data, so the gate refuses the
  query. The app's own text search finds that row without the network.
- Without the LLM an unknown name gets the nearest category, and so does small talk.
- One range and one amount per query: «مهر و دی» becomes the whole span between them.
- The explanation is Persian only.
