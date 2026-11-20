# Next Tasks for Mohammad Yavari (proposal)

Prepared 2026-11-20 after pulling `main` (`54196f2`). Roles: `[back]`, `[design]`, and simple `[devops]`, as in Sprint 1. Sorted by priority: first what other people are waiting on, then by rubric points and sprint order. Hours use the Sprint 1 scale (see [`next-tasks.md`](next-tasks.md) §1); ranges are −20 % / +25 %. Nothing here is assigned yet.

## 1. Where things stand

**Your Sprint 1 load is complete: all 72 issues are closed on GitHub.** Two checkboxes (010 T002, T003) were unticked in `tasks.md` even though the files and closed issues exist; they're ticked in this change.

| Person | Sprint 1 closed | Open |
|---|--:|--:|
| Mohammad Yavari | 72 / 72 | 0 |
| Sadra Sefidgari | 31 / 62 | 31 |
| Mahziar Mirazimi | 6 / 67 | 61 |
| Roham Izadidoost | 0 / 37 | 37 |
| Amirhossein Rastegar | 0 / 60 | 60 |
| Sepehr Narimani | 0 / 60 | 60 |
| Aria Doostkhah | 0 / 56 | 56 |
| Mohammad Amin Bahari | 0 / 26 | 26 |
| **Team** | **109 / 440** | 331 |

Sprint 1 is behind everywhere except your slice. The front kit (004), auth (005), ingestion (006), and the AI cascade (007) all gate later work, and their owners have closed 0 to a few tasks each. That's why P1 below suggests taking over 005's backend.

Housekeeping: 31 more issues owned by teammates are closed on GitHub but still unticked in their `tasks.md` (mostly 001 and 002 devops, some 006). The owners should tick them so progress reports stay true.

## 2. Prioritized list

### P0 — Unblock the team today

Everyone is waiting on these: the new specs only help once they're on `main` and on the board.

**Subtotal**: 2 items · careful 1.5–2.4 h · trust 0.7–1.1 h

| Task | Domain | Size | Careful h | Trust h | What / why |
|---|---|---|--:|--:|---|
| — | review | — | 1.0 | 0.5 | Review and merge the planning PR for `specs/012`–`021` + the `openapi.yaml` additions (spaces, sync, account deletion, admin). Contract-first: front and back can build against these immediately. |
| 021/T008 | devops | M | 0.9 | 0.4 | Extend `scripts/planning/github_issues_sync.py` and `jira_sync.py` to include features 012–021 with type labels (`featur … (sprint 3) |

### P1 — Sprint 1 critical path: 005 auth backend (offer to take it over)

Amirhossein owns these 22 `[back]` tasks plus 36 `[front]` tasks and hasn't started (0/60 closed). The DEK provider, JWT issuer, refresh store, rate limiter, and auth middleware are prerequisites for 005's own screens, 007's user tokens, and every server feature in 013, 016, 017, and 018. You wrote the money kernel, the error pipeline, and the UoW they plug into. Agree the hand-over with Amirhossein first, then reassign the GitHub issues; he keeps 005's `[front]` work.

**Subtotal**: 22 items · careful 22–34 h · trust 10–16 h

| Task | Domain | Size | Careful h | Trust h | What / why |
|---|---|---|--:|--:|---|
| 005/T003 | back | M+ | 1.3 | 0.7 | Add Go dependencies (golang-jwt/jwt/v5, altcha-lib-go, redis/go-redis/v9, go-redis/redis_rate/v10) and … (sprint 1, #262) |
| 005/T004 | back | L | 1.8 | 0.8 | Write tests, then implement internal/infrastructure/crypto/envelope.go (NewDEK, wrap/unwrap with AES-256-GCM under KEK_I … (sprint 1, #263) |
| 005/T005 | back | L+ | 2.5 | 1.3 | Write tests, then implement internal/infrastructure/tokens/jwt/issuer.go (EdDSA, claims per FR-031, kid, accepts the pre … (sprint 1, #264) |
| 005/T006 | back | L+ | 2.5 | 1.3 | Write tests (miniredis + real Redis integration), then implement internal/infrastructure/tokens/refresh_redis/store.go p … (sprint 1, #265) |
| 005/T007 | back | L | 1.8 | 0.8 | Write tests, then implement internal/infrastructure/ratelimit/redis/limiter.go (GCRA via redis_rate) and … (sprint 1, #266) |
| 005/T008 | back | L | 1.8 | 0.8 | Write tests, then implement internal/presentation/middleware/{auth.go,require_role.go}: bearer parsing, signature/exp/au … (sprint 1, #267) |
| 005/T009 | back | M | 0.9 | 0.4 | Add problem types (unauthorized, forbidden, rate-limited, captcha-required, captcha-invalid, otp-invalid with remaining_ … (sprint 1, #268) |
| 005/T010 | back | M | 0.9 | 0.4 | Write contract tests tests/contract/auth_openapi_test.go validating every 005 response against openapi.yaml (kin-openapi … (sprint 1, #269) |
| 005/T011 | back | M | 0.9 | 0.4 | Write internal/usecase/auth/register_device_test.go (valid signature → device + guest pair; reused nonce → nonce-invalid … (sprint 1, #270) |
| 005/T012 | back | M | 0.9 | 0.4 | Write internal/usecase/auth/send_otp_test.go (missing/reused/invalid CAPTCHA → 422; limits per FR-051 → 429 with retry-a … (sprint 1, #271) |
| 005/T013 | back | M | 0.9 | 0.4 | Write internal/usecase/auth/verify_otp_test.go (correct code → user created + DEK + device linked + audit in one UoW; in … (sprint 1, #272) |
| 005/T014 | back | M+ | 1.3 | 0.7 | Write tests/integration/auth/flow_test.go (testcontainers Postgres + Redis, fake provider, httptest Ferz for the adapter … (sprint 1, #273) |
| 005/T015 | back | M | 0.9 | 0.4 | Write tests/integration/auth/privacy_scan_test.go: after the flow test, scan captured logs, core.* tables, audit meta, a … (sprint 1, #274) |
| 005/T016 | back | M+ | 1.3 | 0.7 | Implement internal/infrastructure/captcha/altcha/verifier.go (challenge with expiry in salt params, verify, single-use m … (sprint 1, #275) |
| 005/T017 | back | M | 0.9 | 0.4 | Implement internal/infrastructure/otp/fake/provider.go (masked log line, last-code store for the testhooks build tag) an … (sprint 1, #276) |
| 005/T018 | back | M | 0.9 | 0.4 | Implement internal/infrastructure/otp/ferz/provider.go per research R1 with httptest contract tests in provider_test.go … (sprint 1, #277) |
| 005/T019 | back | M+ | 1.3 | 0.7 | Implement use cases internal/usecase/auth/{register_device.go,send_otp.go,verify_otp.go,refresh.go,logout.go,me.go} so T … (sprint 1, #278) |
| 005/T020 | back | M | 0.9 | 0.4 | Implement controllers internal/presentation/controllers/v1/{devices_controller.go,auth_controller.go,me_controller.go} a … (sprint 1, #279) |
| 005/T021 | back | M | 0.9 | 0.4 | Implement internal/usecase/admin/stats.go + controllers/admin/stats_controller.go (/admin/v1/stats, aud=admin, RequireRo … (sprint 1, #280) |
| 005/T022 | back | M+ | 1.3 | 0.7 | Wire everything in wire/sets.go (provider selection by OTP_PROVIDER), regenerate wire_gen.go, and add the Swagger "Autho … (sprint 1, #281) |
| 005/T046 | back | M | 0.9 | 0.4 | Add a k6 smoke script services/core/tests/load/auth_verify.js (50 VUs, fake provider, 2 min) and record p95 in quickstar … (sprint 1, #305) |
| 005/T047 | back | S | 0.3 | 0.1 | Update specs/RUBRIC-COVERAGE.md rows #2, #10, #11, #17, #26, #29, #30, #31, #55, #62 with evidence links (sprint 1, #306) |

### P2 — Design gates for Sprint 3 (only the designer can do these)

Each mockup unblocks `[front]` tasks. Draw them, then approve them yourself as the human designer in a separate step (never written as APPROVED by an agent). Start with the shared app menu, since four features need a way to reach their screens.

**Subtotal**: 5 items · careful 6.2–9.8 h · trust 1.0–1.6 h

| Task | Domain | Size | Careful h | Trust h | What / why |
|---|---|---|--:|--:|---|
| 013/T002 | design | design | 0.6 | 0.1 | Unblocks 013 T016, 014 T012, and the entry points for 015 and 017 (S11, S13, S14, S15 are unreachable without it). (sprint 4) |
| 015/T001 | design | design | 1.8 | 0.3 | Copy fix: «رمزگذاری سرتاسری» is false under ADR-0008. Unblocks 015 T004–T007 and 016 T020. (sprint 3) |
| 017/T001 | design | design | 2.4 | 0.4 | Copy fix on S15/M02 (backups age out in 7 days; merged votes remain) and a synthetic name in the S15 sample. Unblocks 017 T013–T015, T017, T018. (sprint 3) |
| 012/T001 | design | design | 1.8 | 0.3 | Unblocks 012 T007 (empty state), T009, T015. (sprint 3) |
| 014/T001 | design | design | 1.2 | 0.2 | Unblocks 014 T008 and T011. (sprint 3) |

### P3 — Sprint 3 backend foundations other features build on

Do these right after 005's DEK provider exists. The deletion registry and `core.user_keys` change the shape of 013 and 016, and the metrics registry is something 007 T024 (Sadra) and 019's dashboards (Mahziar) both need.

**Subtotal**: 12 items · careful 15–24 h · trust 7.4–11.5 h

| Task | Domain | Size | Careful h | Trust h | What / why |
|---|---|---|--:|--:|---|
| 017/T005 | back | L+ | 2.5 | 1.3 | Write migration test, then add migration `0000NN_core_user_keys` (create `core.user_keys`, copy `users.dek_wrapped/kek_i … (sprint 3) |
| 017/T006 | back | L | 1.8 | 0.8 | Write tests, then implement `usecase/account/registry.go` (`UserDeletionHandler`, ordered registration) and register 005 … (sprint 3) |
| 017/T002 | back | M | 0.9 | 0.4 | Amend ADR-0008 "Consequences" with the key-outside-backup rule (research R2) and write `docs/security/data-protection.md … (sprint 3) |
| 017/T007 | back | L+ | 2.5 | 1.3 | Write integration tests (all handlers run; handler failure rolls back incl. key deletion; second call → 204; outbox `use … (sprint 3) |
| 017/T008 | back | L+ | 2.5 | 1.3 | Write integration tests, then implement `account_controller.go`: `DELETE /v1/me` and `DELETE /v1/devices/me` (guest revo … (sprint 3) |
| 017/T009 | back | S | 0.3 | 0.1 | Switch the admin CLI `api user delete --phone` to the same use case with an audit entry (FR-043) (sprint 3) |
| 017/T011 | devops | M+ | 1.3 | 0.7 | Write `scripts/db/test_backup_shred.sh` and a CI job: seed a user with envelope fields → `pg_dump --exclude-table=core.u … (sprint 3) |
| 017/T022 | back | M | 0.9 | 0.4 | API test matrix (204, 401, 403, 429) and update `specs/RUBRIC-COVERAGE.md` (#30 data protection, #10 endpoints) (sprint 3) |
| 020/T002 | back | L+ | 2.5 | 1.3 | Write tests (route template labels, no raw IDs, `unmatched` fallback, status classes), then implement `presentation/midd … (sprint 5) |
| 020/T003 | back | M | 0.9 | 0.4 | Wire metrics into core-api and core-worker composition roots, add a cardinality test that runs the API test suite and as … (sprint 5) |
| 020/T001 | back | M | 0.9 | 0.4 | Write `docs/architecture/nfr.md` first draft from architecture §5 QA-1…QA-8: targets for performance, availability, scal … (sprint 5) |
| 021/T009 | back | L | 1.8 | 0.8 | Write tests, then add `WithIsolation(level)` to the UoW and `tx_retry.go` (retry SQLSTATE `40001`/`40P01` up to 3 times … (sprint 3) |

### P4 — High-value rubric evidence in your roles

Rubric #1 (Figma, 10 pts) is the largest open item that only a designer can close. #7 and #14 are 11 more points of documentation.

**Subtotal**: 6 items · careful 14–22 h · trust 5.9–9.3 h

| Task | Domain | Size | Careful h | Trust h | What / why |
|---|---|---|--:|--:|---|
| 021/T001 | design | design | 3.0 | 1.5 | Build the Figma component library page from Receipt tokens (colors, type, 0 px corners): buttons, inputs, slips/cards, s … (sprint 3) |
| 021/T002 | design | design | 8.7 | 2.9 | Build frames for S01–S16, M01–M10 (420 px) and A01–A03 (1440 px) plus c01–c08 states from the approved PNGs; mark pendin … (sprint 3) |
| 021/T003 | design | design | 3.0 | 1.5 | Wire prototype flows: onboarding → dashboard → review queue → ledger → detail/split; manual entry; budget; crypto add; s … (sprint 3) |
| 021/T004 | back | M+ | 1.3 | 0.7 | Write `docs/architecture/c4/workspace.dsl` (System Context, Container incl. mobile app, core-api, core-worker, ai-api, a … (sprint 3) |
| 021/T005 | back | M | 0.9 | 0.4 | Add `alt`/`opt`/`break` error branches to the existing §7 sequence diagrams (7.1 parse failure → generic fallback, 7.3 j … (sprint 3) |
| 021/T006 | back | M | 0.9 | 0.4 | Add new sequence diagrams: §7.0 phone OTP login (CAPTCHA missing/invalid, rate-limited, wrong code with remaining attemp … (sprint 3) |

### P5 — Design gates for Sprint 4

Draw these before Sprint 4 starts so the spaces, sync, and admin screens aren't blocked.

**Subtotal**: 3 items · careful 5.3–8.2 h · trust 0.9–1.4 h

| Task | Domain | Size | Careful h | Trust h | What / why |
|---|---|---|--:|--:|---|
| 013/T001 | design | design | 2.4 | 0.4 | Create mockups `c12_space_create_join`, `c13_space_add_expense` (payer picker, `AmountField`, description, split mode ta … (sprint 4) |
| 016/T001 | design | design | 1.8 | 0.3 | Create `c20_sync_consent`, `c21_sync_restore`, `c22_sync_turn_off` (HTML+PNG) in `docs/design-system/screens/`; c20 copy … (sprint 4) |
| 018/T001 | design | design | 2.4 | 0.4 | Create `c25_template_editor`, `c26_publish_confirm`, `c28_admin_login_states` (desktop, Receipt styling consistent with … (sprint 4) |

### P6 — Sprint 4 backend (split with Sadra)

Contracts are already sealed, so this is pure implementation. Suggested split: you take 016 (sync: LWW, envelope encryption, rollups, all close to your 003/UoW work) and 018 admin auth + publish; Sadra takes 013 spaces and 018 skeleton/proposal endpoints. The lists below include every `[back]` task so either split works.

**Subtotal**: 51 items · careful 67–104 h · trust 33–51 h

| Task | Domain | Size | Careful h | Trust h | What / why |
|---|---|---|--:|--:|---|
| 013/T003 | back | data | 1.5 | 0.8 | Write `testdata/split-allocation-vectors.json` (≥ 60 cases: equal/percent/exact, 1 Rial over 3, 20 members, zero weights … (sprint 4) |
| 013/T004 | back | S | 0.3 | 0.1 | Merge `contracts/openapi-spaces.yaml` into `services/core/api/openapi.yaml` (if not already merged by the planning PR), … (sprint 4) |
| 013/T006 | back | L+ | 2.5 | 1.3 | Write migration test, then add `services/core/migrations/0000NN_core_spaces.{up,down}.sql` per data-model (tables, parti … (sprint 4) |
| 013/T007 | back | L | 1.8 | 0.8 | Write tests from the shared vectors, then confirm/extend `kernel/money.Allocate` for weights and deterministic tie order … (sprint 4) |
| 013/T008 | back | L | 1.8 | 0.8 | Write tests (round-trip, AAD mismatch fails, DEK destroy makes ciphertext unreadable), then implement `infrastructure/en … (sprint 4) |
| 013/T009 | back | L+ | 2.5 | 1.3 | Write tests, then implement domain entities (`Space`, `SpaceMember`, `SpaceExpense`, `Share`, `Settlement`, invariants: … (sprint 4) |
| 013/T010 | back | L | 1.8 | 0.8 | Write tests (balances sum to 0, greedy ≤ n−1 transfers and zeroes all balances over 1,000 random vectors), then implemen … (sprint 4) |
| 013/T011 | back | L | 1.8 | 0.8 | Write tests, then implement `SpaceMembershipMiddleware` (non-member → 404) and `RequireSpaceRole(owner)` (→ 403) (FR-002 … (sprint 4) |
| 013/T012 | back | L+ | 2.5 | 1.3 | Write integration tests (create → owner + code; join valid/expired/rotated/wrong; claim placeholder; 11th failure → 429 … (sprint 4) |
| 013/T013 | back | L+ | 2.5 | 1.3 | Write integration tests (equal/exact/percent, exact mismatch → 422 with `invalid_params`, retry with same `Idempotency-K … (sprint 4) |
| 013/T014 | back | L+ | 2.5 | 1.3 | Write integration tests (pending → confirmed by receiver only, double confirm idempotent, sender confirm → 403, cancelle … (sprint 4) |
| 013/T015 | back | M | 0.9 | 0.4 | Audit entries for every FR-050 action (IDs only) and an encryption-leak scan test: after the suite, grep Postgres dumps, … (sprint 4) |
| 013/T023 | back | L+ | 2.5 | 1.3 | Write integration tests, then implement `members.go` and routes `PATCH/DELETE /v1/spaces/{id}`, `POST …/members`, `DELET … (sprint 4) |
| 013/T024 | back | S | 0.3 | 0.1 | Register a `UserDeletionHandler` with the 017 registry: tombstone memberships (`kind = deleted`, nickname ciphertext rep … (sprint 4) |
| 013/T025 | back | M | 0.9 | 0.4 | API test matrix for every `spaces` operation covering 200/201/204, 400/422, 401, 403, 404, 409, 429; add 200 + 4xx `exam … (sprint 4) |
| 013/T028 | back | S | 0.3 | 0.1 | Update `specs/RUBRIC-COVERAGE.md` (#2 RBAC adds space roles, #11 E2E, #17 atomic expense write) and `docs/architecture/b … (sprint 4) |
| 016/T002 | back | S | 0.3 | 0.1 | Merge `contracts/openapi-sync.yaml` into `services/core/api/openapi.yaml` if not merged by the planning PR; `oasdiff bre … (sprint 4) |
| 016/T003 | back | data | 1.5 | 0.8 | Write `testdata/sync-lww-vectors.json` (≥ 40 cases: newer/older timestamp, same timestamp higher version, device tiebrea … (sprint 4) |
| 016/T005 | back | L+ | 2.5 | 1.3 | Write migration test, then add `0000NN_core_replica.{up,down}.sql` (six replica tables, `sync_devices`, `monthly_rollups … (sprint 4) |
| 016/T006 | back | L | 1.8 | 0.8 | Write tests (each table: allowed fields accepted, unknown → `invalid_fields`, MinorUnits parsing, clock skew > 5 min → ` … (sprint 4) |
| 016/T007 | back | L | 1.8 | 0.8 | Write tests (round-trip, AAD binding to table/id/field, wrong user DEK fails), then implement `infrastructure/envelope/u … (sprint 4) |
| 016/T008 | back | L+ | 2.5 | 1.3 | Write integration tests from the LWW vectors, then implement `replica_repository.go` single-statement LWW upsert with `R … (sprint 4) |
| 016/T009 | back | L+ | 2.5 | 1.3 | Write integration tests (insert, update changing category/amount/month, tombstone, split replaces parent amount, nightly … (sprint 4) |
| 016/T010 | back | L+ | 2.5 | 1.3 | Write integration tests (500-record batch in one transaction; failure on record 400 rolls back the batch; same `Idempote … (sprint 4) |
| 016/T011 | back | L+ | 2.5 | 1.3 | Write integration tests (cursor paging across tables, `has_more`, decrypted fields, other user's rows never returned), t … (sprint 4) |
| 016/T012 | back | L | 1.8 | 0.8 | Write tests, then implement `status.go` and `GET /v1/sync/status` (record count, last push, devices in 30 d) (sprint 4) |
| 016/T013 | back | M | 0.9 | 0.4 | Encryption scan test: after the suite, dump replica tables and captured logs, grep for synthetic merchant/note/alias/las … (sprint 4) |
| 016/T022 | back | L+ | 2.5 | 1.3 | Write integration tests, then implement `delete_replica.go` + `DELETE /v1/sync/replica` (one transaction, audit entry) ( … (sprint 4) |
| 016/T023 | back | S | 0.3 | 0.1 | Register a `UserDeletionHandler` with 017's registry deleting replica rows, rollups, and `sync_devices`; integration tes … (sprint 4) |
| 016/T024 | back | L | 1.8 | 0.8 | Write tests, then implement `summary.go` + `GET /v1/dashboard/summary` reading only `monthly_rollups`; add aggregate `sy … (sprint 4) |
| 016/T025 | back | M | 0.9 | 0.4 | API test matrix for every `sync` operation (200/204, 400, 401, 403, 404, 409, 413, 422, 429) and 200 + 4xx `examples` in … (sprint 4) |
| 016/T028 | back | S | 0.3 | 0.1 | Update `specs/RUBRIC-COVERAGE.md` (#17 push transaction, #44 rollups) and architecture §7.6 with the implemented protoco … (sprint 4) |
| 018/T002 | back | S | 0.3 | 0.1 | Merge `contracts/openapi-admin.yaml` into `openapi.yaml`; `oasdiff breaking` = 0; add an `admin` client generation targe … (sprint 4) |
| 018/T004 | back | data | 1.5 | 0.8 | Write `testdata/skeleton-vectors.json` (≥ 80 cases: synthetic messages → expected skeleton or `drop`; red-team cases wit … (sprint 4) |
| 018/T006 | back | L+ | 2.5 | 1.3 | Write migration test, then add `0000NN_core_admin` (admin_credentials with role trigger, template_drafts, template_propo … (sprint 4) |
| 018/T008 | back | L | 1.8 | 0.8 | Write tests (Argon2id params, TOTP ±1 step and replay rejection, breached-password list), then implement credential prim … (sprint 4) |
| 018/T009 | back | L+ | 2.5 | 1.3 | Write integration tests (login success → cookie + token; generic 401 on any wrong factor; 6th failure → 423 locked 15 mi … (sprint 4) |
| 018/T010 | back | M | 0.9 | 0.4 | Extend `api admin grant` with `--email` (one-time password + TOTP URI printed once, audited) and `api admin revoke` remo … (sprint 4) |
| 018/T011 | back | M | 0.9 | 0.4 | Generated route-table test: every `/admin/v1/*` route except login/refresh → 401 without token, 403 with `role=user` or … (sprint 4) |
| 018/T012 | back | L | 1.8 | 0.8 | Write tests, then implement `templates.go` + `GET /admin/v1/templates` (active bundle, fixture counts, 7-day match rate … (sprint 4) |
| 018/T013 | back | L+ | 2.5 | 1.3 | Write integration tests (create from template/proposal/empty; concurrent PUT → 409; delete), then implement `drafts.go` … (sprint 4) |
| 018/T014 | back | L | 1.8 | 0.8 | Write tests (RE2-unsafe → error; 2 KB size limit; failing fixture diff; unknown taxonomy id; cluster samples matched cou … (sprint 4) |
| 018/T015 | back | L+ | 2.5 | 1.3 | Write integration tests (needs `catalog_publisher`; stale TOTP or replay → 401; failing draft → 422 with ids; `expected_ … (sprint 4) |
| 018/T016 | back | L+ | 2.5 | 1.3 | Write integration tests (device token required; > 20 items → 422; 21st item/day/device → 429; core PII gate drops by vec … (sprint 4) |
| 018/T017 | back | L | 1.8 | 0.8 | Write tests (day ≤ today, duplicate day per device → 409, counts only), then implement `catalog/parse_stats.go` + `POST … (sprint 4) |
| 018/T021 | back | L | 1.8 | 0.8 | Write tests (idempotent on redelivery via `processed_events`; malformed message → DLQ), then implement `cmd/worker/templ … (sprint 4) |
| 018/T022 | back | M+ | 1.3 | 0.7 | Implement `proposals.go` + `GET /admin/v1/proposals`, `GET …/samples` (AI proxy), `POST …:reject` (AI `RejectProposal` + … (sprint 4) |
| 018/T024 | back | L | 1.8 | 0.8 | Write tests (AI down → 503; INV-9 contract scan of every admin response for synthetic user markers, phones, card shapes, … (sprint 4) |
| 018/T036 | back | M | 0.9 | 0.4 | Add 200 + 4xx examples for every new operation and API tests for 200/400/401/403/404/409/422/423/429/503 as applicable ( … (sprint 4) |
| 018/T037 | back | S | 0.3 | 0.1 | Update `specs/RUBRIC-COVERAGE.md` (#2 RBAC admin portal, #19 frontend in Compose, #59/#61 AI induction) and architecture … (sprint 4) |
| 021/T010 | back | M+ | 1.3 | 0.7 | Write `tests/integration/concurrency_test.go`: 1,000 parallel iterations of competing sync pushes for one record and com … (sprint 3) |

### P7 — Sprint 5 performance and close-out

Rubric #44–#50 (≈ 51 pts). The baseline (020 T008, devops) must be committed and tagged before any optimization PR merges.

**Subtotal**: 14 items · careful 13–20 h · trust 5.9–9.3 h

| Task | Domain | Size | Careful h | Trust h | What / why |
|---|---|---|--:|--:|---|
| 020/T009 | back | M | 0.9 | 0.4 | Write a conformance test that the catalog GETs honour the already-sealed `ETag` / `If-None-Match` / `304` contract (006) … (sprint 5) |
| 020/T010 | back | M | 0.9 | 0.4 | Profile under 100 VUs: pprof CPU/heap per endpoint, `pg_stat_statements` top-10, `EXPLAIN (ANALYZE, BUFFERS)` of the slo … (sprint 5) |
| 020/T011 | back | L | 1.8 | 0.8 | Write tests (hit, miss, version bump on publish deletes keys, 304 on matching `If-None-Match`, singleflight collapses 10 … (sprint 5) |
| 020/T012 | back | L | 1.8 | 0.8 | Write query-count tests, then remove N+1 in spaces detail, admin templates, and sync pull (joined aggregates/preloads) ( … (sprint 5) |
| 020/T013 | back | M+ | 1.3 | 0.7 | Add indexes found in T010 as separate migrations with EXPLAIN before/after recorded in the report (sprint 5) |
| 020/T014 | back | L | 1.8 | 0.8 | Write tests (TTL, invalidation in the push after-commit hook), then add the 60 s Redis cache for `GET /v1/dashboard/summ … (sprint 5) |
| 020/T015 | back | M | 0.9 | 0.4 | Server tuning with evidence: pgx pool sizing, HTTP timeouts, gzip for JSON > 1 KB, `automaxprocs`, `GOMEMLIMIT` (researc … (sprint 5) |
| 020/T017 | back | M | 0.9 | 0.4 | Go micro-benchmarks (`testing.B`) for `kernel/money.Allocate`, LWW compare, skeleton PII gate, large JSON encoding; `ben … (sprint 5) |
| 020/T019 | back | M | 0.9 | 0.4 | Run the after-suite (same matrix as T008) and write `docs/performance/report.md`: per-endpoint before/after, response ti … (sprint 5) |
| 020/T020 | back | M | 0.9 | 0.4 | Finalize `docs/architecture/nfr.md` with measured values and links to evidence (rubric #49, SC-004) (sprint 5) |
| 020/T021 | back | M+ | 1.3 | 0.7 | Write `docs/architecture/design-patterns.md`: Repository + Repository Factory, Unit of Work, Transactional Outbox, Strat … (sprint 5) |
| 020/T022 | back | M | 0.9 | 0.4 | Update `README.md` links and `specs/RUBRIC-COVERAGE.md` rows #44, #45, #46, #48, #49, #50, #51 with evidence (sprint 5) |
| 021/T012 | back | M | 0.9 | 0.4 | Final rubric audit: walk #1–#62 in `docs/grading-rubric.md`, confirm each definition-of-done bullet with an evidence lin … (sprint 3) |
| 021/T013 | back | M | 0.9 | 0.4 | Prepare the demo script `docs/demo/rubric-walkthrough.md` mapping each rubric item to where it is shown live (URL, comma … (sprint 3) |

## 3. Totals and pacing

- Everything above: careful **144–224 h**, trust **65–101 h**. That is more than one person's share of Sprints 3–5. P6 and P7 are meant to be split with Sadra.
- P0–P4 alone (unblock the team, 005 backend, Sprint 3 design gates and foundations, Figma/C4/sequence evidence): careful 59–92 h, trust 25–40 h, or about 16 / 7 working days at 4.5 focused hours a day.
- Mode: use careful mode for 005 (auth is security-critical) and 017 (irreversible deletion, key handling). Trust mode with the five-point check is fine for docs, diagrams, and the P6 CRUD endpoints.

## 4. Not on this list (and why)

- `[front]` and `[ai]` tasks: outside your roles.
- Complex `[devops]` (019 Helm/k3s/observability, 020 k6 suite, CI jobs): Mahziar's area. Simple devops you could pick up if Mahziar is overloaded: 013 T005, 016 T004, 017 T004 (client regeneration), 019 T001 (inventory + SOPS skeleton).
- Design **approvals**: they're yours as the human designer, but they're a decision, not a task, so they have no estimate. Agents must never write `APPROVED` for you.
