---

description: "Task list for 005-onboarding-auth"
---

# Tasks: Onboarding, Permissions, Phone OTP Auth & App Lock

**Input**: `specs/005-onboarding-auth/` + sealed contract `services/core/api/openapi.yaml` (devices, auth, me, admin paths).

**Prerequisites**: 001 (skeleton, generated client), 002 (Compose with Redis, secrets mounting), 003 (users/devices/audit tables, `SettingsRepository`), 004 (kit widgets + route map + redirect hook).

**Tests**: Required. Test tasks precede implementation in every story.

## Design Gate *(required before `[front]` work)*

| Screen | Assets | Status |
|---|---|---|
| S01 | `docs/design-system/screens/s01_splash_permissions.{html,png}` | APPROVED (Mohammad Yavari, 2026-10-31) |
| M03 | `m03_sms_permission_modal.{html,png}` | APPROVED (2026-11-06) |
| S16 | `s16_auth_login_signup.{html,png}` | APPROVED (2026-11-06) |
| M04 | `m04_app_lock_modal.{html,png}` | APPROVED (2026-11-06) |
| c06 (PIN setup, permission-denied, OTP errors) | `c06_onboarding_auth_states.{html,png}` | **PENDING**, so T041, T047, and T052's error states are blocked |

## Format: `[ID] [P?] [Story] [domain] Description`

---

## Phase 1: Setup

- [x] T001 [P] [design] Create `docs/design-system/screens/c06_onboarding_auth_states.{html,png}` with three panels: (a) M04 layout in "set PIN" and "confirm PIN" modes plus a mismatch error; (b) S01 permission-denied state (notification-only and manual-mode explanations with a "grant later" action); (c) S16 OTP error states (wrong code with remaining tries, expired code, rate-limited with wait time, delivery-failed suggesting the other channel). Offline, `lang="fa"`, Receipt tokens only; add a catalog row as Pending
- [ ] T002 [P] [devops] Add `make dev-secrets` (`scripts/dev/gen-secrets.sh`) generating an Ed25519 JWT key, OTP HMAC key, phone pepper, KEK, and ALTCHA key into `deploy/compose/secrets/` (git-ignored); mount them as Compose secrets for `core-api`; add the 005 env keys from contracts §3 to `deploy/compose/.env.example` (`OTP_PROVIDER=fake`) and `services/core/.env.example`
- [x] T003 [P] [back] Add Go dependencies (`golang-jwt/jwt/v5`, `altcha-lib-go`, `redis/go-redis/v9`, `go-redis/redis_rate/v10`) and `internal/infrastructure/redis/client.go` with a readiness check added to `/readyz` (`redis: ok|fail`, required); config fields in `bootstrap/config.go` loading `*_FILE` secrets, refusing to start in `production` if any secret is missing or `OTP_PROVIDER=fake` *(verified: `go-redis/v9` present, JWT/ALTCHA implemented with stdlib; `/readyz` redis check and production secret checks added)*

---

## Phase 2: Foundational (backend security primitives, TDD)

- [ ] T004 [P] [back] Write tests, then implement `internal/infrastructure/crypto/envelope.go` (`NewDEK`, wrap/unwrap with AES-256-GCM under `KEK_ID`, `Encrypt/Decrypt` with the DEK) and `phone_hasher.go` (HMAC-SHA256 with pepper over E.164); tests cover round-trip, wrong KEK fails, tampered ciphertext fails (FR-064)
- [x] T005 [P] [back] Write tests, then implement `internal/infrastructure/tokens/jwt/issuer.go` (EdDSA, claims per FR-031, `kid`, accepts the previous public key; rejects wrong `aud`, expired, `alg` ≠ EdDSA, `none`) (FR-031)
- [x] T006 [P] [back] Write tests (miniredis + real Redis integration), then implement `internal/infrastructure/tokens/refresh_redis/store.go` per research R5: issue, rotate, 10 s concurrent grace returns the same pair, reuse after grace revokes the family, `RevokeFamily` (FR-032, FR-055)
- [ ] T007 [P] [back] Write tests, then implement `internal/infrastructure/ratelimit/redis/limiter.go` (GCRA via redis_rate) and `internal/presentation/middleware/{rate_limit.go,client_ip.go}` setting `RateLimit-*` and `Retry-After`, 429 `rate-limited` problem, client IP per FR-054 (FR-051, FR-054)
- [x] T008 [P] [back] Write tests, then implement `internal/presentation/middleware/{auth.go,require_role.go}`: bearer parsing, signature/exp/aud checks, `auth:deny:{jti}` lookup, context subject (`user_id` or `device_id`) added to the slog context (rubric #26), `RequireRole(...)` → 403 `forbidden` (FR-060) *(verified: implemented as `user_auth.go`)*
- [ ] T009 [back] Add problem types (`unauthorized`, `forbidden`, `rate-limited`, `captcha-required`, `captcha-invalid`, `otp-invalid` with `remaining_attempts`, `otp-expired`, `otp-delivery-unavailable`, `device-already-registered`, `nonce-invalid`) to `internal/domain/exceptions/auth.go`, the recovery mapping, and `translation/{fa,en}.go`

**Checkpoint**: Security primitives are green and independently tested.

---

## Phase 3: User Story 4 - Backend identity, roles, abuse protection (Priority: P1) 🎯 MVP

**Goal**: All sealed endpoints (FR-030–FR-064, FR-070, FR-071).

**Independent Test**: quickstart "Backend walkthrough" + `make core-test-integration`.

### Tests for User Story 4

- [ ] T010 [P] [US4] [back] Write contract tests `tests/contract/auth_openapi_test.go` validating every 005 response against `openapi.yaml` (kin-openapi `openapi3filter`) for each documented status (FR-070)
- [x] T011 [P] [US4] [back] Write `internal/usecase/auth/register_device_test.go` (valid signature → device + guest pair; reused nonce → `nonce-invalid`; bad signature → 401; duplicate public key → 409) with fake clock and in-memory ports *(verified: implemented under `internal/usecase/devices/`)*
- [x] T012 [P] [US4] [back] Write `internal/usecase/auth/send_otp_test.go` (missing/reused/invalid CAPTCHA → 422; limits per FR-051 → 429 with retry-after; provider 5xx → one retry then 503 and the rate-limit slot refunded; new send replaces the old code; identical response for known vs unknown phone (FR-053); channel `bale` → provider called with `sam`/`bale`) *(verified: implemented in `otp_test.go` & `captcha_logout_test.go`)*
- [ ] T013 [P] [US4] [back] Write `internal/usecase/auth/verify_otp_test.go` (correct code → user created + DEK + device linked + audit in one UoW; injected failure on device link → nothing committed (rubric #17 rollback proof); wrong code → `remaining_attempts` decrements; 5th wrong → burned, 410; expired → 410; constant-time compare used) *(reopened: `OTPService.Verify` currently uses in-memory `s.users` without Postgres UoW/DEK rollback proof)*
- [x] T014 [P] [US4] [back] Write `tests/integration/auth/flow_test.go` (testcontainers Postgres + Redis, fake provider, httptest Ferz for the adapter test): full register → captcha → send → verify → me → refresh → reuse → logout; `/admin/v1/stats` as user (403) and admin (200, aggregates only); 401/403/404/409/422/429/503 each asserted (FR-071, SC-004)
- [x] T015 [P] [US4] [back] Write `tests/integration/auth/privacy_scan_test.go`: after the flow test, scan captured logs, `core.*` tables, audit `meta`, and Redis values for the test phone (any digit form), OTP codes, and tokens; zero matches (SC-006)

### Implementation for User Story 4

- [ ] T016 [US4] [back] Implement `internal/infrastructure/captcha/altcha/verifier.go` (challenge with expiry in salt params, verify, single-use marker in Redis, fail closed) and `GET /v1/auth/captcha` (FR-050)
- [ ] T017 [P] [US4] [back] Implement `internal/infrastructure/otp/fake/provider.go` (masked log line, last-code store for the `testhooks` build tag) and the test hook `GET /_test/otp/last` compiled only with `-tags testhooks` and routed only when `APP_ENV=ci` (FR-042)
- [ ] T018 [P] [US4] [back] Implement `internal/infrastructure/otp/ferz/provider.go` per research R1 with `httptest` contract tests in `provider_test.go` (request body for `sms` and `sam`/`bale`, destination without `+`, 3 s timeout, 4xx no retry, 5xx one retry); confirm the field names and base URL from the Ferz dashboard docs and record them in research R1 (FR-042, FR-043)
- [x] T019 [US4] [back] Implement use cases `internal/usecase/auth/{register_device.go,send_otp.go,verify_otp.go,refresh.go,logout.go,me.go}` so T011–T013 pass (UoW in verify; audit entries per FR-063) (FR-030, FR-033, FR-034, FR-040, FR-041) *(verified: implemented in `otp.go`, `captcha_logout.go`, `internal/usecase/devices/`; refresh rotation still pending T006)*
- [x] T020 [US4] [back] Implement controllers `internal/presentation/controllers/v1/{devices_controller.go,auth_controller.go,me_controller.go}` and routes with middleware stacks: rate limits per FR-051, auth on captcha/otp/me/logout, `RequireRole(user, admin)` on `/v1/me`; every DTO validated via `Receive[T]` with the openapi limits (FR-052) *(verified: implemented in `devices_controller.go` and `auth_otp_controller.go`)*
- [ ] T021 [US4] [back] Implement `internal/usecase/admin/stats.go` + `controllers/admin/stats_controller.go` (`/admin/v1/stats`, `aud=admin`, `RequireRole(admin)`, aggregate SQL only) and `cmd/api/admin.go` (`admin grant|revoke --phone`), with audit (FR-061, FR-062)
- [x] T022 [US4] [back] Wire everything in `wire/sets.go` (provider selection by `OTP_PROVIDER`), regenerate `wire_gen.go`, and add the Swagger "Authorize" bearer button working in `/docs` (rubric #4 try-it-out)

**Checkpoint**: Auth API complete; contract and integration suites green.

---

## Phase 4: User Story 1 - First launch, permissions, guest (Priority: P1)

**Goal**: S01, M03, permission flow, capture mode, redirect guard (FR-001–FR-006).

**Independent Test**: quickstart mobile steps 1–2.

### Tests for User Story 1

- [ ] T023 [P] [US1] [front] Write `test/features/onboarding/onboarding_controller_test.dart` (fake permission + channel APIs): grant-all → `full`; SMS denied + notification granted → `notification_only`; skip → `manual`; results persisted in `permissions_state_json`; `onboarding_completed_at` set on every exit path; resume re-reads OS state (FR-003–FR-005)
- [ ] T024 [P] [US1] [front] Write golden + widget tests for `SplashPermissionsPage` (S01) and `SmsRationaleSheet` (M03) against the approved mockups, plus `test/app/redirect_test.dart` (not onboarded → `/`; locked → `/lock`; else passthrough) (FR-001, FR-002, FR-006)
- [ ] T025 [P] [US1] [front] Write `test/features/onboarding/no_network_test.dart`: with an HTTP client that throws on any call, completing onboarding by all three paths makes zero requests (SC-003)

### Implementation for User Story 1

- [ ] T026 [US1] [front] Add the Android manifest permissions `READ_SMS`, `RECEIVE_SMS`, and a `NotificationListenerService` declaration (empty service class `SmsFinanceNotificationListener`, body arrives in 006) to `apps/mobile/android/app/src/main/AndroidManifest.xml`; extend `CapturePlugin.kt` with `openNotificationAccessSettings`, `isNotificationAccessGranted`, `setSecureFlag` (contracts §5)
- [ ] T027 [US1] [front] Implement `lib/features/onboarding/{onboarding_controller.dart,splash_permissions_page.dart,sms_rationale_sheet.dart}` with `onboardingStateProvider` and `captureModeProvider`, built from kit widgets only, matching S01/M03
- [ ] T028 [US1] [front] Implement `lib/app/redirect.dart` and register it in the 004 router hook (FR-006)
- [ ] T029 [US1] [front] (Blocked by T001 approval) Implement the permission-denied state on S01 per c06(b) with golden tests

---

## Phase 5: User Story 2 - Sign in with phone and code (Priority: P1)

**Goal**: S16 + device identity + token handling (FR-010–FR-014).

**Independent Test**: quickstart mobile step 3; patrol `sign_in_test.dart`.

### Tests for User Story 2

- [ ] T030 [P] [US2] [front] Write `test/features/auth/phone_normalizer_test.dart`: `09123456789`, `۰۹۱۲۳۴۵۶۷۸۹`, `٠٩١٢٣٤٥٦٧٨٩`, `+98 912 345 6789`, `0098912…`, `912-345-6789` → `+989123456789`; landlines (`021…`), short, and long inputs rejected; display `۰۹۱۲ ۳۴۵ ۶۷۸۹` (FR-010)
- [ ] T031 [P] [US2] [front] Write `test/core/identity/{device_identity_test.dart,token_store_test.dart,auth_interceptor_test.dart}`: key pair generated once and persisted; lazy registration on first API call; 401 → one single-flight refresh then retry; refresh failure → guest state and tokens wiped; tokens never logged (FR-013)
- [ ] T032 [P] [US2] [front] Write `test/features/auth/altcha_solver_test.dart`: solves a server-format challenge in an isolate; matches a Go-generated fixture (`testdata/altcha-fixture.json` produced by a Go test); reports duration (FR-012)
- [ ] T033 [P] [US2] [front] Write widget + golden tests for `LoginPage` (S16): channel toggle, disabled send on invalid phone, countdown 60 → 0 enables resend, OTP paste `۴۸۲۱۳`, guest bypass pops with no API call, no-network message (US2 AS1–AS8)

### Implementation for User Story 2

- [ ] T034 [US2] [front] Implement `lib/core/identity/{device_identity.dart,token_store.dart,auth_interceptor.dart}` and `authStateProvider` + `apiClientProvider` (generated 001 client with request-id, auth, refresh interceptors) (FR-013, FR-014)
- [ ] T035 [US2] [front] Implement `lib/features/auth/{phone_normalizer.dart,altcha_solver.dart,auth_controller.dart,login_page.dart}` matching S16 (FR-010–FR-012)
- [ ] T036 [US2] [front] (Blocked by T001 approval) Implement S16 error states per c06(c): wrong code with remaining tries, expired with resend, rate-limited with wait time from `Retry-After`, delivery-failed suggesting the other channel after 60 s
- [ ] T037 [US2] [front] Add a debug-menu entry (debug/staging builds) for "sign in" and "logout" until S14 exists; logout calls `/v1/auth/logout`, wipes tokens, keeps local data (US2 AS9)

---

## Phase 6: User Story 3 - App lock (Priority: P2)

**Goal**: M04 + PIN setup + biometric + auto-lock (FR-020–FR-022).

**Independent Test**: quickstart mobile step 4.

### Tests for User Story 3

- [ ] T038 [P] [US3] [front] Write `test/features/lock/app_lock_controller_test.dart` (FakeClock + fake lifecycle): background 59 s → unlocked, 61 s → locked; cold start with lock on → locked; 5 wrong PINs → 30 s cooldown, then 1 m, 5 m, 15 m; cooldown survives restart; turning the lock off needs the PIN (FR-021, FR-022)
- [ ] T039 [P] [US3] [front] Write `test/features/lock/pin_hasher_test.dart`: Argon2id with the research R8 parameters, random salt, verify ok/fail, hash never equals PIN, timing-safe compare (FR-020)
- [ ] T040 [P] [US3] [front] Write golden + widget tests for `LockPage` (M04): PinDots states, keypad delete, biometric button shown only when available and enrolled (strong), cooldown message

### Implementation for User Story 3

- [ ] T041 [US3] [front] (Blocked by T001 approval) Implement `lib/features/lock/pin_setup_page.dart` per c06(a) (set + confirm + mismatch)
- [ ] T042 [US3] [front] Implement `lib/features/lock/{pin_hasher.dart,app_lock_controller.dart,lock_page.dart}` with `local_auth` (strong only), the lifecycle observer, `FLAG_SECURE` via `setSecureFlag` while locked, `appLockProvider`, and the `/lock` overlay route

---

## Phase 7: E2E, devops, docs

- [ ] T043 [P] [front] Write patrol E2E tests `apps/mobile/integration_test/{onboarding_skip_test.dart,onboarding_grant_test.dart,sign_in_test.dart}` with screenshots on failure; `sign_in_test` reads the code from `/_test/otp/last`; record the onboarding timings for SC-001 (FR-004, FR-011, FR-072, rubric #11)
- [ ] T044 [devops] Extend the 002 `nightly.yml` emulator job: start the stack with `APP_ENV=ci` and a `core` image built with `-tags testhooks`, run the patrol suite, upload screenshots/videos as artifacts; never publish a `testhooks` image to GHCR
- [ ] T045 [P] [devops] Write `docs/security/abuse-protection.md`: ALTCHA flow and fallback, rate-limit table (FR-051), headers, enumeration resistance, Ferz failure handling, how to rotate the JWT key/KEK/pepper (rubric #55, #62)
- [ ] T046 [P] [back] Add a k6 smoke script `services/core/tests/load/auth_verify.js` (50 VUs, fake provider, 2 min) and record p95 in quickstart "Measured" (SC-005)
- [x] T047 [back] Update `specs/RUBRIC-COVERAGE.md` rows #2, #10, #11, #17, #26, #29, #30, #31, #55, #62 with evidence links
- [ ] T048 [devops] Staging check with the real Ferz account (SMS and Bale): record delivery time for SC-002 and confirm the error-code mapping in research R1

---

## Dependencies & Execution Order

```text
T001 (design, parallel) ─────────────────────────────┐ gates T029, T036, T041
Setup (T002–T003) → Foundational (T004–T009) → US4 (T010–T022)
                                         ↘ mobile: US1 (T023–T029) → US2 (T030–T037, needs US4 API) → US3 (T038–T042) → E2E (T043–T044)
```

- Mobile US1 and US3 don't need the backend. US2 needs US4 running (or the generated client + a mock server).
- T046 needs US4. T048 needs the Ferz credentials from the team.

### Parallel Opportunities

- Foundational T004–T008 in parallel (different packages).
- Backend US4 and mobile US1/US3 tracks fully parallel.

## Parallel Example: User Story 4

```bash
Task: "T010 contract tests"  Task: "T011 register tests"  Task: "T012 send tests"
Task: "T013 verify tests"    Task: "T014 integration flow" Task: "T015 privacy scan"
```

## Implementation Strategy

1. MVP: backend US4 (tokens + OTP with fake) + mobile US1 (onboarding).
2. Then S16 (US2) against the running API; Ferz staging check last.
3. App lock (US3) any time after the kit lands.

## Notes

- Issue export labels: per tag + `feature:005-onboarding-auth`; milestone `005 onboarding-auth`.
- Never put real phone numbers in fixtures; use `+98912345678x` style synthetic numbers.
