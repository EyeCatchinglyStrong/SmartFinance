# SmartFinance Technical Debt Register

This register tracks intentional deferrals from engineering audits and sprint reviews—items that are better postponed because they depend on unmerged features, staging/external infrastructure, or future sprint milestones. Every actionable issue that can be fixed immediately on a standard dev/CI machine is tracked as a Spec-Kit task in `specs/0NN-*/tasks.md` (and mirrored on GitHub & Jira) instead of here.

Source audit: [Sprint 1 Comprehensive Review](../reviews/sprint1-comprehensive-review.md) (`2026-11-20`, branch `sprint1/docs/comprehensive-review`, base `main@54196f2`).

---

## Summary Table

| ID | Review Ref | Area | Priority | Unblock / Target Milestone | Owner | Status |
| :--- | :--- | :--- | :---: | :--- | :--- | :---: |
| **TD-001** | C-5 | `/v1/crypto/*` real JWT auth & JWT-derived `device_id` | P1 | Feature `005-onboarding-auth` JWT middleware merged | Mohammad Yavari | Open |
| **TD-002** | C-5, H-4 | Migrate crypto cache & per-device rate limiter to Redis | P1 | Shared Redis client wired in `services/core/wire/sets.go` | Mohammad Yavari | Open |
| **TD-003** | C-7 | Live Iran-egress verification of Nobitex `USDTIRT` unit (IRR vs IRT) & fallback exchange adapter | P1 | Staging host with Iran egress (`docs/ops/crypto-providers.md`) | Mohammad Yavari | Open |
| **TD-004** | H-7 | Distributed Redis `SetNX` in-flight lock for `IdempotencyStore` (eliminate concurrent retry TOCTOU) | P2 | Feature `007` Redis `IdempotencyStore` adapter (Part 2) | Mohammad Yavari | Open |
| **TD-005** | H-9 | `core.outbox_events` `next_retry_at` column + exponential backoff scheduler (eliminate poison-row head-of-line blocking) | P2 | Sprint 2 / Feature `020-performance-hardening` | Mohammad Yavari | Open |
| **TD-006** | M-7 | Implement `jalali_date`, `time_hm`, and `merchant_clean` normalizers in `catalog/fixtures.go` | P2 | Feature `006` (`006/T005` Part 2, when Persian bank YAML templates land) | Mohammad Yavari | Closed |
| **TD-007** | M-5 | Implement `scripts/ci/check-branch-name.sh` so `scripts/ci/tests/check-branch-name_test.sh` passes | P2 | Already tracked as `002/T009` | Mohammad Yavari | Tracked (`002/T009`) |
| **TD-008** | Golden-set run 2026-12-09 | The AI gave a hosted LLM 2.5 s and core gave the AI 3 s, so almost no LLM answer arrived | P0 | Both limits raised together | Roham + Sadra | Closed |
| **TD-009** | Probe of the running server 2027-01-02 | The real `core-api` serves 28 of the 67 operations in `openapi.yaml`; shared spaces, cloud sync, account deletion and the admin login answer 404 | P0 | The missing controllers are built in `wire` and a test compares the routes with the contract | Back-end lane | Open |
| **TD-010** | Probe of the running server 2027-01-02 | `POST /v1/auth/logout` answers 204 but the old refresh token keeps working, and `GET /v1/me` answers 404 for a signed-in user | P1 | Before the app gets a button for signing out (005/T037) | Back-end lane | Open |

---

## Detailed Entries

### TD-001 — Replace `/v1/crypto/*` Stub Bearer Check with Real JWT Auth & Claim-Derived `device_id`
- **Source**: [C-5](../reviews/sprint1-comprehensive-review.md#c-5-v1crypto-authentication-bypass-rate-limit-bypass--unbounded-memory-dos)
- **Locations**: `services/core/internal/presentation/controllers/v1/crypto_controller.go:161-176`
- **Why Postponed**: Feature `005-onboarding-auth` (EdDSA/JWT verification middleware and device session claims) is not yet merged on `main`. Short-term in-memory eviction & proxy hardening are fixed now in `010/T023` and `001/T101`.
- **Target Resolution**: Once Feature 005 JWT middleware lands, remove `CryptoController.checkAuth` and `getDeviceID`, mount the shared JWT auth middleware on `/v1/crypto/*`, and derive rate-limit keys exclusively from the verified JWT `device_id` claim (never from untrusted `X-Device-Id` or raw `Authorization` headers).
- **Hard Guard Before Staging/Prod**: Do not expose `/v1/crypto/*` publicly in production until TD-001 is closed.

### TD-002 — Migrate Crypto Cache & Device Rate Limiter from In-Memory Maps to Redis
- **Source**: [C-5](../reviews/sprint1-comprehensive-review.md#c-5-v1crypto-authentication-bypass-rate-limit-bypass--unbounded-memory-dos), [H-4](../reviews/sprint1-comprehensive-review.md#h-4-providecryptocontroller-hardcodes-empty-api-keysbase-urls-swallows-errors--duplicates-config-loader)
- **Locations**: `services/core/wire/sets.go:52-72`, `services/core/internal/infrastructure/crypto/{cache.go,device_limiter.go}`
- **Why Postponed**: `services/core/bootstrap/config.go` and `wire/sets.go` do not yet wire a shared Redis client (`REDIS_URL` arrives with Feature 005/007 Redis adapters). Bounded TTL eviction on the in-memory fallback is tracked for immediate fix in `010/T023`.
- **Target Resolution**: Implement Redis-backed `CryptoCache` (5m fresh / 24h stale keys under `sha256(network:address)`) and Redis sliding-window/token-bucket `DeviceRateLimiter` so limits and cache survive restarts and scale across multiple `core-api` replicas.

### TD-003 — Verify Live Nobitex `USDTIRT` Currency Unit (IRR vs IRT) & Add Fallback Exchange Adapter
- **Source**: [C-7](../reviews/sprint1-comprehensive-review.md#c-7-crypto-providers-ignore-upstream-logical-errors-status0-successfalse-statusfailed)
- **Locations**: `services/core/internal/infrastructure/crypto/nobitex.go:73-82`, `docs/ops/crypto-providers.md`
- **Why Postponed**: `api.nobitex.ir` geo-fences non-Iran egress (`502 Bad Gateway` outside Iran datacenters), so live unit verification cannot be executed deterministically from CI or non-Iran VMs. Status-flag validation and body limits are fixed immediately in `010/T022`.
- **Target Resolution**: On the Iran-egress staging host, capture a real `/v3/orderbook/USDTIRT` payload, confirm whether `lastTradePrice` is denominated in Rials (IRR) or Tomans (IRT) so `nobitex.go` does not apply an erroneous `×10` factor, record the fixture in `providers_test.go`, and add a secondary adapter (Wallex / TetherLand) behind `IRRRateProvider`.

### TD-004 — Distributed Redis `SetNX` Lock for Concurrent Idempotent Retries in `classify`
- **Source**: [H-7](../reviews/sprint1-comprehensive-review.md#h-7-classify-use-cases-shared-idempotencystore-collision-concurrent-replay-toctou-cancelled-context-quota-leak)
- **Locations**: `services/core/internal/usecase/classify/{classify.go,feedback.go,jobs.go}`
- **Why Postponed**: The concrete Redis `IdempotencyStore` implementation is part of Feature 007 Part 2 wiring (only domain ports & in-memory test doubles exist on `main`). Key namespacing, cancelled-context quota refund, and empty `eventID` rejection are fixed immediately in `007/T052`.
- **Target Resolution**: Extend `ports.IdempotencyStore` with atomic `Acquire(ctx, key, hash, lockTTL)` / `Complete(...)` backed by Redis `SET NX EX` so concurrent retries with the same `Idempotency-Key` never double-consume quota or emit duplicate outbox events.

### TD-005 — Outbox Per-Event `next_retry_at` Backoff & Head-of-Line Isolation
- **Source**: [H-9](../reviews/sprint1-comprehensive-review.md#h-9-outbox-relay-head-of-line-blocking-no-per-event-backoff--consumer-panic-safety)
- **Locations**: `services/core/migrations/000005_core_messaging.up.sql`, `services/core/internal/infrastructure/outbox/relay.go`, `services/core/internal/infrastructure/persistence/repository/postgres/outbox_repository.go`
- **Why Postponed**: Requires a schema migration (`ALTER TABLE core.outbox_events ADD COLUMN next_retry_at timestamptz` + partial index update) and coordinated backoff policy; consumer panic safety and `NotifyReturn` are fixed immediately in `007/T053`.
- **Target Resolution**: Add `next_retry_at` with exponential backoff (e.g. `2^retry_count * 5s`) and filter `LockPending` on `(next_retry_at IS NULL OR next_retry_at <= now())` so poison events yield immediately to healthy outbox rows.

### TD-006 — Template Fixture Normalizers (`jalali_date`, `time_hm`, `merchant_clean`)
- **Source**: [M-7](../reviews/sprint1-comprehensive-review.md#m-7-minor-cleanup--nits)
- **Locations**: `services/core/internal/infrastructure/catalog/fixtures.go:114-119, 148-149`
- **Why Postponed**: Explicitly scoped as Part 2 of `006/T005`; `catalog/templates/` currently contains only `bundle.schema.json` and no Persian bank YAML templates yet.
- **Target Resolution**: Implement `jalali_date`, `time_hm`, and `merchant_clean` parity with the Dart parser engine before merging the first real Persian bank templates into `catalog/templates/`.

### TD-007 — Branch-Name Governance Script (`scripts/ci/check-branch-name.sh`)
- **Source**: [M-5](../reviews/sprint1-comprehensive-review.md#m-5-integration-test-hygiene--portability)
- **Locations**: `scripts/ci/tests/check-branch-name_test.sh`
- **Why Postponed**: Already tracked as an open Spec-Kit task **`002/T009`** (TDD red test was merged first in `#498`). No duplicate task created; complete `002/T009` to turn the CI shell test suite 100% green.

### TD-008 — Too Little Time for the Hosted LLM
- **Source**: the golden set with and without the hosted LLM, 2026-12-09
- **Locations**: `services/ai/src/smartfinance_ai/config.py` (`level_timeout_s`), core `CLASSIFY_TIMEOUT`, `deploy/compose/compose.yaml`
- **Evidence**: with the limit of 2.5 s the LLM answered 6 of 337 rows, and the result was as good as without an LLM (86.9% right). With 15 s it was 94.1%.
- **Resolution**: the AI gives the LLM 6 s ([#1015](https://github.com/EyeCatchinglyStrong/SmartFinance/pull/1015)) and core waits 8 s ([#942](https://github.com/EyeCatchinglyStrong/SmartFinance/pull/942)). A second limit of 3 s in core's use case still cut the call short and is gone since [#1047](https://github.com/EyeCatchinglyStrong/SmartFinance/pull/1047). The golden set is now about 97% right with the hosted LLM ([cascade.md](../ai/cascade.md)).

### TD-009 — `core-api` Does Not Serve 39 of Its 67 Operations
- **Source**: `core-api` built from `main@cf874f3`, started with an empty database, Redis and the demo providers, then asked once for every operation in `openapi.yaml`, 2027-01-02. An operation without a route answers 404 (or 405) before any check of the token; one with a route answers 401, 422 or 200.
- **Locations**: `services/core/wire/sets.go` (`ProvideRouter`), `services/core/internal/presentation/routes/routes.go`, `services/core/internal/presentation/controllers/v1/sync_controller.go`
- **What is missing**:

  | Group | Operations | State of the code |
  | :--- | :---: | :--- |
  | Shared spaces (`/v1/spaces…`) | 15 | The controller exists, nothing builds it |
  | Admin portal apart from `/admin/v1/stats` (login, templates, drafts, proposals, bundles, quality) | 17 | The controllers exist, nothing builds them |
  | Account and device deletion (`DELETE /v1/me`, `DELETE /v1/devices/me`) | 2 | The controller exists, nothing builds it |
  | Cloud sync (`/v1/sync/status`, `push`, `pull`) | 3 | The controller exists, nothing builds it, and it does not follow the contract (see below) |
  | `DELETE /v1/sync/replica`, `GET /v1/dashboard/summary` | 2 | No handler at all, although 016/T022 and 016/T024 are ticked |

- **Why no test noticed**: the routes are added only when a controller is present (`if cfg.SyncCtrl != nil`), and every test builds its own router with the controllers it needs. `ProvideRouter`, which builds the real one, passes none of these.
- **Sync needs more than a route**: the contract and the app send `records` with `fields`, ask with `cursor` and read `records` and `next_cursor`. The handler reads `items` with `payload` and `after_seq`, and answers with `changes` and `next_seq`. A change also holds no field of the record, so a second phone could not restore anything from it.
- **What people see**: cloud sync, turning it off together with the server copy, and shared spaces fail in the app, and the admin portal cannot log in. The worst case is «حذف فوری حساب و دستگاه» (`privacy_shredding_page.dart`): the request for the server account answers 404, the app reports that the server was not reachable, and by then it has thrown its token away. The account stays on the server and that phone can no longer ask to delete it.
- **Target Resolution**: build the controllers in `wire` and hand them to the router, bring the sync handlers in line with the contract, add the two missing handlers. Then add a test that starts the real object graph and compares its list of routes with the operations in `openapi.yaml`, so that a ticked task without a route fails the build.

### TD-010 — Signing Out Revokes Nothing, and `GET /v1/me` Finds Nobody
- **Source**: `core-api` from `main@cf874f3` with Postgres and Redis, one user signed in with a test code, 2027-01-02.
- **Locations**: `services/core/internal/usecase/auth/captcha_logout.go` (`GetMe`, `Logout`), `services/core/internal/usecase/auth/otp.go` (`persistVerifiedUser`), `services/core/internal/infrastructure/tokens/refresh_redis/store.go` (`RevokeFamily`)
- **What happens**:

  | Request | Answer | The contract and 005 say |
  | :--- | :--- | :--- |
  | `POST /v1/auth/logout`, then a renewal with the old refresh token | 204, then **200 with new tokens** | The refresh family of the device and the current access token are revoked (FR-033) |
  | `GET /v1/me` of a signed-in user | **404** | 200 with the masked number, the role and the number of devices (FR-034) |

- **Why**: both read `OTPService.users`, a map in memory that is filled only when the service runs without a database. With one, `persistVerifiedUser` writes the user to Postgres and the map stays empty. Signing out also has no way to the refresh tokens. The auth service can only issue them, and nothing remembers which family belongs to a device. Nothing checks the `jti` of an access token against a list of revoked ones either.
- **Why no test noticed**: the unit tests and `TestAuthFlow_EndToEnd` run the service without a database, and the end-to-end test stops at the 204. It never tries the old token.
- **What people see**: nothing yet, because nothing in the app calls the two routes (005/T037 is open). It matters with the first button for signing out: whoever holds a copy of the old refresh token stays signed in, and every renewal adds another 30 days.
- **Target Resolution**: remember the refresh family of each device in Redis for as long as its tokens live, revoke it on signing out, and refuse the `jti` of the access token until it expires. Read `/v1/me` from Postgres: the number is encrypted there, so it has to be decrypted before it is masked. Tests first, with a real database: signing out and renewing with the old token gives 401, and `/v1/me` gives 200. 005/T014, T019 and T020 are ticked, but their issues ([#273](https://github.com/EyeCatchinglyStrong/SmartFinance/issues/273), [#278](https://github.com/EyeCatchinglyStrong/SmartFinance/issues/278), [#279](https://github.com/EyeCatchinglyStrong/SmartFinance/issues/279)) are still open.
