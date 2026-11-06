# Research: Classification Cascade (007)

## R1. Embedding serving
- **Decision**: multilingual-e5-small dense via `sentence-transformers` on CPU in a long-lived `ai-api` process (model loaded once; readiness = model loaded). Normalize embeddings (cosine). Batch encode (≤ 64). Pinned HF revision baked into the image (`HF_HUB_OFFLINE=1` at runtime, so no network). Expected ~40–80 ms per short text batch on 4 vCPU.
- **Alternatives**: ONNX/`optimum` int8 (faster, a later perf task); `multilingual-e5-small` (smaller, weaker on Persian merchant names); hosted embeddings API (sanctions, privacy).

## R2. Retrieval scoring
- Top-k = 10 by cosine on `ai.merchant_embeddings`. Category score = Σ similarity of neighbors in that category (softmax over categories with temperature τ = 0.05). Raw confidence = top category share × max similarity. Calibrated by isotonic per level (R4).

## R3. LLM gateway & prompts
- An `openai` Python SDK client pointed at `LLM_BASE_URL` (works with OpenAI, OpenRouter, vLLM, Ollama's OpenAI mode). JSON mode / `response_format` with a JSON schema whose `category_id` enum = taxonomy leaf IDs. Prompt YAML: `{id, version, system, few_shot_template, output_schema}`. Few-shot = the 5 nearest labeled merchants (RAG). Timeout 2.5 s, 1 retry on 5xx, token and cost accounting from the usage field and a price table in config.
- Fake provider: a keyword → category map built from the synonym list; deterministic confidence 0.7.

## R4. Calibration & evals
- Golden set `services/ai/evals/data/golden_v1.jsonl`: ≥ 300 items = seed merchant names with synthetic noise (typos, branch suffixes, Latin/Persian mixes, `*` codes) + 40 P2P/fee/salary + 30 unknown long-tail names labeled by two teammates (Cohen's κ reported).
- Split 60/40 fit/eval; `sklearn.isotonic.IsotonicRegression` per level → `calibration/v1.json` (breakpoints only, no sklearn at runtime). Metrics: accuracy, coverage@0.8, precision@0.8, ECE (15 bins), LLM share, latency p95.
- Runner: `python -m smartfinance_ai.evals run --provider fake|real --out reports/`. CI compares to `evals/baseline.json`.

## R5. Async messaging
- Core: `amqp091-go`, publisher confirms, outbox relay per backend-architecture §5. AI: `aio-pika` (robust connection), prefetch 16, manual ack after the DB commit, retry by republishing to TTL'd retry queues with an `x-attempt` header, DLQ after 5. CloudEvents envelope (`id`, `source`, `type` = routing key, `time`, `datacontenttype=application/json`, `traceparent`). Data = protojson of `smartfinance.events.v1` messages.
- Topology declared idempotently by core-worker at startup (`sf.events` topic exchange; queues `ai.classify.jobs`, `ai.feedback`, `ai.user_deleted`, `core.classify.results`, `core.dictionary.updated`; `.retry.10s|1m|10m`; `.dlq`).

## R6. Device queue
- WorkManager periodic `classify-sync` (30 min, network required) + foreground trigger. A batch = up to 50 distinct `merchant_key`s; responses map back by `item_id` (= `merchant_key` hash), and the results are applied to every pending transaction sharing the key.
- Backfill/large sets: one job with ≤ 500 distinct keys; poll `GET /jobs/{id}` at 2, 4, 8 … 60 s up to 10 min, then hand off to the periodic worker.

## R7. Synonyms & search normalization (M01, local search)
- `catalog/taxonomy/synonyms.fa.yaml` (sealed with this feature): leaf ID → Persian/English synonyms (قهوه، کافی‌شاپ → `food.cafe`; اسنپ، تپسی → `transport.ride_hailing`; …). Generated into the mobile asset and the AI taxonomy-embedding text.

## R8. NL search interpretation
- Steps: scrub → embed query → retrieve top 5 categories (taxonomy text = label_fa + description + synonyms, embedded at startup) + top 10 merchants → rule-based extraction of money (`\d+ (هزار|میلیون)? (تومان|ریال)`) and relative dates (deterministic Jalali calendar math from `today_jalali`) → LLM fills direction/text_terms and selects category IDs **only from the retrieved set** (constrained enum) → validate → explanation. Without the LLM: retrieval top categories with score ≥ 0.45 + rule-based parts.
