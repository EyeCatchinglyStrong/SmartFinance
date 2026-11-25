---

description: "Task list for 017-privacy-shredding"
---

# Tasks: Privacy Audit, Transparency & Crypto-Shredding

**Input**: `specs/017-privacy-shredding/`. Sealed contract: `openapi.yaml` (`DELETE /v1/me`, `DELETE /v1/devices/me`; fragment `contracts/openapi-account.yaml`). Event `user.deleted` from 007.

**Prerequisites**: 001 (UoW, outbox), 005 (device challenge auth, DEK/KEK provider, refresh tokens, Keystore channel), 006 parser + scrubber, 007 `user.deleted` consumer + T039 placeholder, 014 `BackupExporter.exportJson()`, 015 S14 link.

**Tests**: Required.

**Sprint**: 3. Branches `sprint3/feat/core-account-deletion` [back], `sprint3/feat/app-privacy` [front] from fresh `main`.

## Design Gate *(required before `[front]` work)*

| Screen | Assets | Status |
|---|---|---|
| S15 Privacy Audit | `docs/design-system/screens/s15_privacy_audit_shredding.{html,png}` | APPROVED 2026-10-31 → **PENDING RE-APPROVAL** after T001; T013–T015 blocked |
| M02 Crypto-shred dialog | `m02_crypto_shred_dialog.{html,png}` | APPROVED 2026-10-31 → **PENDING RE-APPROVAL** after T001; T018 blocked |
| c23 Outbound data log | `c23_outbound_log.{html,png}` (T001) | **PENDING** → T017 blocked |
| c24 Shredding progress | `c24_shred_progress.{html,png}` (T001) | **PENDING** → T018 blocked |

## Format: `[ID] [P?] [Story] [domain] Description`

---

## Phase 1: Setup

- [ ] T001 [design] Fix S15 and M02 copy to match architecture §7.7 (server rows deleted and encrypted fields unreadable immediately; encrypted backups age out within 7 days; merged anonymous category votes remain), replace the S15 sample SMS name with a synthetic one, and create `c23_outbound_log` and `c24_shred_progress` (HTML+PNG); catalog rows Pending
- [x] T002 [back] Amend ADR-0008 "Consequences" with the key-outside-backup rule (research R2) and write `docs/security/data-protection.md` (device SQLCipher + Keystore, server envelope fields, `user_keys` excluded from dumps, shredding steps, what remains and for how long) (FR-050, rubric #30)
- [ ] T003 [back] Merge `contracts/openapi-account.yaml` into `openapi.yaml` (add 200/4xx examples), `oasdiff breaking` = 0
- [ ] T004 [devops] Regenerate the Dart client for the new operations

---

## Phase 2: Foundational (backend)

- [x] T005 [back] Write migration test, then add migration `0000NN_core_user_keys` (create `core.user_keys`, copy `users.dek_wrapped/kek_id`, drop the columns, make phone fields nullable) and update 005's DEK provider to read from it; update `docs/architecture/data-model.md` §3
- [x] T006 [back] Write tests, then implement `usecase/account/registry.go` (`UserDeletionHandler`, ordered registration) and register 005's handlers (revoke devices, delete Redis refresh families) in the composition root (FR-042, research R1)

---

## Phase 3: User Story 4 - Server deletion (Priority: P1) 🎯 MVP

- [x] T007 [US4] [back] Write integration tests (all handlers run; handler failure rolls back incl. key deletion; second call → 204; outbox `user.deleted` row with contributor HMAC; audit entry; re-signup with same phone creates a new user), then replace 007's placeholder with the full `usecase/account/delete.go` (FR-041)
- [x] T008 [US4] [back] Write integration tests, then implement `account_controller.go`: `DELETE /v1/me` and `DELETE /v1/devices/me` (guest revoke; `delete_linked_user=true` requires `did` linked to the user; 5/h/device rate limit) (FR-040, research R3)
- [x] T009 [P] [US4] [back] Switch the admin CLI `api user delete --phone` to the same use case with an audit entry (FR-043)
- [ ] T010 [US4] [ai] Add an integration test in `services/ai` that a `user.deleted` message published by core's outbox relay removes the contributor's votes within 60 s and is idempotent on redelivery (SC-002; consumer from 007 T038)
- [x] T011 [US4] [devops] Write `scripts/db/test_backup_shred.sh` and a CI job: seed a user with envelope fields → `pg_dump --exclude-table=core.user_keys` → delete user → restore dump into a fresh DB → assert 0 decryptable `*_enc` fields for that user (SC-003)

---

## Phase 4: Device foundations

- [ ] T012 [front] Write tests (field-name extraction from nested JSON, path templating, no values stored, 500-row / 30-day pruning), then add drift table `outbound_audit` (schema step) and `outbound_audit_interceptor.dart` on the 005 API client (FR-010, FR-011, research R5)

---

## Phase 5: User Story 1 & 3 - S15 (Priority: P1/P2)

- [ ] T013 [US1] [front] (Blocked by S15 re-approval) Write widget + golden tests against the re-approved `s15_privacy_audit_shredding.png`, then implement `privacy_page.dart` on `/privacy` (FR-001)
- [ ] T014 [US1] [front] (Blocked by S15 re-approval) Write tests (latest raw message used; synthetic fallback labelled; typed text debounced; network guard → 0 calls; text never logged or sent to Sentry), then implement `scrubber_panel.dart` using the 006 parser + scrubber (FR-002, SC-005)
- [ ] T015 [US3] [front] (Blocked by S15 re-approval) Write tests, then implement `storage_facts.dart` (cipher version, hardware-backed key via the Kotlin channel, counts, DB size, template count) and the JSON download via 014 (FR-020, FR-021, research R6)
- [ ] T016 [P] [US3] [front] Add `isInsideSecureHardware` and `deleteKey` methods to the existing Kotlin Keystore channel with instrumented tests

---

## Phase 6: User Story 2 - Outbound log (Priority: P2)

- [ ] T017 [US2] [front] (Blocked by c23 approval) Write widget + golden tests, then implement `outbound_log_page.dart` (`/privacy/outbound`); scan test over the E2E run → 0 values (SC-004)

---

## Phase 7: User Story 4 - Device shredding (Priority: P1)

- [ ] T018 [US4] [front] (Blocked by M02 re-approval + c24 approval) Write tests (exact normalized phrase «حذف کامل» enables the button), then implement `shred_dialog.dart` and the c24 progress state (FR-030)
- [ ] T019 [US4] [front] Write tests with fakes (signed-in: `DELETE /v1/me` then wipe; guest: `DELETE /v1/devices/me`; network down → wipe + `pending_deletion`; token expired → device-challenge path; killed mid-wipe → resume from `shred_in_progress`), then implement `shred_service.dart` (FR-031, research R4)
- [ ] T020 [US4] [front] Android instrumented test: after shred, DB file/WAL/SHM, Keystore alias, secure storage (except marker), WorkManager jobs, notifications, and export temp dir are gone (SC-001)

---

## Phase 8: Polish

- [ ] T021 [front] Patrol E2E `integration_test/privacy_test.dart`: S14 → S15 → scrubber → outbound log → M02 → S01 fresh
- [x] T022 [P] [back] API test matrix (204, 401, 403, 429) and update `specs/RUBRIC-COVERAGE.md` (#30 data protection, #10 endpoints)

---

## Dependencies & Execution Order

```text
Backend: T002–T006 → T007–T011
Device:  T012 → T013–T016 (after S15 re-approval) → T017 (after c23) → T018–T020 (after M02/c24)
Design:  T001 (independent; gates only the device UI tasks above)
Polish:  T021–T022 after both chains
```

013 (T024) and 016 (T023) register their handlers with T006's registry when they land.

## Working without waiting

Each cross-team dependency below has a way to start now. Contracts are sealed, so coding against them, with fakes, is safe.

| Depends on | Owned by | How to start without it |
|---|---|---|
| 005 ports (`Encryptor`, refresh store) | Sprint 1 back | Code against the 005 ports in `specs/005-onboarding-auth/contracts/README.md` §2 (`TokenIssuer`, `RefreshStore`, `RateLimiter`, `Encryptor`, `PhoneHasher`). If they aren't on `main`, copy the interfaces verbatim into `internal/domain/ports/auth.go` and use in-memory fakes from `internal/testing/fakes/`; tell 005's owner, since identical signatures merge trivially. Auth middleware in tests: inject claims directly with a test helper. |
| 006 parser + scrubber (S15 panel, T014) | Sprint 1 front | Call the scrubber through its public Dart API; if 006 isn't merged, write T014's widget against a `Scrubber` interface with a fake that applies the shared `testdata/scrubber-vectors.json`. |
| 007 `user.deleted` consumer (T010) | Sprint 1 ai | Producers and consumers code against the proto message and routing key; tests use the in-memory broker fake from 001/007, so neither side waits for the other's service. |
| 014 JSON exporter (T015) | 014 front | Inject `BackupExporter` as an interface; use a fake until 014 T010 merges. |
| S15/M02 re-approval, c23, c24 | designer | UI tasks marked *(Blocked by … approval)* wait for the designer; everything else in the feature (data, logic, tests) can start now. |

## Notes

- Issue export labels: per tag + `feature:017-privacy-shredding`; milestone `017 privacy-shredding`.
- Test SMS and names are synthetic; never copy a real message into fixtures or the mockup.
