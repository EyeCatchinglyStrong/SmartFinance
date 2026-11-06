# Research: Unified Data Model (003)

## R1. Merge decisions (doc conflicts)

| Topic | features-and-scope §5 | architecture §9.2 | Decision | Why |
|---|---|---|---|---|
| Category IDs | UUID | dotted string | **Dotted string** | ADR-0009; LLM enum; stable across devices |
| User categories | none | `USER_CATEGORY` | **Keep** | ADR-0009 |
| Splits | `transaction_splits` table | `parent_id` children | **Table** | Planning decision; no double-counting |
| Status | `CONFIRMED/NEEDS_REVIEW/INTERNAL_TRANSFER/SPLIT` | `auto/needs_review/confirmed` | **Lifecycle only** + `type` + flags | Orthogonal concepts |
| Level names | L0–L4 | L0..L5 | **Named values** (data-model §6) | One vocabulary; proto mapping table |
| Sync fields | none | `version`, `updated_at`, `deleted_at` | **Keep** | Sync later without migration churn |
| Dedupe | none | `fingerprint` | **Keep** | ±3-minute dedupe (006) |
| Server user link | none | implicit | **`user_id` on replica (planned)** | ADR-0008 |
| Unparsed samples | `core` | `ai` only | **`ai`, later** | Stricter privacy; induction not in Sprint 1 |
| Delete | soft, 30-day trash | soft + purge | **Soft, 30 days** | User decision 2026-11-06; M07 re-approval |
| Card data | number masked | — | **BIN-6 + last-4 only, no holder name** | User decision 2026-11-06; INV-2 |

## R2. Device persistence (drift)

- **Decision**: drift table classes in `apps/mobile/lib/data/local/tables/*.dart`, one file per aggregate. `@DriftDatabase(tables: …)` in `app_database.dart` (from 001). `schemaVersion = 1`. Migrations use drift's `stepByStep` generated helpers with `drift_dev schema dump` snapshots committed under `apps/mobile/drift_schemas/` and `drift_dev schema generate` test helpers, so every step has a migration test (FR-025).
- **Constraints**: SQL `CHECK` constraints via `customConstraint`/`check()` on columns (amount > 0 rule, enum sets, confidence 0–1, last4 length). Partial unique indexes via `@TableIndex.sql`. The split-sum invariant cannot be a row CHECK, so it is enforced in `SplitRepository.replaceSplits(txId, splits)` inside `transaction()`, plus a debug-build trigger `BEFORE INSERT/UPDATE ON transaction_splits` that `RAISE(ABORT)` if a commit would leave the sum above the parent (sum-below is checked at the end of the repository transaction).
- **Money type**: Dart `int` is 64-bit on Android, so `IntColumn` maps to int64. Money passes through the `Money` value class (001 FR-036 formatter) at repository boundaries. A test asserts that no `RealColumn` name matches the money regex (FR-061).
- **Seed**: `make generate` converts `catalog/taxonomy/v1.yaml` → `apps/mobile/assets/catalog/taxonomy.v1.json`, and `onCreate` inserts it in one transaction.
- **Alternatives**: raw `sqflite` (no type-safe queries, no migration tooling); Isar/Hive (not relational, weak constraints).

## R3. Server migrations

- **core**: `golang-migrate` SQL files in `services/core/migrations/` (001 runner). Files: `000002_core_identity.sql` (users, devices), `000003_core_audit.sql`, `000004_core_catalog.sql` (taxonomy, template_bundles + immutability trigger), `000005_core_messaging.sql` (outbox, processed_events), `000006_seed_taxonomy_v1.sql` (generated from YAML by `make generate`, committed).
- **ai**: The same tool (`golang-migrate` CLI, language-agnostic SQL) against `services/ai/migrations/`, run as the `sf_ai` role. Locally `make ai-migrate-up` uses `go tool migrate` from the core module. In Compose, an `ai-migrate` one-shot service uses the `migrate/migrate` image pinned by digest (002 `versions.env` amendment). Files: `000001_ai_extensions.sql` (`CREATE EXTENSION IF NOT EXISTS vector` needs superuser → **moved to `scripts/db/bootstrap.sql`**, see R4), `000002_ai_merchants.sql`, `000003_ai_cache_calls.sql`, `000004_ai_feedback.sql`, `000005_ai_messaging.sql`.
- **Alternatives**: Alembic (Python-native, but ORM-centric and a second migration tool for the team); yoyo (small community).

## R4. pgvector extension and privileges

- `CREATE EXTENSION vector` requires superuser or a trusted extension. Decision: `scripts/db/bootstrap.sql` (001) creates it with `SCHEMA ai`, so the type lives in `ai` and `sf_core` can't even reference it. A 001 amendment task updates `bootstrap.sql`.
- `audit_log`: `REVOKE UPDATE, DELETE ON core.audit_log FROM sf_core`. The migration runs as `sf_core` (owner), so the owner role keeps rights. Decision: create a separate runtime role `sf_core_app` (LOGIN, member-less) with only DML grants, used by `core-api`/`core-worker`. `sf_core` (owner) is used only by `cmd/migrate`. The same split applies for `sf_ai` / `sf_ai_app`. This also satisfies rubric #58 (least-privilege app user). It changes 001 `bootstrap.sql` and 002 `.env.example` (amendment tasks).

## R5. Vector index

- **Decision**: HNSW, `vector_cosine_ops`, `m=16`, `ef_construction=64`, query-time `SET hnsw.ef_search = 40`. multilingual-e5-small dense output is 384-d, which is within pgvector's 2000-dim HNSW limit.
- **Alternatives**: IVFFlat (needs data before building lists; worse recall at small N).

## R6. Taxonomy seed generation

- **Decision**: `scripts/catalog/gen_taxonomy.py` (run via `uv run --project services/ai`) reads `catalog/taxonomy/v1.yaml`, validates it (ID regex, parent prefix, uniqueness, required fields, color token in the Receipt token list from `apps/mobile/lib/core/theme/receipt_tokens.dart` names), and writes (a) `services/core/migrations/000006_seed_taxonomy_v1.up.sql` / `.down.sql`, (b) `apps/mobile/assets/catalog/taxonomy.v1.json`, (c) `services/ai/src/smartfinance_ai/catalog/taxonomy_v1.json` (AI enum + label prompt source). All outputs are committed and covered by `check-generated` (001 FR-043). SC-005 test: the three outputs hash-match a canonical JSON.

## R7. Privacy schema scan

- **Decision**: `services/core/tests/integration/schema_privacy_test.go` queries `information_schema.columns` for schemas `core` and `ai` and fails on names matching `(?i)(^|_)(body|sms|pan|card_number|iban|address|phone)($|_)` unless whitelisted (`phone_hmac`, `phone_enc`, `contract_address` is device-only so not whitelisted on server). A second check fails if any `*_minor` or `*_cents` column has a data type other than `bigint` (FR-060, FR-061).

## R8. Fingerprint definition (shared with 006)

`fingerprint = sha256_hex(join("|", account_key, direction, amount_minor, floor(occurred_at_ms / 180000), reference_code or ""))`, where `account_key` = `account_id` if known, else `sender + ":" + last4`. The 3-minute bucket gives the ±3-minute dedupe window. Cross-bucket edge pairs are handled by 006's dedupe engine also checking the adjacent bucket. Defined here so the column semantics are fixed; the algorithm's tests live in 006.

## R9. ERD export

Mermaid in `docs/architecture/data-model.md`, plus a PNG export (`docs/architecture/img/data-model-device.png`, `data-model-server.png`) via `npx @mermaid-js/mermaid-cli` pinned through `uvx`-free `npx --yes @mermaid-js/mermaid-cli@11` in a `make docs-diagrams` target (rubric #13 asks for a file in the repo).
