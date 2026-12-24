---

description: "Task list for 016-cloud-sync"
---

# Tasks: Opt-In Encrypted Cloud Sync & Restore

**Input**: `specs/016-cloud-sync/`. Sealed contract: `openapi.yaml` tag `sync` (fragment `contracts/openapi-sync.yaml`).

**Prerequisites**: 001 (UoW, Jalali kernel helper), 003 device tables with `version/updated_at/deleted_at` + background-isolate opener, 005 (user tokens, DEK/KEK, Idempotency, rate limiter, audit), 012 `budgets`, 015 `syncStatusProvider` interface + S14, 017 deletion registry (FR-032 only).

**Tests**: Required.

**Sprint**: 4. Branches `sprint4/feat/core-sync` [back], `sprint4/feat/app-sync` [front] from fresh `main`.

## Design Gate *(required before `[front]` work)*

| Screen | Assets | Status |
|---|---|---|
| S14 sync block | `s14_settings_security.{html,png}` | APPROVED (Mohammad Yavari, 2026-11-21) |
| M05 backup card | `m05_notifications_modal.{html,png}` | APPROVED (Mohammad Yavari, 2026-11-21) |
| c20 Sync consent | `c20_sync_consent.{html,png}` (T001) | APPROVED (Mohammad Yavari, 2026-11-21) |
| c21 Restore prompt | `c21_sync_restore.{html,png}` (T001) | APPROVED (Mohammad Yavari, 2026-11-21) |
| c22 Turn off sync | `c22_sync_turn_off.{html,png}` (T001) | APPROVED (Mohammad Yavari, 2026-11-21) |

## Format: `[ID] [P?] [Story] [domain] Description`

---

## Phase 1: Setup — design, contracts, data

- [x] T001 [design] Create `c20_sync_consent`, `c21_sync_restore`, `c22_sync_turn_off` (HTML+PNG) in `docs/design-system/screens/`; c20 copy must state exactly what the server can read (amounts, dates, categories) vs. what is encrypted vs. never sent, consistent with ADR-0008; catalog rows Pending
- [x] T002 [back] Merge `contracts/openapi-sync.yaml` into `services/core/api/openapi.yaml` if not merged by the planning PR; `oasdiff breaking` against `main` = 0
- [x] T003 [P] [back] Write `testdata/sync-lww-vectors.json` (≥ 40 cases: newer/older timestamp, same timestamp higher version, device tiebreak, tombstone newer/older, identical replay) (research R1)
- [x] T004 [devops] Regenerate the Dart client for tag `sync`; extend `check-generated`
- [x] T005 [back] Write migration test, then add `0000NN_core_replica.{up,down}.sql` (six replica tables, `sync_devices`, `monthly_rollups`, `replica_seq`, `(user_id, server_seq)` indexes, `replica_changes` UNION ALL view, grants); update `docs/architecture/data-model.md` §3 + ERD

---

## Phase 2: Foundational (backend)

- [x] T006 [P] [back] Write tests (each table: allowed fields accepted, unknown → `invalid_fields`, MinorUnits parsing, clock skew > 5 min → `clock_skew`), then implement `usecase/sync/allowlist.go` + validation (FR-002, FR-005)
- [x] T007 [P] [back] Write tests (round-trip, AAD binding to table/id/field, wrong user DEK fails), then implement `infrastructure/envelope/user_fields.go` on 005's DEK provider (research R4)
- [x] T008 [back] Write integration tests from the LWW vectors, then implement `replica_repository.go` single-statement LWW upsert with `RETURNING server_seq` (research R2–R3)
- [x] T009 [back] Write integration tests (insert, update changing category/amount/month, tombstone, split replaces parent amount, nightly recompute equals incremental), then implement `rollups.go` delta maintenance and the core-worker consistency job (research R5)

---

## Phase 3: User Story 1 & 2 - Push and pull (Priority: P1) 🎯 MVP

- [x] T010 [US1] [back] Write integration tests (500-record batch in one transaction; failure on record 400 rolls back the batch; same `Idempotency-Key` replay → same response; different body → 409; > 1 MB → 413; 61st push/h → 429; guest token → 403), then implement `push.go` and `POST /v1/sync/push` (FR-001–FR-003, rubric #17)
- [x] T011 [US2] [back] Write integration tests (cursor paging across tables, `has_more`, decrypted fields, other user's rows never returned), then implement `pull.go` and `GET /v1/sync/pull` (FR-004)
- [x] T012 [P] [US3] [back] Write tests, then implement `status.go` and `GET /v1/sync/status` (record count, last push, devices in 30 d)
- [x] T013 [back] Encryption scan test: after the suite, dump replica tables and captured logs, grep for synthetic merchant/note/alias/last-4 markers → 0 (SC-002)

---

## Phase 4: Device engine

- [ ] T014 [front] Write migration + trigger tests (insert/update on six tables → `sync_changes`; no entry while `sync_apply_guard` is set), then add the drift schema step and `change_tracker.dart` (FR-010, research R6)
- [ ] T015 [P] [front] Write tests (each table fixture → exact field list; raw SMS / crypto address / token markers absent), then implement `sync_mapper.dart` both directions (FR-030, SC-003, research R8)
- [ ] T016 [front] Write tests with a fake API (push batches of 500, resume after failure at batch 7, stale → pull applies newer, pull page applied atomically with LWW vectors, backoff on 429 with `Retry-After`, 401 → refresh → retry, account deleted → stop + clear state), then implement `sync_engine.dart` (FR-011, FR-012, SC-004)
- [ ] T017 [front] Write tests, then implement `sync_scheduler.dart` (foreground 30 s debounce, WorkManager 6 h unmetered/charging, start-up catch-up > 6 h) and `sync_status_impl.dart` overriding 015's `syncStatusProvider` (FR-013, research R7)

---

## Phase 5: Device UX

- [ ] T018 [US1] [front] (Blocked by c20 approval) Write widget + golden tests, then implement `consent_sheet.dart` and the S14 enable flow (guest → S16 first)
- [ ] T019 [US3] [front] (Blocked by c21 approval) Write tests, then implement `restore_sheet.dart` after sign-in when `has_replica` (restore / later; guest data kept and pushed) (FR-020)
- [ ] T020 [US1] [front] (Blocked by M05 re-approval) Produce the `backup_completed` M05 notification on first success and on recovery after errors; renderer + ARB keys with golden
- [ ] T021 [US4] [front] (Blocked by c22 approval) Write tests, then implement `turn_off_sheet.dart` (stop only / stop + `DELETE /v1/sync/replica`)

---

## Phase 6: User Story 4 & integrations (Priority: P2)

- [x] T022 [US4] [back] Write integration tests, then implement `delete_replica.go` + `DELETE /v1/sync/replica` (one transaction, audit entry) (FR-031)
- [x] T023 [back] Register a `UserDeletionHandler` with 017's registry deleting replica rows, rollups, and `sync_devices`; integration test (FR-032)
- [x] T024 [P] [back] Write tests, then implement `summary.go` + `GET /v1/dashboard/summary` reading only `monthly_rollups`; add aggregate `synced_users`, `replica_rows` to `/admin/v1/stats` (counts only, INV-9) (FR-040, FR-041)

---

## Phase 7: Polish

- [x] T025 [back] API test matrix for every `sync` operation (200/204, 400, 401, 403, 404, 409, 413, 422, 429) and 200 + 4xx `examples` in `openapi.yaml` (rubric #4, #10)
- [ ] T026 [front] Two-emulator Patrol E2E `integration_test/sync_test.dart`: enable on A → restore on B → edit on A → pull on B; record SC-001
- [x] T027 [P] [devops] Add push (500 records) and summary scenarios + seed script `scripts/perf/seed_replica.sql` to the 020 k6 suite (synthetic users)
- [x] T028 [P] [back] Update `specs/RUBRIC-COVERAGE.md` (#17 push transaction, #44 rollups) and architecture §7.6 with the implemented protocol

---

## Dependencies & Execution Order

```text
T001 (design) ∥ T002–T005 → T006–T009 → back US1/US2 (T010–T013) → T022–T024
Device: T004 + T010/T011 (or fakes) → T014–T017 → T018–T021 (after mockups)
Polish after both sides
```

## Working without waiting

Each cross-team dependency below has a way to start now. Contracts are sealed, so coding against them, with fakes, is safe.

| Depends on | Owned by | How to start without it |
|---|---|---|
| 005 ports (DEK `Encryptor`, user tokens, Idempotency, rate limit) | Sprint 1 back | Code against the 005 ports in `specs/005-onboarding-auth/contracts/README.md` §2 (`TokenIssuer`, `RefreshStore`, `RateLimiter`, `Encryptor`, `PhoneHasher`). If they aren't on `main`, copy the interfaces verbatim into `internal/domain/ports/auth.go` and use in-memory fakes from `internal/testing/fakes/`; tell 005's owner, since identical signatures merge trivially. Auth middleware in tests: inject claims directly with a test helper. |
| Sync endpoints for the device engine (T014–T021) | 016 back | Call the endpoint through a fake HTTP layer (`http/testing.dart` `MockClient` or a Dio adapter) that returns the request/response `examples` from `openapi.yaml`; the contract is sealed, so the real server drops in later. If the generated Dart client isn't on `main` yet, write a thin typed wrapper for just these operations and replace it when the generator lands. |
| LWW vectors (T003) | 016 back | T003 is the first back task; T016 can start from the spec's LWW rule and switch to the shared file when it merges. |
| c20–c22 mockups, S14/M05 re-approval | designer | UI tasks marked *(Blocked by … approval)* wait for the designer; everything else in the feature (data, logic, tests) can start now. |

## Notes

- Issue export labels: per tag + `feature:016-cloud-sync`; milestone `016 cloud-sync`.
- Fixtures use synthetic merchants/notes with unique markers so leak scans are exact.

## Phase 8: Convergence

- [ ] T029 [front] Test restore with two remote pages and a guest-only row. Verify each page merges atomically using the LWW resolver, the guest row survives and its push starts only after the final page per T016, T019, FR-012 and FR-020 (missing)
