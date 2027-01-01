# Feature Specification: Unified Data Model & Schema Finalization

**Feature Branch**: `003-data-model` (implementation on `sprint1/feat/data-model`)

**Created**: 2026-11-06

**Status**: Draft

**Input**: User description: "Database schema finalization." Planning decision (2026-11-06): merge `architecture.md` §9.2 (string taxonomy IDs per ADR-0009, user categories, `version`, `deleted_at`, `fingerprint`, `type`) with the tables in `features-and-scope.md` §5 (splits, crypto, rules, …), add `user_id` on server tables, and update `features-and-scope.md` to match.

## Design Readiness *(required for user-facing work)*

- **Design mockup / assets**: Not applicable — no user-facing behavior. Field choices were checked against approved screens S01–S09, S16, and M01–M10 so every value they display has a home.
- **Receipt design-system elements used**: Not applicable
- **Design-system additions required**: None
- **Human designer approval**: Not applicable
- **Approver and date**: Not applicable
- **Approval evidence**: Not applicable

## Context

Two docs describe the data differently. `features-and-scope.md` §5 uses UUID category IDs, a separate splits table, and a status enum that mixes lifecycle with transaction kind (`INTERNAL_TRANSFER`, `SPLIT`); it has no `user_id`, `version`, `deleted_at`, or dedupe fingerprint. `architecture.md` §9.2 uses global string category IDs mapped to user categories (ADR-0009), soft deletes, record versions for sync, a dedupe fingerprint, and split children via `parent_id`. The classification level is named three ways (L0–L4 in scope, L0–L5 in architecture, `CACHE/DICTIONARY/RETRIEVAL/LLM` in the proto).

Features 005–011 all read and write this data in parallel. This feature produces **one authoritative model**: the on-device schema (system of record, INV-3), the server `core` schema for Sprint 1 needs, and the `ai` schema. It covers the diagram, table definitions, migrations, seed taxonomy, and doc updates. Later features consume it. They must not invent tables.

Users: all engineers; course graders (rubric #13 Database design).

## Clarifications

### Session 2026-11-06

Resolved with project defaults (ADRs + the Sprint 1 planning decisions). No user input needed:

- Q: Splits as a separate table or as child transactions? → A: A separate `transaction_splits` table (the planning decision). The parent row keeps the full amount and the ledger shows one row. Child transactions would double-count in sums unless every query excludes them.
- Q: How are "internal transfer" and "split" represented if not as statuses? → A: Lifecycle `status` ∈ {`auto`, `needs_review`, `confirmed`} is separate from `type` ∈ {`purchase`, `transfer_in`, `transfer_out`, `atm`, `fee`, `salary`, `refund`, `other`}. An internal transfer is two rows sharing a `transfer_group_id`, and `is_internal_transfer = true` excludes them from expense totals. "Split" is derived from having split rows.
- Q: What is the one canonical classification-level vocabulary? → A: `class_level` ∈ {`user_rule`, `deterministic`, `dictionary`, `cache`, `retrieval`, `llm`, `manual`, `none`}. The proto `Level` covers server levels only (`CACHE`, `DICTIONARY`, `RETRIEVAL`, `LLM`, `NONE`), and the device maps them 1:1. Docs that say L0–L5 point to this table.
- Q: Are server replica tables for sync built now? → A: No. Sync is out of Sprint 1. The replica is drawn in the ERD as "planned" with its encryption rules (ADR-0008), but no migration creates it.
- Q: Are shared spaces and budgets tables built now? → A: No. Their screens (S10–S12) are not in Sprint 1. They stay in the ERD as "planned", and feature-scope keeps their definitions.
- Q: Where do unparsed SMS skeletons live? → A: Only in the `ai` schema (architecture §9.1 table, which is stricter than features-and-scope §5). Template induction is not in Sprint 1, so no table is created now.
- Q: Do phone numbers appear in server tables? → A: Only as `phone_hmac` (keyed HMAC-SHA256 with a server pepper) for lookup, plus an envelope-encrypted copy for sending OTPs. Never plaintext.
- Q: Is deleting a transaction permanent (approved M07 copy) or a 30-day soft delete (scope doc)? → A (user, 2026-11-06): Soft delete with 30-day recovery. The M07 copy was changed and sent back for designer re-approval.
- Q: Is a card holder name stored? → A (user, 2026-11-06): No. Cards store bank, BIN-6, last-4, masked number, alias, and color only. The M09 mockup's holder field was replaced and sent back for re-approval.
- Q: Is the full 16-digit card number ever stored? → A: No. M09 uses it only in memory for BIN detection and Luhn validation, then keeps BIN-6 + last-4.
- Q: Is a transfer counterparty's name (shown on S03, e.g. P2P) stored? → A: Device only, in `counterparty_name`. It is never sent over the network and is scrubbed before any classification request (INV-2).
- Q: How are "Ignore" on S03 and "no effect on totals" on S04 represented? → A: `is_excluded` (user choice) and `is_internal_transfer` (matcher). Both keep the row out of spend totals.
- Q: Which taxonomy wins, this spec's or the AI service's (Roham's PR #6)? → A (user, 2026-11-07): One merged file. IDs follow the AI service (already used by its classifier, evals, and seed data); Persian labels follow the approved mockups; three categories were added for approved screens (`other.uncategorized`, `financial.lending`, `income.gift`); `display_groups` map the finer roots onto the M01 group headers.
- Q: Whose `ai` schema is the base? → A (user, 2026-11-07): The AI service's implemented schema (Roham's PRs #20, #21, #29), except where it breaks an architecture rule: it must add a transactional outbox and split owner/runtime database roles.
- Q: How are crypto balances and USD prices stored without floats? → A: The chain balance is a decimal string of the smallest on-chain unit plus `decimals`. The IRR value and price are int64 Rials, and the USD price is int64 cents (ISO 4217 minor unit), so there are no floats anywhere in money (INV-7).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - One documented model everyone builds against (Priority: P1)

An engineer starting any Sprint 1 feature opens one data-model document and finds every table on the device and server: columns, types, keys, constraints, which feature writes it, and which screen shows it. The ERD renders in GitHub, and the old conflicting sections now point to it.

**Why this priority**: Without a single model, features 005–011 diverge. Rubric #13 grades exactly this artifact.

**Independent Test**: A reviewer picks five values shown on approved mockups (for example S07 masked card, S03 confidence, S08 USD price, S05 split remainder, M05 alert) and finds the column for each in under two minutes. `features-and-scope.md` §5 and `architecture.md` §9.2 no longer disagree with it.

**Acceptance Scenarios**:

1. **Given** the published model, **When** a reviewer looks for any field shown on S01–S09, S16, or M01–M10, **Then** they find exactly one owning column, or a documented derivation.
2. **Given** the model, **Then** every table lists primary key, foreign keys, unique constraints, check constraints, indexes, soft-delete behavior, and owning feature.
3. **Given** `features-and-scope.md` §5 and `architecture.md` §9.2, **When** read after this feature, **Then** both link to the unified model and contain no conflicting definitions.
4. **Given** the model, **Then** a normalization note explains 3NF and lists every deliberate denormalization with its reason (rubric #13).

---

### User Story 2 - Device database created and migrated safely (Priority: P1)

The mobile app creates the full on-device schema inside the encrypted database from feature 001, and future schema versions migrate forward without losing data. Tests prove constraints such as "splits sum to the parent amount" and "money is never fractional".

**Why this priority**: The device is the system of record (INV-3). Every mobile feature (005–011) writes here.

**Independent Test**: Run the device schema test suite: a fresh install creates all tables at schema version 1, a migration test upgrades a v1 fixture to the current version with data intact, and constraint tests reject bad rows.

**Acceptance Scenarios**:

1. **Given** a fresh install, **When** the database opens, **Then** all device tables exist at the current schema version, and the global taxonomy snapshot is seeded.
2. **Given** a transaction with splits whose amounts do not sum to the parent amount, **When** the split set is saved, **Then** the save is rejected and nothing is written.
3. **Given** a money column, **When** a fractional or non-integer value is written, **Then** it is rejected.
4. **Given** two inserts of the same SMS (same content hash), **When** both run, **Then** only one raw-message row exists.
5. **Given** two candidate transactions with the same dedupe fingerprint, **When** the second is inserted, **Then** it is merged (not duplicated) according to the dedupe rule.
6. **Given** a soft-deleted transaction, **When** the ledger, totals, or dashboard read data, **Then** it is excluded; it can be restored for 30 days and is then purged.
7. **Given** raw message bodies older than the retention setting (default 90 days), **When** the purge job runs, **Then** their bodies are deleted while derived transactions remain.
8. **Given** a schema upgrade from version N to N+1, **When** the app updates, **Then** data survives and the migration test for that step passes.

---

### User Story 3 - Server schemas created with isolation (Priority: P1)

Running the core migrations creates the Sprint 1 server tables in `core`. The AI service's migrations create its tables in `ai` (with vector search enabled). Neither role can read the other's schema, and no table stores raw SMS, plaintext phone numbers, crypto addresses, or per-user transactions.

**Why this priority**: Features 005 (auth), 006 (catalog), and 007 (classification) need these tables. INV-1/2/5/8 are enforced at the database level.

**Independent Test**: Run `make migrate-up` for core and the AI migrations against a fresh database, run the schema tests, then `migrate down` to zero and up again.

**Acceptance Scenarios**:

1. **Given** an empty database bootstrapped by feature 001, **When** core migrations run, **Then** all `core` Sprint 1 tables exist with their constraints and indexes, owned by `sf_core`.
2. **Given** the same database, **When** AI migrations run, **Then** all `ai` tables exist with the vector extension enabled and an approximate-nearest-neighbor index on merchant embeddings.
3. **Given** the `sf_core` role, **When** it queries any `ai` table, **Then** permission is denied (and the reverse).
4. **Given** every migration, **When** run down then up, **Then** the schema is identical (round-trip test).
5. **Given** the server schemas, **When** a schema scan runs, **Then** no column is named or typed to hold raw SMS bodies, plaintext phone numbers, card numbers, IBANs, or crypto addresses, and no `core` table holds per-user transactions in Sprint 1.
6. **Given** two concurrent writers to the outbox, **When** the relay locks pending rows, **Then** no row is locked twice (index and lock clause support `SKIP LOCKED`).

---

### User Story 4 - Taxonomy seeded and shared (Priority: P2)

A versioned global category taxonomy (v1: 15 top-level and 47 leaf categories, growing toward ADR-0009's ~20/~80 by version, with Persian and English labels, icons, and colors from the Receipt palette) is seeded identically on the device and in `core`, matching the groups on M01.

**Why this priority**: Classification (007), the ledger (008), and the dashboard (011) need the same category IDs, and the AI service may only predict IDs from this list.

**Independent Test**: Compare the device seed and the core seed: same IDs, labels, and version. Every M01 group and item from the approved mockup is present.

**Acceptance Scenarios**:

1. **Given** the taxonomy seed file (`catalog/taxonomy/v1.yaml`), **Then** it has a version number, at least 15 roots and 47 leaves, and every leaf has exactly one root parent.
2. **Given** IDs, **Then** they are stable dotted lowercase strings (`food.groceries`), unique, and never reused for a different meaning.
3. **Given** the approved M01 mockup groups («مخارج مصرفی و روزمره», «امور منزل و قبوض», «سلامت، درمان و پوشاک») and the matching items (خوراک و سوپرمارکت، کافه و کافی‌شاپ، رستوران و فست‌فود، حمل‌ونقل و تاکسی اینترنتی، قبوض و اینترنت، اجاره و شارژ ساختمان، پزشکی و درمان، پوشاک و خرید شخصی), plus the S03/S06 categories (قرض و بدهی، هدیه و خانواده، کارمزد و خدمات مالی، حقوق، سرگرمی، رمزارز), **Then** each appears with matching Persian labels.
4. **Given** a root `other` and a leaf `other.uncategorized`, **Then** every user category can map to a global parent (ADR-0009).
5. **Given** a taxonomy change in a later version, **Then** the seed format supports an `old_id → new_id` mapping list.

### Edge Cases

- A card is discovered from SMS with only last-4 digits and an unknown bank: the account row allows a null bank and holds the sender ID until the user edits it.
- Two cards from different banks share the same last-4: uniqueness is on (bank, last4, kind), not last-4 alone.
- A manual cash wallet has no card number: `kind = cash`, masked number and last-4 are null.
- A transaction amount of 0 Rials (some bank notices): rejected for `purchase`/`transfer_*`; allowed only for `type = other` with `status = needs_review`.
- Amounts near the int64 maximum (crypto in Rials): IRR value columns are int64. If a value would overflow, the asset row marks `value_overflow = true` instead of wrapping.
- A category is removed in a new taxonomy version: rows keep the old ID until the mapping migration rewrites them; the foreign key allows only IDs that exist in some known version.
- A user category's global parent is removed: it maps to `other.uncategorized` through the mapping table.
- Clock skew on the device: `occurred_at` comes from the SMS, with `captured_at` from the device clock; UUIDv7 order follows capture time, not occurrence time, and the ledger sorts by `occurred_at`.

## Requirements *(mandatory)*

### Functional Requirements

**Model & documentation**

- **FR-001**: A single data-model document (`docs/architecture/data-model.md`) MUST define every device, `core`, and `ai` table for Sprint 1, with columns, types, nullability, defaults, PK/FK, unique/check constraints, indexes, retention, soft-delete behavior, owning feature, and the screens that display each table.
- **FR-002**: The document MUST include an ERD (Mermaid, rendered in GitHub, plus an exported PNG) for the device schema and the server schemas, and MUST mark planned-but-not-built tables (sync replica, spaces, budgets, template proposals) distinctly.
- **FR-003**: The document MUST include a normalization note (3NF) and list each deliberate denormalization with its reason.
- **FR-004**: `features-and-scope.md` §5 and `architecture.md` §9.2–9.3 MUST be updated to defer to the unified model and to remove conflicting definitions (status enum, category ID type, splits, level names).

**Shared conventions (all schemas)**

- **FR-010**: Primary keys MUST be UUIDv7, except for catalog entities with natural stable keys (taxonomy category IDs, bundle versions).
- **FR-011**: Money columns MUST be signed 64-bit integers in minor units, named `*_minor`, each paired with a `currency` ISO 4217 column (or a documented fixed currency). No floating-point type may hold money. Non-money ratios (confidence) MAY use a real type with a 0–1 check constraint.
- **FR-012**: Timestamps MUST be stored in UTC (`*_at`). Jalali dates are computed at presentation only.
- **FR-013**: Mutable synced-later entities MUST carry `created_at`, `updated_at`, `deleted_at` (soft delete), and `version` (incremented on every update) so sync can be added without migration churn.
- **FR-014**: Enumerations MUST be stored as lowercase text with check constraints listing the allowed values, and the allowed sets MUST be defined once in the model document.

**Device schema (system of record)**

- **FR-020**: The device schema MUST include: `accounts`, `transactions`, `transaction_splits`, `taxonomy_categories`, `taxonomy_versions`, `user_categories`, `rules`, `raw_messages`, `template_bundles`, `merchant_dictionary`, `crypto_wallets`, `crypto_assets`, `notifications`, `pending_classifications`, `app_settings`.
- **FR-021**: `transactions` MUST include at least: account, occurred/captured times, amount + currency, direction, type, merchant text (scrubbed) and normalized merchant key, bank reference/tracking code (`reference_code`, shown as «کد پیگیری» on S02/S04/S05), device-only counterparty name, exclusion flag, global category, optional user category, classification provenance (`class_level`, `confidence`, `model_id`, `prompt_version`; INV-6), status, source (`sms`, `notification`, `manual`), fingerprint, transfer group, internal-transfer flag, business flag, note, raw-message link, reported balance after the transaction (if the SMS shows it), and sync fields.
- **FR-022**: The device MUST enforce: `amount_minor > 0` except the `other`/`needs_review` case; split amounts > 0 and summing exactly to the parent amount (checked in one write transaction); a unique fingerprint among non-deleted rows; a unique raw-message content hash.
- **FR-026**: `accounts` MUST NOT store a full card number or a holder name. Cards store `bin6`, `last4`, and a display mask only. `transaction_splits` MUST carry their own business flag and note (S05 shows personal/business per split row).
- **FR-023**: Raw message bodies MUST live only in `raw_messages` on the device, with a `purge_after` time from the retention setting (default 90 days). Purging clears the body and keeps the metadata row.
- **FR-024**: Soft-deleted transactions MUST be recoverable for 30 days (M07 copy) and hard-deleted after that.
- **FR-025**: The device schema MUST carry a schema version, with a migration test for every version step (from v1 onward).

**Server `core` schema (Sprint 1)**

- **FR-030**: `core` MUST include: `users`, `devices`, `audit_log`, `taxonomy_versions`, `taxonomy_categories`, `template_bundles`, `outbox_events`, `processed_events`.
- **FR-031**: `users` MUST store `phone_hmac` (unique among non-deleted users), `phone_enc` (envelope-encrypted, nullable), `role` ∈ {`user`, `admin`}, `dek_wrapped`, `kek_id`, and timestamps. Never a plaintext phone number.
- **FR-032**: `devices` MUST support guest (no user) and linked devices: device public key, platform, app version, user link (nullable), last seen, revoked.
- **FR-033**: `audit_log` MUST be append-only for the application role (no update/delete grant) and store actor, action, target type/ID, request ID, and time, with no financial content (INV-9).
- **FR-034**: `outbox_events` MUST follow `backend-architecture.md` §5.1 (status machine, partial index on pending) and support `FOR UPDATE SKIP LOCKED`. `processed_events` MUST be unique per (event, consumer).
- **FR-035**: `template_bundles` MUST store monotonically increasing version, taxonomy version, bundle JSON, Ed25519 signature, key ID, and publish time. Rows are immutable once published.

**Server `ai` schema (Sprint 1)**

- **FR-040**: The `ai` schema MUST follow data-model §4: the AI service's implemented tables (`dictionary_entries`, `merchant_embeddings` with `vector(384)` + HNSW, `votes`, `conflicts`, `promotion_log`, `classification_log`, `processed_events`; the tables of template induction belong to 018) plus an **`outbox_events`** table, which the AI service still has to add (architecture §10.3). Retention: call log 30 days, votes 180 days, skeletons 90 days. Migrations run as the owner role `sf_ai`; the service runs as `sf_ai_app`.
- **FR-041**: `ai` tables MUST NOT contain any user ID, device ID, or phone value. Feedback contributors are identified only by HMAC (INV-4, architecture §7.7).

**Taxonomy**

- **FR-050**: A versioned taxonomy seed file MUST be the single source for the device seed and the core seed, (`catalog/taxonomy/v1.yaml`, sealed in plan) with ≥ 15 roots and ≥ 47 leaves in v1, Persian/English labels, Material icon names, and Receipt stamp-ink color tokens (token names, not hex).
- **FR-051**: The seed MUST include every group and item in the approved M01 mockup and the root `other` with leaf `other.uncategorized`.

**Verification**

- **FR-060**: Migration round-trip (down → up) tests MUST run for core and ai, and a privacy schema test MUST fail if a forbidden column name pattern (`body`, `sms`, `phone` other than `phone_hmac`/`phone_enc`, `card_number`, `iban`, `address`) appears in a server table.
- **FR-061**: An archtest-style check MUST fail if any money column (`*_minor`) uses a non-integer type in SQL DDL or drift table definitions.

### Key Entities

Full definitions live in `docs/architecture/data-model.md` (plan phase output). Summary:

- **Account**: A card, deposit, cash wallet, or crypto pseudo-account, with bank, alias, masked number, last-4, color, initial and last-reported balance.
- **Transaction**: One money movement with provenance, lifecycle status, and type.
- **Transaction Split**: A category allocation of part of a transaction.
- **Taxonomy Category / Version**: The global, versioned label space.
- **User Category**: A custom label mapped to a global parent.
- **Rule**: Merchant key → category (user-created or learned from corrections).
- **Raw Message**: The original SMS/notification body, device-only, time-limited.
- **Template Bundle**: Signed parser rules (cached on the device; published in `core`).
- **Merchant / Dictionary**: Labeled merchants with embeddings (`ai`) and their on-device snapshot.
- **Crypto Wallet / Asset**: A public address and its token balances with prices.
- **Notification**: An in-app alert for M05.
- **User / Device / Audit Log / Outbox / Processed Event**: Server identity, provenance, and messaging records.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: 100% of data values on the approved Sprint 1 screens (S01–S09, S16, M01–M10) map to a column or a documented derivation (review table in the model document).
- **SC-002**: 0 conflicting definitions remain between `features-and-scope.md`, `architecture.md`, and the unified model (reviewer diff).
- **SC-003**: Every constraint in FR-022 has a passing negative test on the device; every migration has a passing round-trip test on the server.
- **SC-004**: A schema privacy scan over `core` and `ai` reports 0 forbidden columns.
- **SC-005**: Device and server taxonomy seeds are identical (same IDs, labels, version), checked by an automated test.
- **SC-006**: A reviewer finds the column behind any five randomly chosen mockup values in under 2 minutes.

## Assumptions

- Feature 001 provides the encrypted drift database, the core migrate runner, `bootstrap.sql` roles, and the money kernel.
- The AI service picks its migration tool in this feature (plan phase). It must run SQL migrations owned by `sf_ai` only.
- The embedding model is multilingual-e5-small (384 dimsensions) per the rubric map (#60) and `features-and-scope.md`. Changing it later changes only the vector dimension through a migration.
- Sync, spaces, budgets, template induction, and admin web are out of Sprint 1 and only appear in the ERD as planned.
- All seed and fixture data is synthetic.
