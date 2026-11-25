# Implementation Plan: Unified Data Model & Schema Finalization

**Branch**: `003-data-model` (implementation on `sprint1/feat/data-model`, from `main` after 001; the server-migration part needs 002's Compose for `ai-migrate`) | **Date**: 2026-11-06 | **Spec**: [spec.md](spec.md)

## Summary

Publish one authoritative data model ([`docs/architecture/data-model.md`](../../docs/architecture/data-model.md)) that merges the scope and architecture docs, seal taxonomy v1 ([`catalog/taxonomy/v1.yaml`](../../catalog/taxonomy/v1.yaml)), and build it:
- **device**: 15 drift tables with constraints, repositories that hold the invariants, migration snapshots, and the taxonomy seed;
- **core**: 8 tables via golang-migrate, owner/runtime role split;
- **ai**: 7 tables plus a pgvector HNSW index via golang-migrate SQL as `sf_ai`;
- one YAML → three generated seeds pipeline;
- privacy and money schema scans.

Decisions are in [research.md](research.md).

## Technical Context

**Language/Version**: Dart (drift), Go 1.24 (GORM models + golang-migrate SQL), SQL (PostgreSQL 16 + pgvector 0.7+), Python 3.12 (seed generator, AI storage module)

**Primary Dependencies**: drift + drift_dev + sqlcipher_flutter_libs (001), golang-migrate, GORM/pgx, psycopg 3 + `pgvector` Python adapter, PyYAML (generator)

**Storage**: SQLCipher device DB; Postgres schemas `core` (owner `sf_core`, runtime `sf_core_app`) and `ai` (owner `sf_ai`, runtime `sf_ai_app`); Redis keys documented (no schema)

**Testing**: drift in-memory DB tests (FakeClock), drift schema-step migration tests, Go integration tests on testcontainers/CI service Postgres (round-trip, privacy scan, isolation, SKIP LOCKED), pytest for the generator and AI storage

**Target Platform**: Android API 26+; Linux containers

**Project Type**: Cross-cutting data layer (mobile + core + ai)

**Performance Goals**: Ledger query of 10k rows filtered by month < 50 ms on a mid device (indexes in data-model §2.2); kNN top-10 over 50k merchants < 20 ms (HNSW)

**Constraints**: INV-1 (raw body device-only), INV-2 (no PAN/holder/phone plaintext), INV-3, INV-5 (role + schema isolation), INV-6 (provenance columns), INV-7 (bigint-only money), INV-8 (public addresses only, device-only), INV-9 (audit log w/o financial data)

**Scale/Scope**: 15 device tables, 8 core, 7 ai; taxonomy 62 categories

## Constitution Check

| Rule | Status | Evidence |
|---|---|---|
| Art. I single-domain tags | PASS | `[front]` drift; `[back]` core migrations/ports; `[ai]` ai migrations/storage; `[devops]` bootstrap/generator/Makefile; `[design]` M07/M09 re-approval |
| Art. II §2 contracts sealed | PASS | data-model.md + taxonomy v1 sealed; no REST/proto change in 003 (taxonomy endpoint arrives in 006 contract) |
| Art. III doc hierarchy | PASS | features-and-scope §5 and architecture §9.2 updated to defer (task) |
| INV-1/2/3/5/6/7/8/9 | PASS | See Technical Context constraints; enforced by schema scans + repository tests |
| Art. VI TDD, mock only external | PASS | Real SQLite/Postgres in tests; FakeClock only |
| Art. VII design | PASS w/ action | M07 and M09 copy changed per user decisions → status set to PENDING RE-APPROVAL in SCREEN_CATALOG; feature 008/009 `[front]` work on M07/M09 blocked until re-approved |

## Project Structure

```text
docs/architecture/data-model.md            # SEALED authority
docs/architecture/img/data-model-{device,server}.png
catalog/taxonomy/v1.yaml                   # SEALED
scripts/catalog/gen_taxonomy.py  scripts/catalog/test_gen_taxonomy.py
scripts/db/bootstrap.sql                   # amended (001 T014): app roles + vector extension
apps/mobile/
├── lib/data/local/tables/{accounts,transactions,splits,taxonomy,user_categories,rules,raw_messages,template_bundles,merchant_dictionary,pending_classifications,crypto,notifications,app_settings}.dart
├── lib/data/local/repositories/*.dart     # contracts/README.md
├── lib/data/local/app_database.dart       # schemaVersion 1, onCreate seed
├── assets/catalog/taxonomy.v1.json        # generated
├── drift_schemas/drift_schema_v1.json
└── test/data/local/**
services/core/
├── migrations/00000{2..6}_*.{up,down}.sql
├── internal/domain/entities/{user,device,audit_entry,taxonomy,template_bundle,outbox_event}.go
├── internal/domain/ports/postgres/*.go
├── internal/infrastructure/persistence/repository/postgres/*.go   # GORM models + minimal CRUD used by tests
└── tests/integration/{migrations_roundtrip,schema_privacy,outbox_skip_locked}_test.go
services/ai/
├── migrations/00000{1..4}_*.{up,down}.sql
├── src/smartfinance_ai/storage/{postgres.py,redis_cache.py,database.py} (existing, AI service PR #20)
├── src/smartfinance_ai/catalog/taxonomy_v1.json   # generated
└── tests/storage/**
```

## Implementation Phases

1. **Docs** (US1): data-model.md (done in plan), ERD PNG export, update features-and-scope §5 + architecture §9.2–9.3, ADR index note.
2. **Taxonomy pipeline** (US4): generator + tests → three outputs → `check-generated` paths.
3. **Device** (US2): tables → repositories (test first) → migration snapshot → seed on create → purge jobs.
4. **Core** (US3): bootstrap amendment → migrations → entities/ports/GORM models → integration tests.
5. **AI** (US3): migrations → storage module → tests.
6. **Design follow-up**: M07/M09 re-approval request.

## Risks

| Risk | Mitigation |
|---|---|
| drift `CHECK` with partial indexes on SQLCipher | Covered by device tests on emulator in nightly (002) |
| pgvector extension version on the `pgvector/pgvector:pg16` image | Pinned digest; migration asserts `extversion >= '0.7'` |
| Teams bypass repositories | Lint rule: tables imported only under `lib/data/local/` (custom lint or import check script) |

## Complexity Tracking

| Item | Why needed | Simpler alternative rejected |
|---|---|---|
| Owner vs runtime DB roles (4 roles instead of 2) | Rubric #58 least privilege; append-only audit_log needs a non-owner app role | Single role per schema can't be denied UPDATE on its own tables |
