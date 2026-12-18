# Quickstart & Validation: Unified Data Model (003)

## 1. Docs (US1, SC-001, SC-002, SC-006)

- Open `docs/architecture/data-model.md` on GitHub: three Mermaid ERDs render, and PNG copies exist in `docs/architecture/img/`.
- `features-and-scope.md` §5 and `architecture.md` §9.2 link to it with no conflicting enum or ID definitions (`grep -n "INTERNAL_TRANSFER\|uuid category_id" docs/` → only in historical notes).
- Pick five values from the mockups and find their rows in data-model.md §7 in under 2 minutes.

## 2. Device schema (US2, SC-003)

```bash
make mobile-test        # includes test/data/local/**: constraints, repositories, migrations
cd apps/mobile && dart run drift_dev schema steps lib/data/local/app_database.dart drift_schemas/  # no diff
```

The suite must show:
- fresh DB → all 15 tables + taxonomy v1 rows (15 roots and 47 leaves);
- `replaceSplits` with Σ ≠ parent → throws, nothing written;
- an amount of `0` on a purchase → constraint error;
- duplicate content hash → one `raw_messages` row;
- same fingerprint twice → one transaction;
- soft delete → hidden from `watchLedger`, restorable; purge after 30 days (FakeClock);
- raw body purge at `purge_after`;
- the v1 schema snapshot migration test passes.

### Mobile acceptance evidence

- `flutter test test/data/local` passed as part of the focused mobile run. This covers repository behavior (T011–T015), the v1-to-v2 migration and historical v2 repair under concurrent SQLite writes (T016), fresh schema and host reopen, and the clock-controlled maintenance job (T021).
- Drift regeneration matched both snapshots and all three verifier files. The `check-generated` recipe rejected unstaged changes, staged changes, and untracked generated files in a temporary Git checkout (T022).
- T017 Android Patrol SQLCipher open, write, close and reopen passed on a Samsung SM-A536E (Android 16) on 2026-12-18. The wrong-key case also passed on the device. The combined run returned a Patrol HTTP 500 for the second case, which passed when rerun independently with the `vault_reopen` tag. Host schema and reopen checks passed.

## 3. Server schemas (US3, SC-003, SC-004) - Measured

```bash
make core-test-integration        # schema_privacy_test, migration round-trip, isolation, outbox SKIP LOCKED
psql "$CORE_DATABASE_URL" -c 'SELECT count(*) FROM core.taxonomy_categories'   # 62
psql "$CORE_DATABASE_URL" -c 'SELECT * FROM ai.merchant_embeddings LIMIT 1'              # permission denied
psql "$CORE_DATABASE_URL" -c 'UPDATE core.audit_log SET action = action'       # permission denied (sf_core_app)
```

**Measured Execution (2026-11-10)**:
- `make core-test-integration`: 6 integration test suites passed (`TestCoreConstraints`, `TestMigrationsRoundTrip`, `TestOutboxSkipLockedAndIndex`, `TestReadinessIntegration`, `TestSchemaIsolation`, `TestSchemaPrivacyAndMoneyTypes`).
- Category count: `62` rows in `core.taxonomy_categories` matching taxonomy v1 specification.
- Schema isolation: `sf_core_app` cannot access `ai` schema (permission denied).
- App privileges: `sf_core_app` denied `UPDATE` and `DELETE` on `core.audit_log` (append-only enforced).

## 4. Taxonomy parity (US4, SC-005) - Measured

```bash
make generate && make check-generated     # YAML → SQL seed + mobile JSON + AI JSON, no drift
make catalog-test                         # three outputs hash-equal to canonical JSON; M01 labels present
```

**Measured Execution (2026-11-10)**:
- `make check-generated`: Exit code 0, 0 git diff across core SQL, mobile JSON, and AI JSON seeds.
- `make catalog-test`: 22 passed in 0.30s (pytest generator and parity suites green).

## 5. Human Review Checkpoint (Measured)

Review performed against `docs/architecture/data-model.md` §7 and Sprint 1 approved mockups (SC-001, SC-006):

| # | Mockup Value & Screen | Target Column / Expression in Data Model | Lookup Time | Status |
|---|---|---|---|---|
| 1 | S03: «اطمینان مدل: ۶۵٪» (Confidence badge) | `transactions.confidence` (`docs/architecture/data-model.md` §2 table `transactions`, §7 row 6) | < 15 s | Verified |
| 2 | S04: «کد پیگیری: ۱۲۳۴۵۶» (Tracking code) | `transactions.reference_code` (`docs/architecture/data-model.md` §2 table `transactions`, §7 row 9) | < 15 s | Verified |
| 3 | S05: «مدل و نسخه دسته‌بندی» (Provenance pill) | `transactions.class_level`, `transactions.model_id`, `transactions.prompt_version` (table `transactions`, §7 row 14) | < 20 s | Verified |
| 4 | S07: «آخرین مانده اعلامی» (Reported balance) | `accounts.reported_balance_minor` (`docs/architecture/data-model.md` §2 table `accounts`, §7 row 16) | < 15 s | Verified |
| 5 | S08: «تتر: ۶۷,۲۵۰ تومان» / crypto price freshness | `crypto_assets.value_irr_minor`, `crypto_assets.priced_at`, `crypto_assets.is_stale` (`docs/architecture/data-model.md` §2 table `crypto_assets`, §7 row 19–20) | < 20 s | Verified |

### Completeness Audit (FR-001 & FR-003):
- **Owner per table**: Every table in §2 (device: 15 tables, core: 11 tables, ai: 4 tables) has an explicit assigned feature/service owner.
- **Retention policy**: Retention is explicitly specified for all raw data, audit logs, outbox tables, and trash life-cycles (30-day soft-delete trash recovery).
- **3NF & Normalization**: Normalization and normalization exceptions (such as FTS5 virtual tables and calculated balance denormalization caches) are documented with design justifications.
