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
| **TD-008** | Golden-set run 2026-12-09 | AI `SF_AI_LEVEL_TIMEOUT_S` (2.5 s) cuts off almost every hosted-LLM call | P0 | Raise together with core `ClassifyTimeout` (roadmap P0-6) | Roham + Sadra | Open |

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

### TD-008 — AI Level Timeout Too Short for the Hosted LLM
- **Source**: offline vs hosted-LLM eval on the 337-row golden set, 2026-12-09 (`services/ai/evals/README.md`, branch `sprint4/Ai/feat/golden-set-300`)
- **Locations**: `services/ai/src/smartfinance_ai/config.py` (`level_timeout_s = 2.5`), `deploy/compose/compose.yaml` (no override), core `ClassifyTimeout`
- **Evidence**: with `gpt-4o-mini` through AvalAI, the default 2.5 s level timeout let the LLM answer 6 of 337 rows (accuracy 86.9%, the same as with no LLM). At 15 s it answered 84 rows: accuracy 94.1%, uncategorized 0.6%, auto-accept precision unchanged at 100%, p95 batch latency 3.3 s.
- **Why Postponed**: the AI timeout must stay below core's `ClassifyTimeout`, which is the other half of the same defect (roadmap P0-6, owner Sadra). Changing one without the other moves the failure from "LLM never answers" to "core gives up first".
- **Target Resolution**: pick one budget for the classify path (for example AI level 6 s, core 8 s), set both, and re-run `smartfinance-ai eval` with the LLM to record the LLM share against the < 10% target.

