---

description: "Task list for 003-data-model"
---

# Tasks: Unified Data Model & Schema Finalization

**Input**: `specs/003-data-model/` + authority files `docs/architecture/data-model.md` (model) and `catalog/taxonomy/v1.yaml` (taxonomy).

**Prerequisites**: 001 merged (drift + SQLCipher vault, money kernel, migrate runner, `bootstrap.sql` with app roles per amended T014). 002's Compose is needed for the `ai-migrate` service tasks only.

**Tests**: Required (Art. VI). Repository and migration tests come before implementation.

**Organization**: By user story; one domain tag per task.

## Design Gate

M07 and M09 copy was approved by Mohammad Yavari (2026-11-10) in `SCREEN_CATALOG.md`. Features 008 (M07) and 009 (M09) are unblocked.

---

## Phase 1: Setup

- [x] T001 [design] Review the edited `docs/design-system/screens/m07_delete_confirm_modal.{html,png}` (30-day trash copy; also decide whether the red ✕ bullet icon next to «قابل بازیابی» should change) and `m09_add_card_modal.{html,png}` (holder name replaced with «تطبیق با پیامک: فعال»); on approval, the human designer records APPROVED + name + date in `docs/design-system/SCREEN_CATALOG.md`
- [x] T002 [P] [devops] Add `catalog/` and generated seed paths (`services/core/migrations/000006_seed_taxonomy_v1.*.sql`, `apps/mobile/assets/catalog/taxonomy.v1.json`, `services/ai/src/smartfinance_ai/catalog/taxonomy_v1.json`) to the `check-generated` path list in the root `Makefile` and to the 002 `changes` filter `contracts` group (any catalog change runs all service jobs)

---

## Phase 2: Foundational

- [x] T003 [devops] Write `scripts/catalog/test_gen_taxonomy.py` (pytest): rejects duplicate IDs, a leaf whose ID doesn't start with its root, an ID not matching `^[a-z]+(\.[a-z_]+)?$`, a missing `label_fa`/`label_en`/`icon`, and a color not in the Receipt token list; accepts `catalog/taxonomy/v1.yaml` (15 roots and 47 leaves); and asserts that the M01-aligned labels «خوراک و سوپرمارکت», «کافه و کافی‌شاپ», «رستوران و فست‌فود», «حمل‌ونقل و تاکسی اینترنتی», «قبوض و اینترنت», «اجاره و شارژ ساختمان», «پزشکی و درمان», «پوشاک و خرید شخصی» exist, that `display_groups` contain the three M01 group headers, and that every leaf belongs to exactly one display group (FR-050, FR-051)
- [x] T004 [devops] Implement `scripts/catalog/gen_taxonomy.py` per research R6, writing `services/core/migrations/000006_seed_taxonomy_v1.up.sql` (INSERT into `core.taxonomy_versions` and `core.taxonomy_categories`) + `.down.sql` (DELETE version 1 rows), `apps/mobile/assets/catalog/taxonomy.v1.json`, and the AI service's `services/ai/src/smartfinance_ai/knowledge/data/taxonomy_v1.json` in the AI service's existing schema (`{version, migrations, categories:[{id, kind, label_fa, label_en}]}`, Roham's PR #6) from one canonical JSON (sorted keys, stable order); wire it into `make generate` and add `make catalog-test` (SC-005)

**Checkpoint**: The taxonomy pipeline produces three identical seeds.

---

## Phase 3: User Story 1 - One documented model (Priority: P1) 🎯 MVP

**Goal**: The model doc is authoritative; old docs defer to it (FR-001–FR-004).

**Independent Test**: quickstart §1.

- [x] T005 [P] [US1] [back] Add `make docs-diagrams` (pinned `npx --yes @mermaid-js/mermaid-cli@11`) that renders the three Mermaid blocks in `docs/architecture/data-model.md` to `docs/architecture/img/data-model-device.png`, `data-model-core.png`, `data-model-ai.png`, and commit the PNGs (FR-002, rubric #13)
- [x] T006 [US1] [back] Replace `docs/features-and-scope.md` §5 table definitions with a summary plus a link to `docs/architecture/data-model.md`; keep the spaces/budgets definitions under a "Planned (not Sprint 1)" heading; remove the conflicting status enum, UUID category ID, `float calibrated_confidence` wording, and `unparsed_samples` in `core` (FR-004, SC-002)
- [x] T007 [US1] [back] Update `docs/architecture/architecture.md` §9.2 (replace the ERD with a link + summary of decisions), §9.3 (lifecycle states → `auto/needs_review/confirmed` + trash), and the Level names in §7/§10.2 to point to data-model §6 (FR-004)
- [x] T008 [P] [US1] [back] Add the review table "five random mockup values → column" to `specs/003-data-model/quickstart.md` under "Measured", done by a teammate who did not write the model; also confirm FR-001/FR-003 completeness (owner, retention, 3NF note per table) (SC-001, SC-006)

---

## Phase 4: User Story 4 - Taxonomy seeded and shared (Priority: P2, done before US2/US3 because both seed from it)

**Goal**: Taxonomy v1 on device, core, and AI (FR-050, FR-051).

**Independent Test**: quickstart §4.

- [x] T009 [US4] [devops] Run `make generate`; commit the three generated taxonomy files; add a test `scripts/catalog/test_parity.py` that hashes the three outputs' canonical form and asserts equality (SC-005)

---

## Phase 5: User Story 2 - Device database (Priority: P1)

**Goal**: 15 drift tables, repositories with invariants, migration snapshots, seed, purge jobs (FR-020–FR-026).

**Independent Test**: quickstart §2.

### Tests for User Story 2

- [ ] T010 [P] [US2] [front] Write `apps/mobile/test/data/local/schema_test.dart`: a fresh in-memory DB has all 15 tables from data-model §2 with the listed indexes (query `sqlite_master`), `schemaVersion == 1`, and 62 taxonomy rows (15 roots and 47 leaves) after `onCreate`; a scan of the drift table definitions finds no `RealColumn` whose name matches `(?i)minor|amount|balance|price|value|cost` (FR-020, FR-061)
- [ ] T011 [P] [US2] [front] Write `apps/mobile/test/data/local/transaction_repository_test.dart`: `insertCaptured` with the same fingerprint twice → one row; amount 0 on `purchase` → error; amount 0 on `other`+`needs_review` → ok; an invalid enum → error; confidence 1.5 → error; `update` bumps `version` and `updated_at`; `softDelete` hides the row from `watchLedger` and `restore` brings it back; `purgeDeletedOlderThan` with FakeClock +31 days removes it; `insertCaptured` updates `accounts.last_message_at` and `reported_balance_minor` in the same transaction (FR-021, FR-022, FR-024)
- [ ] T012 [P] [US2] [front] Write `apps/mobile/test/data/local/split_repository_test.dart`: Σ splits ≠ parent → throws and leaves existing splits unchanged; a single split → throws; a split amount ≤ 0 → throws; a valid 2-row split (320,000 + 160,000 of 480,000 Rials) is saved with per-row `is_business` and `note`; `clearSplits` restores single-category mode (FR-022, FR-026)
- [ ] T013 [P] [US2] [front] Write `apps/mobile/test/data/local/account_repository_test.dart`: `upsertDiscovered` with the same (bank, kind, last4) → one account; same last4 at different banks → two; cash wallet with null last4 ok; setting a second primary unsets the first; the API has no parameter for a full card number or holder name (compile-time; plus a test that `masked_number` is built from `bin6` + `last4` only) (FR-026)
- [ ] T014 [P] [US2] [front] Write `apps/mobile/test/data/local/raw_message_repository_test.dart`: the same (sender, body, received_at) twice → one row; `purgeExpired` at `purge_after` sets `body` to NULL and `purged_at`, keeps the row and its transaction link; retention comes from `app_settings.raw_retention_days` (default 90) (FR-023)
- [ ] T015 [P] [US2] [front] Write `apps/mobile/test/data/local/crypto_repository_test.dart` (duplicate address per chain+network rejected; `replaceAssets` computes `value_irr_minor` with BigInt from `balance_raw`, `decimals`, `price_irr_minor`; over int64 → `value_overflow = 1`, value null) and `rule_repository_test.dart` (one active rule per merchant key; `upsertFromCorrection` updates in place)
- [ ] T016 [P] [US2] [front] Write `apps/mobile/test/data/local/migration_test.dart` using drift's generated schema verifier against `apps/mobile/drift_schemas/drift_schema_v1.json` (v1 baseline; future steps add cases) (FR-025)

### Implementation for User Story 2

- [ ] T017 [US2] [front] Implement drift tables in `apps/mobile/lib/data/local/tables/*.dart` exactly as data-model §2.1–§2.13 (column names, nullability, defaults, CHECK constraints, partial unique indexes via `@TableIndex.sql`), and register them in `app_database.dart`, replacing 001's `smoke` table (keep the 001 vault smoke test working on `app_settings`) (FR-010–FR-014, FR-020)
- [ ] T018 [US2] [front] Implement `onCreate` in `apps/mobile/lib/data/local/app_database.dart`: create all, then seed `taxonomy_versions` + `taxonomy_categories` from `assets/catalog/taxonomy.v1.json` in one transaction; `beforeOpen` runs `PRAGMA foreign_keys = ON`
- [ ] T019 [US2] [front] Implement `TransactionRepository`, `SplitRepository`, `AccountRepository` in `apps/mobile/lib/data/local/repositories/` per contracts/README.md, with the fingerprint formula from research R8 in `lib/data/local/fingerprint.dart` and the split-sum check inside one `transaction()`
- [ ] T020 [P] [US2] [front] Implement `CategoryRepository`, `RuleRepository`, `RawMessageRepository`, `CryptoRepository`, `NotificationRepository`, `SettingsRepository` in `apps/mobile/lib/data/local/repositories/` per contracts/README.md (no secrets in `SettingsRepository`)
- [ ] T021 [US2] [front] Implement `apps/mobile/lib/data/local/maintenance.dart`, a daily `workmanager` job (unique name `local-maintenance`) calling `purgeExpired` (raw bodies) and `purgeDeletedOlderThan(30 days)`, plus a test with FakeClock in `test/data/local/maintenance_test.dart`
- [ ] T022 [US2] [front] Run `dart run drift_dev schema dump` to create `apps/mobile/drift_schemas/drift_schema_v1.json` and generated verifier helpers in `test/generated_migrations/`; add both to `check-generated`
- [ ] T023 [P] [US2] [front] Add `scripts/check-table-access.sh` (wired into `make mobile-lint`) failing if any file outside `apps/mobile/lib/data/local/` imports `tables/` or the generated database class directly (contracts: repositories are the only writers)

**Checkpoint**: The device schema is complete and every invariant is tested.

---

## Phase 6: User Story 3 - Server schemas with isolation (Priority: P1)

**Goal**: core + ai migrations, entities, ports, storage modules, privacy scans (FR-030–FR-041, FR-060, FR-061).

**Independent Test**: quickstart §3.

### Tests for User Story 3

- [x] T024 [P] [US3] [back] Write `services/core/tests/integration/migrations_roundtrip_test.go` (tag `integration`): up → dump `pg_dump --schema-only -n core` → down to 0 → up → dump again → equal; plus `schema_privacy_test.go` per research R7 (forbidden names; `*_minor`/`*_cents` must be `bigint`) over both `core` and `ai` (FR-060, FR-061, SC-004)
- [x] T025 [P] [US3] [back] Write `services/core/tests/integration/core_constraints_test.go`: `users.phone_hmac` unique among non-deleted; `role` CHECK; `template_bundles` UPDATE rejected by trigger; `audit_log` UPDATE/DELETE as `sf_core_app` → permission denied, INSERT ok; `processed_events` duplicate (event, consumer) → conflict (FR-031–FR-035)
- [x] T026 [P] [US3] [back] Write `services/core/tests/integration/outbox_skip_locked_test.go`: two concurrent transactions each `SELECT … FOR UPDATE SKIP LOCKED LIMIT 50` over 100 pending rows get disjoint sets, and `EXPLAIN` uses the partial pending index (FR-034, US3 AS6)
- [ ] T027 [P] [US3] [ai] Extend the AI service's existing storage tests (`services/ai/tests/integration/test_storage.py`, Roham's PR #20) to cover: HNSW index present on `merchant_embeddings`; `votes` keep one row per (merchant, contributor) and `contributor` must be HMAC hex; retention purges (call log 30 d, votes 180 d, skeletons 90 d); the runtime role `sf_ai_app` cannot `CREATE TABLE` and cannot read `core.users` (FR-040, FR-041, INV-5)

### Implementation for User Story 3

- [x] T028 [US3] [back] Write core migrations `services/core/migrations/000002_core_identity`, `000003_core_audit`, `000004_core_catalog` (taxonomy tables + `template_bundles` + immutability trigger), `000005_core_messaging` (outbox + partial index, processed_events), each `.up.sql`/`.down.sql`, exactly as data-model §3; `audit_log` REVOKE UPDATE, DELETE from `sf_core_app` (FR-010–FR-014, FR-030–FR-035)
- [x] T029 [US3] [back] Implement domain entities `services/core/internal/domain/entities/{user.go,device.go,audit_entry.go,taxonomy.go,template_bundle.go,outbox_event.go}` and enums in `internal/domain/enums/` (data-model §6 values; no float fields), with ports `internal/domain/ports/postgres/{user,device,audit_log,taxonomy,template_bundle,outbox,processed_event}_repository.go` and `RepositoryFactory` additions
- [x] T030 [US3] [back] Implement GORM models and repositories in `services/core/internal/infrastructure/persistence/repository/postgres/` for the T029 ports (CRUD needed by T025/T026 plus `OutboxRepository.LockPending(ctx, n)` with `FOR UPDATE SKIP LOCKED`), with mappers keeping GORM tags out of domain
- [ ] T031 [US3] [ai] Align the AI service migrations with data-model §4 (FR-040): add `000N_outbox_events.sql` (same shape as `core.outbox_events`, pending partial index); keep `CREATE EXTENSION IF NOT EXISTS vector` as a no-op (bootstrap creates it); add `make ai-migrate-up` / `ai-migrate-down-all` calling the AI service's migration runner with `SF_AI_MIGRATE_POSTGRES_DSN` (owner role `sf_ai`)
- [x] T032 [US3] [ai] Split the AI service database config into `SF_AI_MIGRATE_POSTGRES_DSN` (owner, migrations only) and `SF_AI_POSTGRES_DSN` (runtime `sf_ai_app`, DML only), fail startup if the runtime DSN can run DDL, and keep the existing storage API (`storage/postgres.py`, `redis_cache.py`) as the base (FR-040, research R3)
- [ ] T033 [US3] [devops] Add the `ai-migrate` service to `deploy/compose/compose.yaml` and `MIGRATE_IMAGE` to `deploy/compose/versions.env` (if 002 is merged; otherwise confirm 002 T003/T035 include them per the amended text), and add `make ai-migrate-up` to the `backend` and `ai` CI jobs before integration tests

**Checkpoint**: Server schemas are migrated, isolated, and privacy-scanned.

---

## Phase 7: Polish

- [x] T034 [P] [back] Update `specs/RUBRIC-COVERAGE.md` row #13 (Database design) and #58 (DB access restriction) with links to `docs/architecture/data-model.md`, the PNGs, and the role split
- [x] T035 [devops] Run quickstart §1–§4 end to end (SC-003) and record results under "Measured" in `specs/003-data-model/quickstart.md`

---

## Phase 8: Sprint 1 Review Remediation (`docs/reviews/sprint1-comprehensive-review.md`)

- [x] T036 [P] [US3] [back] Add forward migration revoking `UPDATE, DELETE` on `core.template_bundles` from `sf_core_app` (with integration test in `core_constraints_test.go`), replace `uuid.New()` with `uuidv7.New().ToGoogleUUID()` in `user_repository.go`, `device_repository.go`, and `outbox_repository.go`, wrap `gorm.ErrRecordNotFound` with `postgres.ErrNotFound` consistently (filtering `deleted_at IS NULL` in `UserRepository.GetByID` and updating `updated_at` in `SoftDelete`), and add `t.Cleanup` row cleanup in Postgres integration tests (Review H-2, H-8, M-5)

---

## Dependencies & Execution Order

```text
Setup (T001 design runs in parallel with all) → Foundational (T003→T004) → US1 ∥ US4 → US2 (front) ∥ US3 (back + ai) → Polish
```

- US2 needs T004/T009 (mobile JSON seed). US3 needs T004/T009 (SQL seed) and 001 T014 (roles + vector extension).
- T033 depends on 002 being merged (Compose file exists).
- Features 005–011 depend on US2 (device repositories) and US3 (core tables), not on US1 docs.

### Parallel Opportunities

- T010–T016 (all device tests) in parallel; T024–T027 in parallel; front (US2) and back/ai (US3) tracks fully parallel.

## Parallel Example: User Story 3

```bash
Task: "T024 migration round-trip + privacy scan"   Task: "T025 core constraints"
Task: "T026 outbox SKIP LOCKED"                    Task: "T027 ai storage tests"
```

## Implementation Strategy

1. Taxonomy pipeline (T003, T004, T009) on day one, so everyone has the IDs.
2. Device and server tracks in parallel; US1 doc edits by the backend lead.
3. Merge before 005–011 start writing data.

## Notes

- Issue export: labels per tag + `feature:003-data-model`, milestone `003 data-model`.
- Never add a column outside this feature without updating `docs/architecture/data-model.md` in the same PR.
