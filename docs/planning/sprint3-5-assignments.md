# Sprints 3–5 Task Assignments

> **Superseded 2026-12-15.** Assignments here are replaced by [`sprint-plan-2026-12-16.md`](sprint-plan-2026-12-16.md). Kept for history.

Prepared 2026-11-20. Status of each kind of assignment:

| What | Status | Where |
|---|---|---|
| Sprint 1 tasks (001–011) | **Unchanged.** Nobody's Sprint 1 task was moved, because owners may have unpushed work | [`sprint1-assignments.csv`](sprint1-assignments.csv) |
| Mohammad Yavari's new tasks (103 in 012–021) | **Applied**: `owner` column, GitHub assignee `myavarih`, Jira assignee | [`next-tasks.csv`](next-tasks.csv) |
| Everyone else's new tasks (116) | **Proposed only**, unassigned on GitHub and Jira until each person agrees | `proposed_owner` column in [`next-tasks.csv`](next-tasks.csv) |
| Takeover of some 005 tasks | **Recommendation**, to discuss with Amirhossein; swap only if he agrees | §4 below |

Hours use the Sprint 1 scale ([`next-tasks.md`](next-tasks.md) §1); ranges are −20 % / +25 %.

## 1. Mohammad Yavari — 103 tasks (applied)

| Group | Tasks | Careful (h) | Trust (h) |
|---|--:|--:|--:|
| Design (all 11 design tasks in 012–021) | 11 | 23–36 | 6.6–10.4 |
| Backend: 013-shared-spaces | 16 | 21–33 | 10–16 |
| Backend: 016-cloud-sync | 16 | 21–33 | 10–16 |
| Backend: 017-privacy-shredding | 8 | 9–15 | 4.6–7.1 |
| Backend: 018-admin-portal | 18 | 24–37 | 11–18 |
| Backend: 020-performance-hardening | 15 | 15–23 | 7.0–10.9 |
| Backend: 021-rubric-closeout | 7 | 6.4–10.0 | 3.0–4.8 |
| DevOps: 020 load-test chain + simple devops | 12 | 9–14 | 4.6–7.2 |
| **Total** | **103** | **129–202** | **58–90** |

About 36 working days careful or 16 trust at 4.5 focused hours a day, across Sprints 3–5. Work order: [`yavari-next-tasks.md`](yavari-next-tasks.md).

Why this set: it's every task in your roles (`[back]`, `[design]`, simple `[devops]`) in the features that sit on code you already wrote (UoW, kernel, migrations, error pipeline, crypto proxy). Whole features stay with one backend owner (013, 016, 017, 018, 020, 021), so backend work in a feature never waits on another backend person. The 020 load-test chain (perf env, seeders, baseline, report script) is included, so profiling and optimization don't wait on DevOps.

## 2. Do your tasks depend on other people?

Within 012–021, only these real waits remain, each with a way to start now (details in each feature's `tasks.md` → **Working without waiting**):

| Your tasks | Wait on | Owner | How you start anyway |
|---|---|---|---|
| 013, 016, 017, 018 backend | 005 ports: `Encryptor`/DEK, `TokenIssuer`, `RateLimiter`, auth middleware, Idempotency | Amirhossein (Sprint 1) | Code against the port interfaces fixed in `specs/005-onboarding-auth/contracts/README.md` §2 with in-memory fakes. Real wiring waits for 005, unless you do the §4 swap |
| 018 T016, T021, T022, T024 (skeleton forwarding, proposal consumer, quality proxy) | Sealed admin proto (018 T005) | Roham | Ask Roham to do T005 first (≈ 1 h). After that, use generated stubs + a fake gRPC server; no further wait on the AI side |
| 021 T011 (Swagger on staging) | Staging host (019) | Mahziar | Moved to Mahziar (see §3) |
| 021 T012 final audit | Everyone's evidence | all | Last step by design |
| UI-gated work in other people's features | Your own design approvals | you | Not a wait for you; others wait on you, so P2 design gates come early |

Sprint 1 completion of 004–008 affects the front work in 012–017 for others, but none of your 103 tasks.

## 3. What was moved, and why

No Sprint 1 task changed owner. Changes relative to the first draft of this plan (which only existed in this branch):

| Change | Why |
|---|---|
| Dropped the proposed takeover of all 22 005 `[back]` tasks from Amirhossein | He may have unpushed local work; Sprint 1 owners stay as they are. Replaced by the smaller, opt-in swap in §4 |
| 019 T001 (inventory/SOPS skeleton) back to Mahziar | His provisioning task T003 needs it; one owner for the chain |
| 021 T011 (Swagger check on staging) to Mahziar | He owns the staging host |
| 020 T005–T008, T018 (perf env, seeders, baseline, report script) to Mohammad Yavari | Profiling and optimizations (020 T010–T017) can't start before the baseline; one owner removes that wait. Mahziar keeps every other devops task |
| 020 T016 (AI hot path) reworded so Roham profiles the AI service himself | It used to wait on core profiling (T010) |
| 018 T005 (seal admin proto) marked "do first" | Unblocks both core and AI halves of 018 at once |
| 017, 018, 020 dependency lines rewritten | They drew independent chains as if they waited on each other |
| 019 T022–T023 (backup scripts) proposed for Sadra | Sadra does backend + simple devops and lost the backend work he'd otherwise take in 016/017/020 |

## 4. Takeover recommendation (talk to Amirhossein first)

All of your 013/016/017/018 backend can start with fakes, but it can't be wired to real auth and encryption until 005's backend exists. Amirhossein owns those 22 `[back]` tasks (none closed yet) plus 38 front tasks. Ask him whether he's started; if not, swap:

**Option B (recommended, small): you take 5 tasks, 7.0–11.0 h careful / 3.3–5.1 h trust.** These are the ports your work needs:

| Task | Issue | What |
|---|---|---|
| 005/T004 | #263 | Write tests, then implement internal/infrastructure/crypto/envelope.go (NewDEK, wrap/unwrap with AES |
| 005/T005 | #264 | Write tests, then implement internal/infrastructure/tokens/jwt/issuer.go (EdDSA, claims per FR-031,  |
| 005/T007 | #266 | Write tests, then implement internal/infrastructure/ratelimit/redis/limiter.go (GCRA via redis_rate) |
| 005/T008 | #267 | Write tests, then implement internal/presentation/middleware/{auth.go,require_role.go}: bearer parsi |
| 005/T009 | #268 | Add problem types (unauthorized, forbidden, rate-limited, captcha-required, captcha-invalid, otp-inv |

**Amirhossein's replacement: 5 front tasks, 6.5–10.1 h careful / 2.9–4.5 h trust**, taken from Aria's proposed 014 load (Aria is the heaviest front person, so this helps her too):

| Task | What |
|---|---|
| 014/T003 | Write tests (Saturday-start week, season boundaries, year, week crossing Jalali year end, future anc |
| 014/T004 | Write tests, then implement `export/cell_escape.dart` (`=`, `+`, `-`, `@`, tab, CR prefixed with `'` |
| 014/T005 | Write a 16-case matrix (4 periods × 4 fixtures incl. splits, transfers, deletes, zero income), then  |
| 014/T007 | Write content tests (sheet names, RTL flag, column order, int cells, ≥ 2^53 → text, Toman display co |
| 014/T014 | Network guard test: whole feature suite with a failing HTTP client → 0 calls (FR-030) |

**Option A (full): you take all 22 005 `[back]` tasks (22–34 h careful / 10–16 h trust)**; Amirhossein gets 017's front tasks plus 014 T003, T004, T007 (13 tasks, 19–30 h careful / 9–14 h trust). Pick A only if he hasn't started 005's backend at all.

**If he agrees**, record the swap in [`sprint1-assignments.csv`](sprint1-assignments.csv) (owner column) and [`next-tasks.csv`](next-tasks.csv) (`proposed_owner`), reassign the GitHub issues (`gh issue edit <n> --add-assignee myavarih --remove-assignee <his login>`), then run `jira_sync.py sync --update` so Jira assignees follow.

## 5. Everyone's load (Sprint 1 open + 012–021 proposed, before any swap)

| Person | Sprint 1 open | New | Total | Careful (h) | Trust (h) | New areas |
|---|--:|--:|--:|--:|--:|---|
| Mohammad Yavari | 0 | 103 | 103 | 129–202 | 58–90 | all design; 013, 016, 017, 018, 020, 021 back; 020 load-test chain; simple devops |
| Aria Doostkhah | 56 | 22 | 78 | 102–159 | 50–79 | 014 front, 017 front |
| Sepehr Narimani | 60 | 17 | 77 | 98–153 | 47–74 | 013 front, 016 front |
| Amirhossein Rastegar | 60 | 28 | 88 | 91–142 | 44–68 | 012 front, 015 front, 019 front |
| Mahziar Mirazimi | 61 | 28 | 89 | 84–132 | 43–67 | 013 devops, 014 devops, 016 devops, 018 devops, 019 devops, 021 devops |
| Mohammad Amin Bahari | 26 | 9 | 35 | 48–74 | 24–37 | 018 front |
| Sadra Sefidgari | 31 | 3 | 34 | 35–55 | 17–27 | 019 back, 019 devops |
| Roham Izadidoost | 37 | 9 | 46 | 28–44 | 14–21 | 017 ai, 018 ai, 020 ai |

Front split: Aria 014 + 017 (she builds the 004 kit those screens use), Sepehr 013 + 016 (spaces and the sync engine, next to his 006 ingestion work), Mohammad Amin 018 (admin web + mobile skeleton upload), Amirhossein 012 + 015 + 019 T017 (lighter, because 005 stays his). Roham takes every `[ai]` task.

**Sadra has the most spare capacity** (31 open Sprint 1 tasks, 3 new). He is the natural person to help whoever falls behind in Sprint 1 backend (006 templates, 007 classify) or, if Mohammad Yavari's load proves too high, to take 013's backend.

## 6. Full list of Mohammad Yavari's tasks

<details><summary>Design (all 11 design tasks in 012–021) — 11</summary>

| Task | Sprint | Domain | Size | Careful h | Trust h | Title |
|---|:-:|---|---|--:|--:|---|
| 012/T001 | 3 | design | design | 1.8 | 0.3 | Create `docs/design-system/screens/c09_budget_editor.{html,png}` (sheet: category rows with `AmountField` |
| 013/T001 | 4 | design | design | 2.4 | 0.4 | Create mockups `c12_space_create_join`, `c13_space_add_expense` (payer picker, `AmountField`, description |
| 013/T002 | 4 | design | design | 0.6 | 0.1 | Create `c15_app_menu.{html,png}`: sheet from the S02 top bar listing «فضاهای اشتراکی», «گزارش‌ها و خروجی» |
| 014/T001 | 3 | design | design | 1.2 | 0.2 | Create `c17_export_states.{html,png}` (generating slip with progress, done slip with «ذخیره در فایل» / «ا |
| 015/T001 | 3 | design | design | 1.8 | 0.3 | Replace «رمزگذاری سرتاسری» on S14 and the M05 backup card with copy accurate under ADR-0008 (research R3) |
| 016/T001 | 4 | design | design | 1.8 | 0.3 | Create `c20_sync_consent`, `c21_sync_restore`, `c22_sync_turn_off` (HTML+PNG) in `docs/design-system/scre |
| 017/T001 | 3 | design | design | 2.4 | 0.4 | Fix S15 and M02 copy to match architecture §7.7 (server rows deleted and encrypted fields unreadable imme |
| 018/T001 | 4 | design | design | 2.4 | 0.4 | Create `c25_template_editor`, `c26_publish_confirm`, `c28_admin_login_states` (desktop, Receipt styling c |
| 021/T001 | 3 | design | design | 3.0 | 1.5 | Build the Figma component library page from Receipt tokens (colors, type, 0 px corners): buttons, inputs, |
| 021/T002 | 3 | design | design | 8.7 | 2.9 | Build frames for S01–S16, M01–M10 (420 px) and A01–A03 (1440 px) plus c01–c08 states from the approved PN |
| 021/T003 | 3 | design | design | 3.0 | 1.5 | Wire prototype flows: onboarding → dashboard → review queue → ledger → detail/split; manual entry; budget |

</details>

<details><summary>Backend: 013-shared-spaces — 16</summary>

| Task | Sprint | Domain | Size | Careful h | Trust h | Title |
|---|:-:|---|---|--:|--:|---|
| 013/T003 | 4 | back | data | 1.5 | 0.8 | Write `testdata/split-allocation-vectors.json` (≥ 60 cases: equal/percent/exact, 1 Rial over 3, 20 member |
| 013/T004 | 4 | back | S | 0.3 | 0.1 | Merge `contracts/openapi-spaces.yaml` into `services/core/api/openapi.yaml` (if not already merged by the |
| 013/T006 | 4 | back | L+ | 2.5 | 1.3 | Write migration test, then add `services/core/migrations/0000NN_core_spaces.{up,down}.sql` per data-model |
| 013/T007 | 4 | back | L | 1.8 | 0.8 | Write tests from the shared vectors, then confirm/extend `kernel/money.Allocate` for weights and determin |
| 013/T008 | 4 | back | L | 1.8 | 0.8 | Write tests (round-trip, AAD mismatch fails, DEK destroy makes ciphertext unreadable), then implement `in |
| 013/T009 | 4 | back | L+ | 2.5 | 1.3 | Write tests, then implement domain entities (`Space`, `SpaceMember`, `SpaceExpense`, `Share`, `Settlement |
| 013/T010 | 4 | back | L | 1.8 | 0.8 | Write tests (balances sum to 0, greedy ≤ n−1 transfers and zeroes all balances over 1,000 random vectors) |
| 013/T011 | 4 | back | L | 1.8 | 0.8 | Write tests, then implement `SpaceMembershipMiddleware` (non-member → 404) and `RequireSpaceRole(owner)`  |
| 013/T012 | 4 | back | L+ | 2.5 | 1.3 | Write integration tests (create → owner + code; join valid/expired/rotated/wrong; claim placeholder; 11th |
| 013/T013 | 4 | back | L+ | 2.5 | 1.3 | Write integration tests (equal/exact/percent, exact mismatch → 422 with `invalid_params`, retry with same |
| 013/T014 | 4 | back | L+ | 2.5 | 1.3 | Write integration tests (pending → confirmed by receiver only, double confirm idempotent, sender confirm  |
| 013/T015 | 4 | back | M | 0.9 | 0.4 | Audit entries for every FR-050 action (IDs only) and an encryption-leak scan test: after the suite, grep  |
| 013/T023 | 4 | back | L+ | 2.5 | 1.3 | Write integration tests, then implement `members.go` and routes `PATCH/DELETE /v1/spaces/{id}`, `POST …/m |
| 013/T024 | 4 | back | S | 0.3 | 0.1 | Register a `UserDeletionHandler` with the 017 registry: tombstone memberships (`kind = deleted`, nickname |
| 013/T025 | 4 | back | M | 0.9 | 0.4 | API test matrix for every `spaces` operation covering 200/201/204, 400/422, 401, 403, 404, 409, 429; add  |
| 013/T028 | 4 | back | S | 0.3 | 0.1 | Update `specs/RUBRIC-COVERAGE.md` (#2 RBAC adds space roles, #11 E2E, #17 atomic expense write) and `docs |

</details>

<details><summary>Backend: 016-cloud-sync — 16</summary>

| Task | Sprint | Domain | Size | Careful h | Trust h | Title |
|---|:-:|---|---|--:|--:|---|
| 016/T002 | 4 | back | S | 0.3 | 0.1 | Merge `contracts/openapi-sync.yaml` into `services/core/api/openapi.yaml` if not merged by the planning P |
| 016/T003 | 4 | back | data | 1.5 | 0.8 | Write `testdata/sync-lww-vectors.json` (≥ 40 cases: newer/older timestamp, same timestamp higher version, |
| 016/T005 | 4 | back | L+ | 2.5 | 1.3 | Write migration test, then add `0000NN_core_replica.{up,down}.sql` (six replica tables, `sync_devices`, ` |
| 016/T006 | 4 | back | L | 1.8 | 0.8 | Write tests (each table: allowed fields accepted, unknown → `invalid_fields`, MinorUnits parsing, clock s |
| 016/T007 | 4 | back | L | 1.8 | 0.8 | Write tests (round-trip, AAD binding to table/id/field, wrong user DEK fails), then implement `infrastruc |
| 016/T008 | 4 | back | L+ | 2.5 | 1.3 | Write integration tests from the LWW vectors, then implement `replica_repository.go` single-statement LWW |
| 016/T009 | 4 | back | L+ | 2.5 | 1.3 | Write integration tests (insert, update changing category/amount/month, tombstone, split replaces parent  |
| 016/T010 | 4 | back | L+ | 2.5 | 1.3 | Write integration tests (500-record batch in one transaction; failure on record 400 rolls back the batch; |
| 016/T011 | 4 | back | L+ | 2.5 | 1.3 | Write integration tests (cursor paging across tables, `has_more`, decrypted fields, other user's rows nev |
| 016/T012 | 4 | back | L | 1.8 | 0.8 | Write tests, then implement `status.go` and `GET /v1/sync/status` (record count, last push, devices in 30 |
| 016/T013 | 4 | back | M | 0.9 | 0.4 | Encryption scan test: after the suite, dump replica tables and captured logs, grep for synthetic merchant |
| 016/T022 | 4 | back | L+ | 2.5 | 1.3 | Write integration tests, then implement `delete_replica.go` + `DELETE /v1/sync/replica` (one transaction, |
| 016/T023 | 4 | back | S | 0.3 | 0.1 | Register a `UserDeletionHandler` with 017's registry deleting replica rows, rollups, and `sync_devices`;  |
| 016/T024 | 4 | back | L | 1.8 | 0.8 | Write tests, then implement `summary.go` + `GET /v1/dashboard/summary` reading only `monthly_rollups`; ad |
| 016/T025 | 4 | back | M | 0.9 | 0.4 | API test matrix for every `sync` operation (200/204, 400, 401, 403, 404, 409, 413, 422, 429) and 200 + 4x |
| 016/T028 | 4 | back | S | 0.3 | 0.1 | Update `specs/RUBRIC-COVERAGE.md` (#17 push transaction, #44 rollups) and architecture §7.6 with the impl |

</details>

<details><summary>Backend: 017-privacy-shredding — 8</summary>

| Task | Sprint | Domain | Size | Careful h | Trust h | Title |
|---|:-:|---|---|--:|--:|---|
| 017/T002 | 3 | back | M | 0.9 | 0.4 | Amend ADR-0008 "Consequences" with the key-outside-backup rule (research R2) and write `docs/security/dat |
| 017/T003 | 3 | back | S | 0.3 | 0.1 | Merge `contracts/openapi-account.yaml` into `openapi.yaml` (add 200/4xx examples), `oasdiff breaking` = 0 |
| 017/T005 | 3 | back | L+ | 2.5 | 1.3 | Write migration test, then add migration `0000NN_core_user_keys` (create `core.user_keys`, copy `users.de |
| 017/T006 | 3 | back | L | 1.8 | 0.8 | Write tests, then implement `usecase/account/registry.go` (`UserDeletionHandler`, ordered registration) a |
| 017/T007 | 3 | back | L+ | 2.5 | 1.3 | Write integration tests (all handlers run; handler failure rolls back incl. key deletion; second call → 2 |
| 017/T008 | 3 | back | L+ | 2.5 | 1.3 | Write integration tests, then implement `account_controller.go`: `DELETE /v1/me` and `DELETE /v1/devices/ |
| 017/T009 | 3 | back | S | 0.3 | 0.1 | Switch the admin CLI `api user delete --phone` to the same use case with an audit entry (FR-043) |
| 017/T022 | 3 | back | M | 0.9 | 0.4 | API test matrix (204, 401, 403, 429) and update `specs/RUBRIC-COVERAGE.md` (#30 data protection, #10 endp |

</details>

<details><summary>Backend: 018-admin-portal — 18</summary>

| Task | Sprint | Domain | Size | Careful h | Trust h | Title |
|---|:-:|---|---|--:|--:|---|
| 018/T002 | 4 | back | S | 0.3 | 0.1 | Merge `contracts/openapi-admin.yaml` into `openapi.yaml`; `oasdiff breaking` = 0; add an `admin` client g |
| 018/T004 | 4 | back | data | 1.5 | 0.8 | Write `testdata/skeleton-vectors.json` (≥ 80 cases: synthetic messages → expected skeleton or `drop`; red |
| 018/T006 | 4 | back | L+ | 2.5 | 1.3 | Write migration test, then add `0000NN_core_admin` (admin_credentials with role trigger, template_drafts, |
| 018/T008 | 4 | back | L | 1.8 | 0.8 | Write tests (Argon2id params, TOTP ±1 step and replay rejection, breached-password list), then implement  |
| 018/T009 | 4 | back | L+ | 2.5 | 1.3 | Write integration tests (login success → cookie + token; generic 401 on any wrong factor; 6th failure → 4 |
| 018/T010 | 4 | back | M | 0.9 | 0.4 | Extend `api admin grant` with `--email` (one-time password + TOTP URI printed once, audited) and `api adm |
| 018/T011 | 4 | back | M | 0.9 | 0.4 | Generated route-table test: every `/admin/v1/*` route except login/refresh → 401 without token, 403 with  |
| 018/T012 | 4 | back | L | 1.8 | 0.8 | Write tests, then implement `templates.go` + `GET /admin/v1/templates` (active bundle, fixture counts, 7- |
| 018/T013 | 4 | back | L+ | 2.5 | 1.3 | Write integration tests (create from template/proposal/empty; concurrent PUT → 409; delete), then impleme |
| 018/T014 | 4 | back | L | 1.8 | 0.8 | Write tests (RE2-unsafe → error; 2 KB size limit; failing fixture diff; unknown taxonomy id; cluster samp |
| 018/T015 | 4 | back | L+ | 2.5 | 1.3 | Write integration tests (needs `catalog_publisher`; stale TOTP or replay → 401; failing draft → 422 with  |
| 018/T016 | 4 | back | L+ | 2.5 | 1.3 | Write integration tests (device token required; > 20 items → 422; 21st item/day/device → 429; core PII ga |
| 018/T017 | 4 | back | L | 1.8 | 0.8 | Write tests (day ≤ today, duplicate day per device → 409, counts only), then implement `catalog/parse_sta |
| 018/T021 | 4 | back | L | 1.8 | 0.8 | Write tests (idempotent on redelivery via `processed_events`; malformed message → DLQ), then implement `c |
| 018/T022 | 4 | back | M+ | 1.3 | 0.7 | Implement `proposals.go` + `GET /admin/v1/proposals`, `GET …/samples` (AI proxy), `POST …:reject` (AI `Re |
| 018/T024 | 4 | back | L | 1.8 | 0.8 | Write tests (AI down → 503; INV-9 contract scan of every admin response for synthetic user markers, phone |
| 018/T036 | 4 | back | M | 0.9 | 0.4 | Add 200 + 4xx examples for every new operation and API tests for 200/400/401/403/404/409/422/423/429/503  |
| 018/T037 | 4 | back | S | 0.3 | 0.1 | Update `specs/RUBRIC-COVERAGE.md` (#2 RBAC admin portal, #19 frontend in Compose, #59/#61 AI induction) a |

</details>

<details><summary>Backend: 020-performance-hardening — 15</summary>

| Task | Sprint | Domain | Size | Careful h | Trust h | Title |
|---|:-:|---|---|--:|--:|---|
| 020/T001 | 5 | back | M | 0.9 | 0.4 | Write `docs/architecture/nfr.md` first draft from architecture §5 QA-1…QA-8: targets for performance, ava |
| 020/T002 | 5 | back | L+ | 2.5 | 1.3 | Write tests (route template labels, no raw IDs, `unmatched` fallback, status classes), then implement `pr |
| 020/T003 | 5 | back | M | 0.9 | 0.4 | Wire metrics into core-api and core-worker composition roots, add a cardinality test that runs the API te |
| 020/T009 | 5 | back | M | 0.9 | 0.4 | Write a conformance test that the catalog GETs honour the already-sealed `ETag` / `If-None-Match` / `304` |
| 020/T010 | 5 | back | M | 0.9 | 0.4 | Profile under 100 VUs: pprof CPU/heap per endpoint, `pg_stat_statements` top-10, `EXPLAIN (ANALYZE, BUFFE |
| 020/T011 | 5 | back | L | 1.8 | 0.8 | Write tests (hit, miss, version bump on publish deletes keys, 304 on matching `If-None-Match`, singleflig |
| 020/T012 | 5 | back | L | 1.8 | 0.8 | Write query-count tests, then remove N+1 in spaces detail, admin templates, and sync pull (joined aggrega |
| 020/T013 | 5 | back | M+ | 1.3 | 0.7 | Add indexes found in T010 as separate migrations with EXPLAIN before/after recorded in the report |
| 020/T014 | 5 | back | L | 1.8 | 0.8 | Write tests (TTL, invalidation in the push after-commit hook), then add the 60 s Redis cache for `GET /v1 |
| 020/T015 | 5 | back | M | 0.9 | 0.4 | Server tuning with evidence: pgx pool sizing, HTTP timeouts, gzip for JSON > 1 KB, `automaxprocs`, `GOMEM |
| 020/T017 | 5 | back | M | 0.9 | 0.4 | Go micro-benchmarks (`testing.B`) for `kernel/money.Allocate`, LWW compare, skeleton PII gate, large JSON |
| 020/T019 | 5 | back | M | 0.9 | 0.4 | Run the after-suite (same matrix as T008) and write `docs/performance/report.md`: per-endpoint before/aft |
| 020/T020 | 5 | back | M | 0.9 | 0.4 | Finalize `docs/architecture/nfr.md` with measured values and links to evidence (rubric #49, SC-004) |
| 020/T021 | 5 | back | M+ | 1.3 | 0.7 | Write `docs/architecture/design-patterns.md`: Repository + Repository Factory, Unit of Work, Transactiona |
| 020/T022 | 5 | back | M | 0.9 | 0.4 | Update `README.md` links and `specs/RUBRIC-COVERAGE.md` rows #44, #45, #46, #48, #49, #50, #51 with evide |

</details>

<details><summary>Backend: 021-rubric-closeout — 7</summary>

| Task | Sprint | Domain | Size | Careful h | Trust h | Title |
|---|:-:|---|---|--:|--:|---|
| 021/T004 | 3 | back | M+ | 1.3 | 0.7 | Write `docs/architecture/c4/workspace.dsl` (System Context, Container incl. mobile app, core-api, core-wo |
| 021/T005 | 3 | back | M | 0.9 | 0.4 | Add `alt`/`opt`/`break` error branches to the existing §7 sequence diagrams (7.1 parse failure → generic  |
| 021/T006 | 3 | back | M | 0.9 | 0.4 | Add new sequence diagrams: §7.0 phone OTP login (CAPTCHA missing/invalid, rate-limited, wrong code with r |
| 021/T009 | 3 | back | L | 1.8 | 0.8 | Write tests, then add `WithIsolation(level)` to the UoW and `tx_retry.go` (retry SQLSTATE `40001`/`40P01` |
| 021/T010 | 3 | back | M+ | 1.3 | 0.7 | Write `tests/integration/concurrency_test.go`: 1,000 parallel iterations of competing sync pushes for one |
| 021/T012 | 3 | back | M | 0.9 | 0.4 | Final rubric audit: walk #1–#62 in `docs/grading-rubric.md`, confirm each definition-of-done bullet with  |
| 021/T013 | 3 | back | M | 0.9 | 0.4 | Prepare the demo script `docs/demo/rubric-walkthrough.md` mapping each rubric item to where it is shown l |

</details>

<details><summary>DevOps: 020 load-test chain + simple devops — 12</summary>

| Task | Sprint | Domain | Size | Careful h | Trust h | Title |
|---|:-:|---|---|--:|--:|---|
| 013/T005 | 4 | devops | S | 0.3 | 0.1 | Regenerate the Dart client (`apps/mobile/packages/smartfinance_api`) for the `spaces` tag via `make gener |
| 016/T004 | 4 | devops | S | 0.3 | 0.1 | Regenerate the Dart client for tag `sync`; extend `check-generated` |
| 017/T004 | 3 | devops | S | 0.3 | 0.1 | Regenerate the Dart client for the new operations |
| 017/T011 | 3 | devops | M+ | 1.3 | 0.7 | Write `scripts/db/test_backup_shred.sh` and a CI job: seed a user with envelope fields → `pg_dump --exclu |
| 018/T003 | 4 | devops | M+ | 1.3 | 0.7 | Wire `make generate` for the admin Dart client and the new proto; extend `check-generated` |
| 020/T005 | 5 | devops | M+ | 1.3 | 0.7 | Add a Compose observability profile (`deploy/compose/observability/`: Prometheus scraping internal ports, |
| 020/T006 | 5 | devops | M+ | 1.3 | 0.7 | Create the reference environment `perf/env/compose.perf.yaml` (CPU/memory limits, fake LLM 400 ms, fake c |
| 020/T007 | 5 | devops | data | 1.5 | 0.8 | Write seeders `perf/k6/seed/` (1,000 devices with pre-minted tokens via a perf-only CLI subcommand, 200 u |
| 020/T008 | 5 | devops | M+ | 1.3 | 0.7 | Run the baseline at 10/50/100/200 VUs × 3 repetitions + 30-min soak at 50 VUs on the reference environmen |
| 020/T018 | 5 | devops | M | 0.9 | 0.4 | Implement `perf/report/build.py` (uv, matplotlib) producing comparison charts and tables between two SHAs |
| 021/T007 | 3 | devops | M | 0.9 | 0.4 | CI check that every Mermaid block in `docs/architecture/*.md` renders (mermaid-cli in Docker) and that `c |
| 021/T008 | 3 | devops | M | 0.9 | 0.4 | Extend `scripts/planning/github_issues_sync.py` and `jira_sync.py` to include features 012–021 with type  |

</details>
