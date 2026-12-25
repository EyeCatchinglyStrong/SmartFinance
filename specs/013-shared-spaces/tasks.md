---

description: "Task list for 013-shared-spaces"
---

# Tasks: Shared Spaces & Bill Splitting

**Input**: `specs/013-shared-spaces/`. Sealed contract: `openapi.yaml` tag `spaces` (fragment `contracts/openapi-spaces.yaml`).

**Prerequisites**: 001 (`kernel/money.Allocate`, UoW, Receive[T]), 005 (user auth, KEK key provider, rate limiter, Idempotency middleware, audit writer), 004 kit, 008 S05 detail, 017 deletion registry (FR-051 only).

**Tests**: Required.

**Sprint**: 4. Branches `sprint4/feat/core-spaces` [back], `sprint4/feat/app-spaces` [front] from fresh `main`.

## Design Gate *(required before `[front]` work)*

| Screen | Assets | Status |
|---|---|---|
| S11 Shared Spaces | `docs/design-system/screens/s11_shared_spaces.{html,png}` | APPROVED (Mohammad Yavari, 2026-10-31) |
| S12 Space Detail & Splitter | `s12_space_detail_splitter.{html,png}` | APPROVED (2026-10-31) |
| c12 Create / join sheet | `c12_space_create_join.{html,png}` (T001) | APPROVED (Mohammad Yavari, 2026-11-21) |
| c13 Add expense sheet + S05 «اشتراک در فضا» | `c13_space_add_expense.{html,png}` (T001) | APPROVED (Mohammad Yavari, 2026-11-21) |
| c14 Space settings sheet | `c14_space_settings.{html,png}` (T001) | APPROVED (Mohammad Yavari, 2026-11-21) |
| c15 App menu sheet (S02 → S11/S13/S14) | `c15_app_menu.{html,png}` (T002) | APPROVED (Mohammad Yavari, 2026-11-21) |
| S11 empty / guest state | `c16_spaces_empty.{html,png}` (T001) | APPROVED (Mohammad Yavari, 2026-11-21) |

## Format: `[ID] [P?] [Story] [domain] Description`

---

## Phase 1: Setup — design, data, contracts

- [x] T001 [design] Create mockups `c12_space_create_join`, `c13_space_add_expense` (payer picker, `AmountField`, description, split mode tabs equal/exact/percent, per-member rows with live remainder, S05 «اشتراک در فضا» action and space picker), `c14_space_settings` (rename, invite code with share/rotate, members with placeholder add/remove, transfer ownership, leave/delete with zero-balance rule), `c16_spaces_empty` (guest sign-in prompt + no-spaces state) in `docs/design-system/screens/` as HTML+PNG; Receipt tokens only, offline fonts, RTL, synthetic names; catalog rows Pending
- [x] T002 [P] [design] Create `c15_app_menu.{html,png}`: sheet from the S02 top bar listing «فضاهای اشتراکی», «گزارش‌ها و خروجی», «تنظیمات و امنیت», «ممیزی حریم خصوصی»; catalog row Pending (shared by 013, 014, 015, 017)
- [x] T003 [P] [back] Write `testdata/split-allocation-vectors.json` (≥ 60 cases: equal/percent/exact, 1 Rial over 3, 20 members, zero weights, max int64-safe totals) with expected shares (FR-011, SC-002)
- [x] T004 [back] Merge `contracts/openapi-spaces.yaml` into `services/core/api/openapi.yaml` (if not already merged by the planning PR), run `oasdiff breaking` against `main` (0 breaking), and lint with Redocly/Spectral in CI
- [x] T005 [devops] Regenerate the Dart client (`apps/mobile/packages/smartfinance_api`) for the `spaces` tag via `make generate`; extend `check-generated`
- [x] T006 [back] Write migration test, then add `services/core/migrations/0000NN_core_spaces.{up,down}.sql` per data-model (tables, partial unique owner index, deferred Σ-shares constraint trigger, cursor index, grants for `sf_core_app`); update `docs/architecture/data-model.md` §3 + core ERD

---

## Phase 2: Foundational (backend)

- [x] T007 [P] [back] Write tests from the shared vectors, then confirm/extend `kernel/money.Allocate` for weights and deterministic tie order (research R1)
- [x] T008 [P] [back] Write tests (round-trip, AAD mismatch fails, DEK destroy makes ciphertext unreadable), then implement `infrastructure/envelope/space_keys.go` (`SpaceKeyring`) on 005's KEK provider (FR-003, research R4)
- [x] T009 [back] Write tests, then implement domain entities (`Space`, `SpaceMember`, `SpaceExpense`, `Share`, `Settlement`, invariants: shares sum, ≤ 20 members, IRR only), ports, and the GORM `space_repository.go` with integration tests on Postgres
- [x] T010 [P] [back] Write tests (balances sum to 0, greedy ≤ n−1 transfers and zeroes all balances over 1,000 random vectors), then implement `usecase/spaces/balances.go` (single SQL aggregate) and `settlement_plan.go` (FR-020, SC-003, research R2–R3)
- [x] T011 [P] [back] Write tests, then implement `SpaceMembershipMiddleware` (non-member → 404) and `RequireSpaceRole(owner)` (→ 403) (FR-002, research R7)

---

## Phase 3: User Story 1 - Create and invite (Priority: P1) 🎯 MVP

- [x] T012 [US1] [back] Write integration tests (create → owner + code; join valid/expired/rotated/wrong; claim placeholder; 11th failure → 429 with `Retry-After`; idempotent create), then implement `create.go`, `join.go`, invite HMAC + rotation, Redis join-failure counter, and controller routes `POST /v1/spaces`, `GET /v1/spaces`, `POST /v1/spaces/join`, `POST …/invite-code:rotate` (FR-030, research R5)

---

## Phase 4: User Story 2 - Shared expenses (Priority: P1)

- [x] T013 [US2] [back] Write integration tests (equal/exact/percent, exact mismatch → 422 with `invalid_params`, retry with same `Idempotency-Key` → same expense, different body → 409, non-member payer → 422, rollback on share insert failure leaves no expense), then implement `expenses.go` in one UoW and routes `GET/POST /v1/spaces/{id}/expenses`, `DELETE …/expenses/{eid}` with cursor paging (FR-010, rubric #17)

---

## Phase 5: User Story 3 - Balances and settlements (Priority: P1)

- [x] T014 [US3] [back] Write integration tests (pending → confirmed by receiver only, double confirm idempotent, sender confirm → 403, cancelled excluded), then implement `settlements.go`, `GET /v1/spaces/{id}`, `GET …/settlement-plan`, `POST …/settlements`, `POST …/settlements/{sid}:confirm` (FR-021)
- [x] T015 [US3] [back] Audit entries for every FR-050 action (IDs only) and an encryption-leak scan test: after the suite, grep Postgres dumps, captured logs, and a fake Sentry transport for the synthetic nicknames/descriptions → 0 hits (FR-003, FR-050, SC-004)

---

## Phase 6: Device (P1 stories)

- [x] T016 [US1] [front] Implement the S11 V2 shared spaces overview in `spaces_page.dart`, `space_controller.dart`, and `space_cache.dart`, with the `/spaces` route from c15, a session cache, and populated, guest/empty, and offline widget and golden tests (FR-040, research R8).
  - [ ] Add the Drift `space_cache` migration for persistent per-space details and `transactions.space_expense_id` for the T019 expense link.
- [ ] T017 [US1] [front] (Blocked by c12 approval) Write tests, then implement `create_join_sheet.dart` (create, join by code, claim placeholder, 429/expired error copy via c04)
- [x] T018 [US2] [front] (Blocked by c13 approval) Write tests using the shared vectors for `split_allocator.dart` (Dart mirror of Go), then implement `add_expense_sheet.dart` with live remainder and `Idempotency-Key` per submit (FR-011)
- [ ] T019 [US2] [front] (Blocked by c13 approval) Write tests, then implement `share_to_space_action.dart` on S05: description pre-filled from the scrubbed merchant name (never raw SMS), editable; stores `space_expense_id` (FR-041)
- [ ] T020 [US4] [front] (Blocked by c14 approval) Write tests, then implement `space_settings_sheet.dart` (owner vs member actions, zero-balance guards with server 409 mapping)
- [ ] T021 [US3] [front] Write widget + golden tests against `s12_space_detail_splitter.png`, then implement `space_detail_page.dart` (my balance, totals, plan rows, «پرداخت کردم»/«تأیید وصول», expense list with paging)
- [x] T022 [P] [US3] [front] Write tests, then implement `share_summary.dart` (ARB text + PNG from `RepaintBoundary`, `share_plus`, temp file deleted) (FR-042, research R9)

---

## Phase 7: User Story 4 - Manage (Priority: P2)

- [x] T023 [US4] [back] Write integration tests, then implement `members.go` and routes `PATCH/DELETE /v1/spaces/{id}`, `POST …/members`, `DELETE …/members/{mid}` (rename, transfer ownership, placeholder add/remove, leave; zero-balance → 409 otherwise)
- [x] T024 [US4] [back] Register a `UserDeletionHandler` with the 017 registry: tombstone memberships (`kind = deleted`, nickname ciphertext replaced), keep balances; integration test (FR-051)

---

## Phase 8: Polish

- [x] T025 [back] API test matrix for every `spaces` operation covering 200/201/204, 400/422, 401, 403, 404, 409, 429; add 200 + 4xx `examples` to each operation in `openapi.yaml` (rubric #4, #10)
- [ ] T026 [front] Two-device Patrol E2E `integration_test/spaces_test.dart` against `make dev-up`: create → join → 4 expenses → settle; record SC-001
- [x] T027 [P] [devops] Add the spaces scenario (`GET /v1/spaces/{id}` with 2,000 expenses) to the 020 k6 suite seed script `scripts/perf/seed_spaces.sql` (synthetic data)
- [x] T028 [P] [back] Update `specs/RUBRIC-COVERAGE.md` (#2 RBAC adds space roles, #11 E2E, #17 atomic expense write) and `docs/architecture/backend-architecture.md` with the spaces module

---

## Dependencies & Execution Order

```text
T001–T002 (design) ∥ T003–T006 → T007–T011 → US1 back (T012) → US2 back (T013) → US3 back (T014–T015)
Device: T005 + T012 → T016 → T021–T022; T017/T018/T019/T020 after their mockups
US4: T023 → T024 (needs 017 registry)
```

## Working without waiting

Each cross-team dependency below has a way to start now. Contracts are sealed, so coding against them, with fakes, is safe.

| Depends on | Owned by | How to start without it |
|---|---|---|
| 005 auth ports, Idempotency middleware | Sprint 1 back | Code against the 005 ports in `specs/005-onboarding-auth/contracts/README.md` §2 (`TokenIssuer`, `RefreshStore`, `RateLimiter`, `Encryptor`, `PhoneHasher`). If they aren't on `main`, copy the interfaces verbatim into `internal/domain/ports/auth.go` and use in-memory fakes from `internal/testing/fakes/`; tell 005's owner, since identical signatures merge trivially. Auth middleware in tests: inject claims directly with a test helper. |
| Spaces endpoints for the device tasks (T016–T022) | 013 back | Call the endpoint through a fake HTTP layer (`http/testing.dart` `MockClient` or a Dio adapter) that returns the request/response `examples` from `openapi.yaml`; the contract is sealed, so the real server drops in later. If the generated Dart client isn't on `main` yet, write a thin typed wrapper for just these operations and replace it when the generator lands. |
| Split allocation vectors (T003) | 013 back | T003 is the first back task; the Dart allocator (T018) can start from the spec's examples and switch to the shared file when it merges. |
| c12–c16 mockups | designer | UI tasks marked *(Blocked by … approval)* wait for the designer; everything else in the feature (data, logic, tests) can start now. |

## Notes

- Issue export labels: per tag + `feature:013-shared-spaces`; milestone `013 shared-spaces`.
- Nicknames in fixtures are generic synthetic names; never real members' phones or names.

## Phase 9: Convergence

- [ ] T029 [front] Complete the UI portion of T018 in add_expense_sheet.dart. Use the tested split allocator, show the live remainder, prevent unbalanced submissions and reuse one Idempotency-Key across retries of the same submission per FR-010 and FR-011 (missing)
