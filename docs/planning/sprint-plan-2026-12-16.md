# SmartFinance / حسابچی: Task Plan, 16–25 December 2026 (3 + 4 + 3 days)

| | |
|---|---|
| **Prepared** | 2026-12-15, from `main @ 1a2bbf6`, the open PRs and the unmerged branches |
| **Replaces** | every earlier assignment in `sprint1-assignments.csv`, `next-tasks.csv`, `sprint3-5-assignments.md` and the owner columns of `roadmap.md` (PR #909). Those files keep their history; this plan is the single source of truth from now on |
| **Inputs** | `docs/features-and-scope.md`, `docs/grading-rubric.md`, `specs/001`–`021` task lists, `docs/planning/roadmap.md` (branch `sprint4/Ai/docs/roadmap-and-ai-progress`, PR #909), `tech-debt.md`, the 9 open PRs and 196 unmerged branches |
| **Companion file** | [`sprint-plan-2026-12-16.csv`](sprint-plan-2026-12-16.csv): every task, owner, period, hours and dependency |

> **Assumptions.** The final demo date is not confirmed, so the plan covers 10 calendar days from tomorrow. Capacity is about **6 focused hours per person per day** (18 h, 24 h, 18 h) measured in the *careful* estimates from `next-tasks.csv`. Hours are estimates: re-plan at the end of each period, do not stretch a period.

## 1. What changed since the roadmap (so the roadmap is partly stale)

The roadmap in PR #909 was written on 8–9 December. Since then `main` has moved on (Calm v2 UI, OTP, bank templates, mobile domain logic). Checked against code on `main`:

| Roadmap said | Now |
|---|---|
| P0-1 drift + SQLCipher missing | **Done.** `vault.dart` (SQLCipher key in secure storage), drift schema and repositories are on `main` |
| P0-4 SMS/notification capture missing | **Done.** Kotlin `SmsReceiver`, `FinanceNotificationListener`, Keystore-encrypted inbox, `InboxWorker`, 90-day backfill, dedupe, transfer matching |
| Crypto mobile is a placeholder | **Real screens** (portfolio, add address with QR, asset sheet, valuation). Remaining: sync tests, E2E |
| Budget mobile is a placeholder | Still a placeholder page, but the domain logic landed (`BudgetMath`, `JalaliPeriod`, `RecurringDetector`) |
| Dong / sync / export mobile: nothing | Domain pieces landed (`SplitAllocator`, `SyncLwwResolver`, `ReportPeriodRange`, `ExportCellEscape`, `SkeletonBuilder`) and API client DTOs. **No screens yet** |
| Design v2 undecided | **Decided.** ADR-0016, Calm money v2 tokens and kit merged; S01–S16, M01–M10, A01–A03 and c01–c30 are approved in `SCREEN_CATALOG.md` (2026-12-10), so the "Blocked by cNN approval" notes in the task lists are stale |
| Real OTP provider missing | **Done.** Ferz provider and Redis OTP challenge store merged (#926, #927) |
| Bank templates: 4 banks | Mellat, Melli, Blubank, Saman, Sepah, Eghtesad Novin, Pasargad, Saderat, Tejarat |
| Logger redaction (001 T081/T086) | **Done** (#920) |
| TD-008 timeout, `ai` DB roles, golden set 337 | **Still on open PRs** (#907, #908) or unfixed (TD-008) |
| Admin web | `apps/admin_web` does **not exist** yet |

## 2. How task status was decided

The `tasks.md` checkboxes are stale, so each of the 673 listed tasks was classified from evidence:

| Status | Tasks | Evidence | What happens |
|---|--:|---|---|
| Done (checked) | 236 | already `[x]` | nothing |
| Done, not ticked | 72 | a merged commit on `main` cites the task id | **ticked in this PR** |
| Done on an open PR/branch | 2 | cited on a Roham branch (003 T032, 007 T005) | merge the PR, then tick |
| Likely done | 74 | every file path in the task text exists on `main` | owner confirms and ticks (0.1 h each, in `sprint-plan.csv` as `confirm`) |
| Remaining | 289 | none of the above | scheduled below. Tasks marked **verify** are probably implemented under a different path than the plan says (for example 005 JWT and OTP); the owner checks the code and ticks instead of rebuilding (0.25 h each) |

Plus **27 new items (N-xx)** that the task lists do not contain but the current state needs (timeouts, Redis migrations, skeleton pipeline wiring, security hardening).

## 3. Rules used to assign

- **Lanes.** Backend: Sadra and Mohammad Yavari (with light frontend and devops). AI: Roham. Frontend: Aria, Amirhossein, Mohammad Amin. DevOps: Mahziar. Sepehr is not on this plan: his work is merged (SMS capture, ledger delete/trash, crypto scan and valuation) and nothing is assigned to him.
- **Vertical slices.** Each person owns whole features end to end, so almost nothing waits on a teammate. Where two people touch the same slice the shared file or number is fixed in this document (for example the classify timeouts: AI level 6 s, core 8 s).
- **Design gates.** Every screen needed in this plan is already in `SCREEN_CATALOG.md` as approved. No one writes `APPROVED`; if a new screen appears, it goes to the designer first.
- **Data.** Synthetic data only. Money is `int64` Rials.
- **Branches.** `sprint4/<type>/<short-description>` from fresh `main`, one PR per work package, human review before merge.
- **Stretch** items are listed after each period. Do them only if the period finished early; they are not promised.

## 4. Load at a glance

Hours of planned (non-stretch) work against capacity.

| Person | Lane | P1 (16–18 Dec) cap 18 | P2 (19–22 Dec) cap 24 | P3 (23–25 Dec) cap 18 | Total |
|---|---|--:|--:|--:|--:|
| Sadra | Backend (+ light frontend, light devops) | 19.4 | 22.4 | 20.2 | 62.1 |
| Mohammad Yavari | Backend (+ light frontend, light devops) | 16.8 | 24.2 | 17.6 | 58.6 |
| Aria | Frontend | 17.4 | 22.1 | 18.4 | 57.9 |
| Amirhossein | Frontend | 14.5 | 21.7 | 20.2 | 56.4 |
| Mohammad Amin | Frontend | 17.9 | 23.9 | 18.0 | 59.8 |
| Roham | AI service | 12.9 | 14.9 | 12.0 | 39.8 |
| Mahziar | DevOps | 16.5 | 21.7 | 13.7 | 51.9 |

## 5. Cross-person dependencies (the complete list)

Everything not listed here can start on day 1 of its period and finish without waiting for anyone.

| # | Waiting | Needs | Why | Safe because |
|---|---|---|---|---|
| 1 | Mahziar P3 (018 T034/T035 admin-web image and CI) | Mohammad Amin P1 (018 T025 scaffold `apps/admin_web`) | the Dockerfile builds that app | two periods of slack; Amin does the scaffold first |
| 2 | Mohammad Yavari P3 (N-14 skeleton smoke test) | Roham P1 (N-21 `SubmitSkeletons` servicer merged) | the end-to-end path needs both sides | Yavari builds and tests N-10 against a fake AI in P1; only the final smoke waits |
| 3 | Roham P2 (001 T082, 007 T006 red-team and redaction tests) | Sadra P1 (001 T013 `pii-redaction-vectors.json`, 006 T003 `scrubber-vectors.json`) | shared test vectors | Sadra writes both files on day 1 of P1 |
| 4 | Mohammad Amin P3 (016 sync UI) | Amirhossein P1 (015 T003 `sync_status_provider` interface) | S14 sync row and 016 share the interface | one small file, finished in P1 |
| 5 | Aria P3 (017 S15 screens) | Amirhossein P1 (015 T009 S15 link row) | route entry into `/privacy` | tiny; Aria can stub the route until it merges |
| 6 | Amirhossein P3 (012 T011 budget alert wiring) | Aria P2 (008 T013 manual entry S06) | the evaluator hooks into manual entry | scheduled after Aria's item; if late, wire ingestion first |
| 7 | Mahziar P3 (N-32 tag `v0.4.0`) | Mohammad Yavari P2 (002 T043/T044 publish and release-please) | the tag triggers that pipeline | one period of slack |
| 8 | Sadra P3 (019 T017 mobile flavors) | Mahziar P2 (N-31 domain and staging URL) | base URL values | flavors use placeholders until the URL exists |
| 9 | Mahziar P2 (019 T004, N-31) | **the project owner**: VPS access, domain, DNS | human inputs, not a teammate | start the chart work first; these two items are last in the period |
| 10 | Mohammad Yavari P3 (005 T048 real Ferz staging check) | **the project owner**: Ferz account | external account | drop if not available; it is not on the critical path |

**Not scheduled, blocked outside the team:** TD-003 (Nobitex unit check needs Iran egress), 023 voice quick entry Dart sheet, smartwatch work (P3 in the roadmap).

## 6. Sadra: Backend (+ light frontend, light devops)

### Period 1: Wed 16 – Fri 18 Dec (3 days) · 19.4 h planned of 18 h

| Task | What | h | Depends on / needed by |
|---|---|--:|---|
| 001/T013 | Write testdata/pii-redaction-vectors.json: ≥ 25 {input, expected} cases covering 16-digit Luhn-valid card numbers with… | 1.5 | Roham P2 (001 T082, 007 T006) reads this file |
| 002/T002 | Add root .dockerignore excluding .git, **/.env, **/node_modules, **/.venv, **/__pycache__, **/.dart_tool, **/build, .t… | 0.9 |  |
| 002/T004 | Add deploy/compose/.env.example with the keys in contracts §4, all values dev-only-change-me style placeholders, and c… | 0.9 |  |
| 002/T008 | Write scripts/ci/tests/check-commits_test.sh: accepts feat(core): add money allocation, chore(ci): release 0.2.0, fix(… | 0.9 |  |
| 002/T009 | Implement scripts/ci/check-branch-name.sh (reads $BRANCH_NAME from the environment, never from argv interpolation) and… | 0.9 |  |
| 002/T011 | Write issue forms .github/ISSUE_TEMPLATE/{task.yml,bug.yml,spike.yml} (each with a required domain dropdown front/back… | 0.9 |  |
| 002/T012 | Write .github/CODEOWNERS covering services/core/**, services/ai/**, apps/mobile/**, proto/** + services/core/api/** (b… | 0.9 |  |
| 002/T015 | Write docs/security/dependency-review.md: scanners and triggers (research R11 table), severity policy, triage steps, s… | 0.9 |  |
| 006/T003 | Write testdata/scrubber-vectors.json (≥ 40 synthetic cases: cards with separators, Luhn-invalid look-alikes kept, IBAN… | 1.5 | Roham P2 (007 T006) reads this file |
| 006/T023 | Write tests against testdata/scrubber-vectors.json + pii-redaction-vectors.json, then implement lib/ingestion/privacy/… | 1.8 |  |
| 007/T017 | Write tests against testdata/scrubber-vectors.json, then implement internal/infrastructure/scrub/scrubber.go (parity w… | 1.8 |  |
| 008/T002 | Write testdata/money-allocate-vectors.json (≥ 20 cases: odd totals, many parts, zero ratios, ties to earlier rows) and… | 1.5 |  |
| N-01 | TD-008 core half: make the classify gRPC timeout configurable (`CLASSIFY_TIMEOUT`, default 8 s) so LLM failover can fire; add a test that a 4 s AI answer succeeds and a timeout falls back | 2.0 | none (AI half is Roham N-20; both numbers are fixed here: AI level 6 s, core 8 s) |
| N-02 | TD-001: mount the shared JWT middleware on `/v1/crypto/*`, remove `CryptoController.checkAuth`, key the limiter by the verified `device_id` claim | 3.0 | none |

### Period 2: Sat 19 – Tue 22 Dec (4 days) · 22.4 h planned of 24 h

| Task | What | h | Depends on / needed by |
|---|---|--:|---|
| 001/T053 | Write scripts/tests/check-generated_test.sh: run make generate twice and assert git status --porcelain lists no change… | 1.3 |  |
| 001/T055 | Write proto/buf.gen.yaml (v2) with **local** plugins only: protoc-gen-go and protoc-gen-go-grpc invoked via go tool fr… | 0.9 |  |
| 001/T059 | Wire make generate (buf generate → go tool wire ./... → Dart client → dart run build_runner build --delete-conflicting… | 1.3 |  |
| 001/T087 | Implement services/core/internal/infrastructure/grpc/{client.go,interceptors.go}: a DiagnosticsService + health client… *(verify and tick)* | 0.2 |  |
| 001/T092 | Complete make verify (format-check lint check-generated test) so it runs every story's checks, and make make test skip… | 0.9 |  |
| 007/T021 | Write tests, then implement usecase/classify/jobs.go + controller for POST /v1/classify/jobs (Redis job record + outbo… | 2.5 |  |
| 007/T023 | Write tests/integration/classify/async_job_test.go end to end (core-api → outbox → RabbitMQ → stub ai consumer → compl… | 1.3 |  |
| N-03 | Android hardening: `allowBackup=false` + `FLAG_SECURE` on S02/S05/S15 + remove cleartext lab hosts from `network_security_config` for release flavor | 2.0 | none |
| N-04 | TD-002: Redis-backed crypto cache (5 min fresh / 24 h stale) and Redis device rate limiter, replacing the in-memory maps | 5.0 | none (Redis client already wired by the OTP store) |
| N-05 | Register the missing `core-worker` consumers in `cmd/worker/main.go`: `template.proposed`, `dictionary.updated` (cache invalidation), `classify.job.completed` | 3.0 | none |
| N-06 | TD-004: Redis `SET NX` idempotency in-flight lock (`Acquire`/`Complete`) for classify, feedback, jobs | 4.0 | none |

### Period 3: Wed 23 – Fri 25 Dec (3 days) · 20.2 h planned of 18 h

| Task | What | h | Depends on / needed by |
|---|---|--:|---|
| 002/T047 | Write .github/workflows/nightly.yml (cron 30 2 * * * + workflow_dispatch, contents: read): (a) make stack-up, then the… | 1.3 |  |
| 002/T049 | Write .github/workflows/labels.yml (workflow_dispatch + push to main touching .github/labels.yml; SHA-pinned EndBug/la… | 1.3 |  |
| 002/T050 | Audit every workflow: confirm every uses: is SHA-pinned with a version comment, no ${{ github.event.* }} appears insid… | 1.3 |  |
| 007/T037 | Write tests, then implement usecase/classify/feedback.go + POST /v1/feedback (validation, idempotency, 50/device/day, … *(verify and tick)* | 0.2 |  |
| 007/T041 | Integration test tests/integration/classify/learning_loop_test.go: 5 contributors vote → dictionary v2 → core cache in… *(verify and tick)* | 0.2 |  |
| 007/T044 | Write tests, then implement usecase/classify/search.go + POST /v1/search/interpret (scrub, 20/device/hour, 5 s deadlin… *(verify and tick)* | 0.2 |  |
| 014/T009 | Add a CI step to the mobile job: run the exporter test that writes sample XLSX/CSV into build/exports/, then soffice -… | 1.3 |  |
| 019/T017 | Add mobile staging/production flavors with API base URLs (flavors.dart, Gradle product flavors) and CI build of both (… | 0.9 | uses the staging URL from Mahziar N-31 (placeholder until then) |
| 019/T022 | Write bats tests with a local Postgres container, then implement backup-postgres.sh (per-schema pg_dump -Fc, --exclude… | 2.5 |  |
| 019/T023 | Implement restore-postgres.sh (decrypt, pg_restore --clean --if-exists, confirmation prompt for non-scratch targets) a… | 0.9 |  |
| N-07 | TD-005: `next_retry_at` + exponential backoff on `core.outbox_events` (migration 000014) and relay filter | 4.0 | none |
| N-08 | Certificate pinning (primary + backup pin) in the Dio client, behind a build flag so the lab HTTP demo keeps working | 3.0 | none |
| N-09 | Go coverage >= 75 % report, `govulncheck`, and fix the gaps in `usecase/classify` and `infrastructure/outbox` | 3.0 | none |

## 7. Mohammad Yavari: Backend (+ light frontend, light devops)

### Period 1: Wed 16 – Fri 18 Dec (3 days) · 16.8 h planned of 18 h

| Task | What | h | Depends on / needed by |
|---|---|--:|---|
| 005/T003 | Add Go dependencies (golang-jwt/jwt/v5, altcha-lib-go, redis/go-redis/v9, go-redis/redis_rate/v10) and internal/infras… *(verify and tick)* | 0.2 |  |
| 005/T005 | Write tests, then implement internal/infrastructure/tokens/jwt/issuer.go (EdDSA, claims per FR-031, kid, accepts the p… *(verify and tick)* | 0.2 |  |
| 005/T006 | Write tests (miniredis + real Redis integration), then implement internal/infrastructure/tokens/refresh_redis/store.go… *(verify and tick)* | 0.2 |  |
| 005/T008 | Write tests, then implement internal/presentation/middleware/{auth.go,require_role.go}: bearer parsing, signature/exp/… *(verify and tick)* | 0.2 |  |
| 005/T011 | Write internal/usecase/auth/register_device_test.go (valid signature → device + guest pair; reused nonce → nonce-inval… *(verify and tick)* | 0.2 |  |
| 005/T012 | Write internal/usecase/auth/send_otp_test.go (missing/reused/invalid CAPTCHA → 422; limits per FR-051 → 429 with retry… *(verify and tick)* | 0.2 |  |
| 005/T013 | Write internal/usecase/auth/verify_otp_test.go (correct code → user created + DEK + device linked + audit in one UoW; … *(verify and tick)* | 0.2 |  |
| 005/T014 | Write tests/integration/auth/flow_test.go (testcontainers Postgres + Redis, fake provider, httptest Ferz for the adapt… *(verify and tick)* | 0.2 |  |
| 005/T015 | Write tests/integration/auth/privacy_scan_test.go: after the flow test, scan captured logs, core.* tables, audit meta,… *(verify and tick)* | 0.2 |  |
| 005/T019 | Implement use cases internal/usecase/auth/{register_device.go,send_otp.go,verify_otp.go,refresh.go,logout.go,me.go} so… *(verify and tick)* | 0.2 |  |
| 005/T020 | Implement controllers internal/presentation/controllers/v1/{devices_controller.go,auth_controller.go,me_controller.go}… *(verify and tick)* | 0.2 |  |
| 005/T022 | Wire everything in wire/sets.go (provider selection by OTP_PROVIDER), regenerate wire_gen.go, and add the Swagger "Aut… *(verify and tick)* | 0.2 |  |
| 018/T032 | Implement the consent toggle (skeleton_upload_consent, default off) under the c07 row with golden test | 1.3 |  |
| 018/T033 | Write tests (no uploads without consent; ≤ 20/day; dedupe; parse stats only with c07 consent; outbound log entries fie… | 2.5 |  |
| N-10 | Skeleton pipeline, core side: construct `TelemetryService` + `CatalogTelemetryController` in Wire, enable `/v1/catalog/skeletons` and `/parse-stats`, move the per-device daily quota from memory to Redis, implement the core to AI `SubmitSkeletons` gRPC forwarder against the sealed proto (bufconn fake in tests) | 6.0 | built against a fake AI first; real smoke is N-14 |
| N-11 | Skeleton pipeline, device side: detect a bank-like SMS from an unknown sender (fallback-parser keyword + amount test, OTP/promo ignore list), store it as a skeleton candidate, hand it to `SkeletonBuilder` and the consent-gated uploader (018 T032/T033) | 4.0 | none |

### Period 2: Sat 19 – Tue 22 Dec (4 days) · 24.2 h planned of 24 h

| Task | What | h | Depends on / needed by |
|---|---|--:|---|
| 001/T002 | Add .editorconfig at repo root: LF, final newline, UTF-8; 2-space indent for *.{yaml,yml,json,dart,md}, tabs for *.go … | 0.9 |  |
| 001/T003 | Extend .gitignore for Go (/services/core/bin/), Python (.venv/, __pycache__/, .mypy_cache/, .ruff_cache/), Flutter (.d… | 0.9 |  |
| 001/T004 | Add .tool-versions pinning go 1.24+ (minimum), python 3.12, flutter stable (exact version), buf 1.75.0, golangci-lint … | 0.9 |  |
| 001/T015 | Write the POSIX sh test scripts/tests/check-toolchain_test.sh (fake tools on a temp PATH) asserting: all tools present… | 0.9 |  |
| 001/T016 | Implement scripts/check-toolchain.sh reading .tool-versions and comparing go version, python3.12 --version (or uv pyth… | 0.9 |  |
| 001/T018 | Add .tools/ download logic to make setup for the pinned openapi-generator-cli 7.x jar with a SHA-256 check and an OPEN… | 0.9 |  |
| 001/T019 | Add .pre-commit-config.yaml with pinned revs: trailing-whitespace, end-of-file-fixer, check-yaml, gofmt/goimports (loc… | 0.9 |  |
| 002/T040 | Implement scripts/ci/image-size-gate.sh <image-ref> <max-mb> (sums compressed layer sizes from the manifest; prints a … | 0.9 |  |
| 002/T041 | Write .github/workflows/publish.yml: triggers push to main and tags v*.*.*; top-level contents: read; job images (matr… | 1.3 |  |
| 002/T043 | Add job apk-release to publish.yml (main only): build the release APK via deploy/docker/mobile-build.Dockerfile (BUILD… | 1.3 | Mahziar P3 (N-32 tag v0.4.0) needs release-please |
| 002/T044 | Add release-please: .github/workflows/release.yml (SHA-pinned googleapis/release-please-action, contents: write, pull-… | 1.3 | Mahziar P3 (N-32 tag v0.4.0) needs release-please |
| 006/T002 | Implement scripts/catalog/scrub_check.py per FR-040 (Luhn 16-digit, IR+24, Iranian mobiles, names not in catalog/templ… | 0.9 |  |
| 006/T006 | Write tests, then implement internal/infrastructure/catalog/signer.go (JCS canonicalization, Ed25519 sign/verify, key_… | 1.8 |  |
| 006/T007 | Add a catalog CI job (runs when catalog/** changes): api catalog validate, scrub-check, and the Dart fixture parity te… | 2.5 |  |
| 010/T001 | Add ETHERSCAN_API_KEY_FILE, TRONGRID_API_KEY_FILE, provider base URLs, CRYPTO_PROVIDERS=fake/real, and CRYPTO_RATE_* t… | 0.9 |  |
| N-12 | TD-006: `jalali_date`, `time_hm`, `merchant_clean` normalizers in Go `catalog/fixtures.go` with parity tests against the Dart engine | 4.0 | none |
| N-13 | Admin API contract pass: contract tests for `/admin/v1/{proposals,quality,template-drafts,bundles:publish}` against `openapi.yaml`, so the admin web (Amin) can build on a proven surface | 3.0 | none |

### Period 3: Wed 23 – Fri 25 Dec (3 days) · 17.6 h planned of 18 h

| Task | What | h | Depends on / needed by |
|---|---|--:|---|
| 002/T020 | Add job governance to ci.yml: passes github.head_ref and the base SHA through env: into scripts/ci/check-branch-name.s… | 1.3 |  |
| 002/T021 | Add job contracts to ci.yml: mise toolchain → make proto-lint, OpenAPI validation, make contracts-breaking, make check… | 1.3 |  |
| 002/T023 | Add job ai to ci.yml (if ai): mise → make ai-format-check ai-lint ai-test ai-coverage; upload htmlcov/ and coverage.xm… | 1.3 |  |
| 002/T024 | Add job mobile to ci.yml (if mobile): mise (Flutter + Java) with pub and Gradle caches → make mobile-format-check mobi… | 1.3 |  |
| 002/T025 | Add Codecov upload steps to backend, ai, and mobile, guarded by if: env.CODECOV_TOKEN != '' with the token mapped from… | 0.9 |  |
| 002/T028 | Add jobs workflow-lint (actionlint + zizmor --min-severity medium .github/workflows, both pinned) and ai-eval (no-op s… | 1.3 |  |
| 002/T029 | Add job ci-ok to ci.yml: needs every job above, if: always(), fails when any needed job's result is failure or cancell… | 1.3 |  |
| 005/T048 | Staging check with the real Ferz account (SMS and Bale): record delivery time for SC-002 and confirm the error-code ma… | 0.3 |  |
| 013/T027 | Add the spaces scenario (GET /v1/spaces/{id} with 2,000 expenses) to the 020 k6 suite seed script scripts/perf/seed_sp… | 1.3 |  |
| 016/T027 | Add push (500 records) and summary scenarios + seed script scripts/perf/seed_replica.sql to the 020 k6 suite (syntheti… | 1.3 |  |
| N-14 | Integration smoke: device skeleton to core to AI to `template.proposed` to admin proposal list, on the compose stack | 2.0 | needs Roham N-21 (P1) |
| N-15 | Server-side sync/space E2E tests (two devices push/pull, restore after delete) against the compose stack | 4.0 | none |

## 8. Aria: Frontend

### Period 1: Wed 16 – Fri 18 Dec (3 days) · 17.4 h planned of 18 h

| Task | What | h | Depends on / needed by |
|---|---|--:|---|
| 003/T011 | Write apps/mobile/test/data/local/transaction_repository_test.dart: insertCaptured with the same fingerprint twice → o… *(verify and tick)* | 0.2 |  |
| 003/T012 | Write apps/mobile/test/data/local/split_repository_test.dart: Σ splits ≠ parent → throws and leaves existing splits un… *(verify and tick)* | 0.2 |  |
| 003/T013 | Write apps/mobile/test/data/local/account_repository_test.dart: upsertDiscovered with the same (bank, kind, last4) → o… *(verify and tick)* | 0.2 |  |
| 003/T014 | Write apps/mobile/test/data/local/raw_message_repository_test.dart: the same (sender, body, received_at) twice → one r… *(verify and tick)* | 0.2 |  |
| 003/T015 | Write apps/mobile/test/data/local/crypto_repository_test.dart (duplicate address per chain+network rejected; replaceAs… *(verify and tick)* | 0.2 |  |
| 003/T016 | Write apps/mobile/test/data/local/migration_test.dart using drift's generated schema verifier against apps/mobile/drif… *(verify and tick)* | 0.2 |  |
| 003/T018 | Implement onCreate in apps/mobile/lib/data/local/app_database.dart: create all, then seed taxonomy_versions + taxonomy… *(verify and tick)* | 0.2 |  |
| 003/T019 | Implement TransactionRepository, SplitRepository, AccountRepository in apps/mobile/lib/data/local/repositories/ per co… *(verify and tick)* | 0.2 |  |
| 003/T021 | Implement apps/mobile/lib/data/local/maintenance.dart, a daily workmanager job (unique name local-maintenance) calling… *(verify and tick)* | 0.2 |  |
| 003/T022 | Run dart run drift_dev schema dump to create apps/mobile/drift_schemas/drift_schema_v1.json and generated verifier hel… *(verify and tick)* | 0.2 |  |
| 003/T023 | Add scripts/check-table-access.sh (wired into make mobile-lint) failing if any file outside apps/mobile/lib/data/local… *(verify and tick)* | 0.2 |  |
| 004/T009 | Implement apps/mobile/lib/core/format/{digits.dart,money.dart,jalali.dart,crypto_quantity.dart} per contracts §2 (sham… *(verify and tick)* | 0.2 |  |
| 004/T012 | Write tests + goldens, then implement lib/ui/receipt/text/{amount_text.dart,jalali_date_text.dart,leader_row.dart} (Am… *(verify and tick)* | 0.2 |  |
| 004/T013 | Tests + goldens, then lib/ui/receipt/surface/{receipt_slip.dart,desk_background.dart,section_header.dart,receipt_divid… *(verify and tick)* | 0.2 |  |
| 004/T022 | Implement lib/ui/receipt/util/{ltr_island.dart,modal_pages.dart} (bidi isolation helper; ModalBottomSheetPage<T> and D… *(verify and tick)* | 0.2 |  |
| 004/T023 | Tests + goldens, then lib/ui/receipt/container/{receipt_sheet.dart,confirm_dialog.dart,receipt_top_bar.dart} (ReceiptS… *(verify and tick)* | 0.2 |  |
| 004/T024 | Write lib/ui/receipt/receipt.dart barrel export and extend scripts/check-design-tokens.sh to scan lib/ui/ and lib/feat… *(verify and tick)* | 0.2 |  |
| 004/T030 | Implement lib/features/budget/budget_placeholder_page.dart exactly per approved c05_budget_placeholder (blocked by T00… *(verify and tick)* | 0.2 |  |
| 008/T004 | Write test/data/local/ledger_queries_test.dart with a 40-case filter matrix (range presets, directions, multi-account,… | 1.8 |  |
| 008/T005 | Write tests, then implement lib/data/local/fts.dart: FTS5 ledger_fts creation in a drift migration step (schema v2 + m… | 2.5 |  |
| 008/T006 | Write tests, then implement lib/data/local/balances.dart + computedBalanceProvider(accountId) (initial + credits − deb… | 1.8 |  |
| 008/T007 | Write widget + golden tests against s04_ledger_history.png (populated, loading skeleton, empty, empty-search), then im… | 2.5 |  |
| 009/T004 | Write a 15-case balance test matrix (reported only, computed only, both, archived, negative deposit, cash) for account… | 0.9 |  |
| 009/T005 | Write widget + golden tests against s07_accounts_cards.png (populated, hidden balances, empty c03, archived section co… | 2.5 |  |
| 009/T006 | Write tests for the M09 controller: normalization of Persian/Latin digits and separators, Luhn states, BIN detection a… | 0.9 |  |

### Period 2: Sat 19 – Tue 22 Dec (4 days) · 22.1 h planned of 24 h

| Task | What | h | Depends on / needed by |
|---|---|--:|---|
| 001/T058 | Generate and commit the Dart client with openapi-generator dart-dio from services/core/api/openapi.yaml into apps/mobi… *(verify and tick)* | 0.2 |  |
| 001/T066 | Write apps/mobile/test/core/money/money_format_test.dart that loads testdata/money-format-vectors.json (read via the r… *(verify and tick)* | 0.2 |  |
| 001/T067 | Write apps/mobile/test/core/theme/receipt_tokens_test.dart asserting every color in docs/design-system/DESIGN.md "Colo… *(verify and tick)* | 0.2 |  |
| 001/T068 | Write apps/mobile/test/data/local/vault_test.dart with a fake secure store and an in-memory key check covering the dat… *(verify and tick)* | 0.2 |  |
| 001/T069 | Write apps/mobile/test/core/config/app_config_test.dart: CORE_API_BASE_URL defaults to http://10.0.2.2:8080/api, and n… *(verify and tick)* | 0.2 |  |
| 001/T072 | Write ADR docs/architecture/adr/0015-flutter-riverpod-go-router.md from docs/architecture/adr/template.md (context: ar… *(verify and tick)* | 0.2 |  |
| 001/T076 | Set up l10n: apps/mobile/l10n.yaml, apps/mobile/lib/core/l10n/app_fa.arb (template) and app_en.arb, flutter_localizati… *(verify and tick)* | 0.2 |  |
| 001/T078 | Implement apps/mobile/lib/app.dart, main.dart, and lib/core/router/app_router.dart with ProviderScope, MaterialApp.rou… *(verify and tick)* | 0.2 |  |
| 001/T079 | Implement apps/mobile/lib/data/local/{vault.dart,app_database.dart}: flutter_secure_storage key store (Android Keystor… *(verify and tick)* | 0.2 |  |
| 001/T080 | Implement the capture stub: apps/mobile/android/app/src/main/kotlin/ir/smartfinance/capture/CapturePlugin.kt registeri… *(verify and tick)* | 0.2 |  |
| 001/T090 | Write apps/mobile/test/core/observability/crash_reporting_test.dart and implement apps/mobile/lib/core/observability/c… *(verify and tick)* | 0.2 |  |
| 008/T009 | Add a perf test integration_test/ledger_perf_test.dart (2,000 seeded rows via scripts/dev/seed_ledger.dart): first pag… | 0.9 |  |
| 008/T011 | Write tests, then implement lib/features/transaction/split_draft.dart (int-only remainder, validity rules, equal split… | 1.8 |  |
| 008/T012 | Write widget + golden tests against s05_transaction_detail_split.png (single-category, split balanced, split unbalance… | 2.5 |  |
| 008/T013 | Write widget + golden tests against s06_manual_entry.png (clean, filled, validation error, transfer mode), then implem… | 2.5 |  |
| 008/T015 | Write tests, then implement lib/features/ledger/ledger_search.dart (local FTS search box behavior, 250 ms debounce, To… | 2.5 |  |
| 008/T016 | Write tests (fake API: success, 429, 503, offline; asserts the request body contains only query/locale/today_jalali/ta… | 1.8 |  |
| 008/T017 | Implement the smart-search UI state on S04 per c08(a): «جستجوی هوشمند» action, interpretation chips (removable), fallb… | 1.3 |  |
| 008/T022 | Run the token guard and a static float-money check over lib/features/{ledger,transaction,manual_entry,accounts}/ (FR-0… | 0.9 |  |
| 009/T007 | Write widget + golden tests against the re-approved m09_add_card_modal.png, then implement account_edit_sheet.dart (li… | 2.5 |  |
| 009/T009 | Write tests, then implement cash wallet create (kind cash, alias, initial balance ≥ 0) and cash_adjust.dart «تنظیم موج… | 1.8 |  |
| 009/T010 | Write tests, then add archive (accounts with transactions) and soft delete (without) actions to S07's overflow, with t… | 0.9 |  |

### Period 3: Wed 23 – Fri 25 Dec (3 days) · 18.4 h planned of 18 h

| Task | What | h | Depends on / needed by |
|---|---|--:|---|
| 009/T008 | Write test/features/accounts/pan_leak_test.dart: after adding cards with synthetic numbers, scan the DB file contents … | 0.9 |  |
| 017/T013 | Write widget + golden tests against the re-approved s15_privacy_audit_shredding.png, then implement privacy_page.dart … | 2.5 |  |
| 017/T014 | Write tests (latest raw message used; synthetic fallback labelled; typed text debounced; network guard → 0 calls; text… | 1.8 |  |
| 017/T015 | Write tests, then implement storage_facts.dart (cipher version, hardware-backed key via the Kotlin channel, counts, DB… | 2.5 |  |
| 017/T016 | Add isInsideSecureHardware and deleteKey methods to the existing Kotlin Keystore channel with instrumented tests | 1.3 |  |
| 017/T017 | Write widget + golden tests, then implement outbound_log_page.dart (/privacy/outbound); scan test over the E2E run → 0… | 2.5 |  |
| 017/T018 | Write tests (exact normalized phrase «حذف کامل» enables the button), then implement shred_dialog.dart and the c24 prog… | 1.8 |  |
| 017/T019 | Write tests with fakes (signed-in: DELETE /v1/me then wipe; guest: DELETE /v1/devices/me; network down → wipe + pendin… | 1.8 |  |
| 017/T020 | Android instrumented test: after shred, DB file/WAL/SHM, Keystore alias, secure storage (except marker), WorkManager j… | 1.3 |  |
| N-41 | `/speckit-converge` on 003, 004, 008, 009, 017 and tick `tasks.md` with real status | 2.0 | none |

*Stretch if ahead (6.5 h):* 001/T070 Write apps/mobile/integration_test/vault_smoke_test.dart for an Androi; 008/T014 Patrol E2E integration_test/manual_entry_test.dart: offline expense, i; 008/T018 Patrol E2E integration_test/nl_search_test.dart against the running st; 009/T011 Patrol E2E integration_test/accounts_test.dart: add card → appears in ; 017/T021 Patrol E2E integration_test/privacy_test.dart: S14 → S15 → scrubber → 

## 9. Amirhossein: Frontend

### Period 1: Wed 16 – Fri 18 Dec (3 days) · 14.5 h planned of 18 h

| Task | What | h | Depends on / needed by |
|---|---|--:|---|
| 005/T025 | Write test/features/onboarding/no_network_test.dart: with an HTTP client that throws on any call, completing onboardin… *(verify and tick)* | 0.2 |  |
| 005/T029 | Implement the permission-denied state on S01 per c06(b) with golden tests *(verify and tick)* | 0.2 |  |
| 005/T033 | Write widget + golden tests for LoginPage (S16): channel toggle, disabled send on invalid phone, countdown 60 → 0 enab… *(verify and tick)* | 0.2 |  |
| 005/T035 | Implement lib/features/auth/{phone_normalizer.dart,altcha_solver.dart,auth_controller.dart,login_page.dart} matching S… *(verify and tick)* | 0.2 |  |
| 005/T036 | Implement S16 error states per c06(c): wrong code with remaining tries, expired with resend, rate-limited with wait ti… *(verify and tick)* | 0.2 |  |
| 005/T037 | Add a debug-menu entry (debug/staging builds) for "sign in" and "logout" until S14 exists; logout calls /v1/auth/logou… *(verify and tick)* | 0.2 |  |
| 005/T041 | Implement lib/features/lock/pin_setup_page.dart per c06(a) (set + confirm + mismatch) *(verify and tick)* | 0.2 |  |
| 015/T003 | Write tests, then add core/sync/sync_status_provider.dart (interface + unavailable stub) and hide_balances_on_start st… | 1.8 | Mohammad Amin P3 (016 sync UI) implements this interface |
| 015/T004 | Write widget + golden tests against the re-approved s14_settings_security.png (guest, signed-in, sync available), then… | 2.5 |  |
| 015/T005 | Write tests, then implement timeout_sheet.dart (FR-003) | 1.8 |  |
| 015/T006 | Write tests, then implement change_pin_flow.dart (current PIN or strong biometric → c06 set/confirm → success snackbar… | 1.8 |  |
| 015/T007 | Write tests (immediate currency switch on S02/S07/S10/S13; auto-hide cold start), then wire the segmented control and … | 1.8 |  |
| 015/T008 | Write tests, then implement account_block.dart (guest → S16; signed-in masked phone; sync row only when available) and… | 1.8 |  |
| 015/T009 | Implement the S15 link row (/privacy, 017) and version footer via package_info_plus with a test (FR-030) | 0.3 | Aria P3 (017 S15 screens) hangs off this link row |
| 015/T011 | Persistence round-trip test for every S14 control across a simulated restart (SC-002) | 0.9 |  |

### Period 2: Sat 19 – Tue 22 Dec (4 days) · 21.7 h planned of 24 h

| Task | What | h | Depends on / needed by |
|---|---|--:|---|
| 011/T001 | Write test/features/dashboard/fixtures/dashboard_expected.json + a 20-case matrix test, then implement net_worth_provi… | 1.8 |  |
| 011/T003 | Write widget + golden tests against s02_dashboard.png (populated, hidden balances, stale crypto, Toman mode), then imp… | 2.5 |  |
| 011/T004 | Wire ReceiptTopBar: lock button → 005 (/lock when enabled, PIN setup when not), «ریال / تومان» toggle → currencyModePr… | 1.3 |  |
| 012/T004 | Write a 20-case fixture matrix (splits across two budgets, child category, transfer, soft-deleted, needs_review, incom… | 1.8 |  |
| 012/T006 | Write tests for budget_controller.dart (budgetMonthProvider(periodYm): totals over budgeted categories only, rows sort… | 1.8 |  |
| 012/T007 | Write widget + golden tests against s10_budget_limits.png (populated, over-budget banner, warning, stable, «ثابت ماهیا… | 2.5 |  |
| 012/T008 | Performance test: 2,000 synthetic transactions in the month → S10 first frame < 300 ms on the reference emulator; reco… | 0.9 |  |
| 012/T009 | Write tests (effective-from row on change, history preserved, subtree conflict blocked, limit ≤ 0 rejected), then impl… | 1.8 |  |
| 012/T010 | Write a property test (200 randomized ingest/edit/re-classify/restart events → each (budget, period, threshold) alerts… | 1.8 |  |
| 012/T012 | Write tests with a fake plugin, then implement core/notifications/local_notifier.dart (budget_alerts channel, foregrou… | 1.8 |  |
| 012/T013 | Add ARB keys and the M05 renderer case for budget_threshold (80% and 100% copy per the approved M05 card, «مشاهده بودج… | 0.3 |  |
| 012/T015 | Write widget + golden tests, then implement recurring_slip.dart on S10 with confirm/dismiss and the «ثابت ماهیانه» sta… | 2.5 |  |
| 012/T017 | Network guard test: run the budget suite with a fake HTTP client that fails on any call; 0 requests (FR-041) | 0.9 |  |

### Period 3: Wed 23 – Fri 25 Dec (3 days) · 20.2 h planned of 18 h

| Task | What | h | Depends on / needed by |
|---|---|--:|---|
| 012/T011 | Wire BudgetAlertEvaluator.onLedgerWrite into the 006 ingestion batch, 008 manual entry/edit/delete, and 007 re-classif… | 1.3 | wires into 008 manual entry that Aria builds in P2 (008 T013) |
| 014/T002 | Write tests, then extract 011's spend predicate into a shared drift fragment spendWhere() and switch S02 (011) to it w… | 2.5 |  |
| 014/T005 | Write a 16-case matrix (4 periods × 4 fixtures incl. splits, transfers, deletes, zero income), then implement analytic… | 1.8 |  |
| 014/T006 | Write widget + golden tests against s13_analytics_reports.png (month populated, week, season, year, empty c03, income … | 2.5 |  |
| 014/T007 | Write content tests (sheet names, RTL flag, column order, int cells, ≥ 2^53 → text, Toman display column, escaped form… | 1.8 |  |
| 014/T008 | Write tests (page-1 raster golden, Vazirmatn embedded, no network), then implement pdf_report_exporter.dart (FR-011) | 2.5 |  |
| 014/T010 | Write tests (allow-list only, raw_messages never present, schema_version, integer strings, UTF-8 BOM CSVs, PAN/raw-SMS… | 1.8 |  |
| 014/T011 | Write tests, then implement export_runner.dart (isolate, temp dir, 10-minute and on-start cleanup) and export_sheet.da… | 1.8 |  |
| 014/T012 | Implement the c15 app menu sheet on the S02 top bar with route /reports (and entries for /spaces, /settings, /privacy … | 1.3 |  |
| 014/T014 | Network guard test: whole feature suite with a failing HTTP client → 0 calls (FR-030) | 0.9 |  |
| N-40 | `/speckit-converge` on 005, 011, 012, 014, 015 and tick `tasks.md` with real status | 2.0 | none |

*Stretch if ahead (5.2 h):* 005/T043 Write patrol E2E tests apps/mobile/integration_test/{onboarding_skip_t; 012/T016 Patrol E2E integration_test/budget_test.dart: create 3 budgets → inges; 014/T013 Patrol E2E integration_test/reports_test.dart: open S13 via c15 → swit; 015/T010 Patrol E2E integration_test/settings_test.dart: c15 → S14 → timeout 30

## 10. Mohammad Amin: Frontend

### Verification follow-up for 006 and 007

Seven of the 23 verification tasks passed. The [offline ingestion tests](../../apps/mobile/test/ingestion/offline_ingestion_test.dart), [category search tests](../../apps/mobile/test/features/category_picker/category_search_test.dart) and [feedback consent test](../../apps/mobile/test/features/review/feedback_consent_test.dart) cover those completions. The remaining 16 tasks need the following work.

| Tasks | Remaining work |
|---|---|
| 006/T010, T011 | Complete the signed bundle rejection and fallback-only tests. Handle a missing valid baseline and refresh the native allow-list when a downloaded bundle activates. |
| 006/T027 | Exercise the inbox bridge under failure, including rollback, the five-retry limit and acknowledgment after commit. |
| 006/T033, T034 | Verify the debug notification sender override and exercise notification-only and matching-SMS cases on Android. |
| 006/T038 | Produce backfill summaries, coalesced review alerts and salary notifications from ingestion. The dashboard already renders notification types. |
| 007/T026, T029 | Replace the seed-only dictionary lookup with stored snapshot confidence and implement daily ETag updates and tombstones. |
| 007/T027, T028 | Test protection of manual classifications, remote thresholds and same-key updates. Finish bulk jobs, polling and scheduled retries. |
| 007/T032 | Verify the M01 selection result, user categories and synonym data in the sheet with widget and golden tests. |
| 007/T033 | Exclude person-to-person transfers from learned rules and cover undo of category changes and related rows. |
| 007/T034, T035 | Complete reason lines, alternative choices and the split route. Verify banner totals, review actions and visual states. |
| 007/T036, T051 | Run the device triage flow, collect teammate timings and record the six quickstart checks in the measurement section. |

### Period 1: Wed 16 – Fri 18 Dec (3 days) · 17.9 h planned of 18 h

| Task | What | h | Depends on / needed by |
|---|---|--:|---|
| 010/T005 | **Done** ([PR #982](https://github.com/EyeCatchinglyStrong/SmartFinance/pull/982)) · Write tests against the same vectors, then implement lib/features/crypto/address_validator.dart (+ BIP-21 parsing) and… | 1.8 |  |
| 010/T012 | **Done** ([PR #1008](https://github.com/EyeCatchinglyStrong/SmartFinance/pull/1008)) · S09 wallet address entry and goldens | 2.5 | V2 design merged in PR #1018. |
| 010/T014 | **Done** ([PR #1007](https://github.com/EyeCatchinglyStrong/SmartFinance/pull/1007)) · Crypto refresh policy and dashboard totals | 2.5 |  |
| 010/T015 | **Done** ([PR #1009](https://github.com/EyeCatchinglyStrong/SmartFinance/pull/1009)) · S08 V2 portfolio and goldens | 2.5 |  |
| 018/T025 | **Done** ([PR #984](https://github.com/EyeCatchinglyStrong/SmartFinance/pull/984)) · Scaffold apps/admin_web (Flutter Web, RTL fa, bundled fonts, Receipt desktop theme from 004 tokens, go_router, Riverpo… | 2.5 | Mahziar P3 (018 T034/T035) builds the admin-web image from this scaffold. V2 design merged in PR #1018. |
| 018/T026 | **Done** ([PR #984](https://github.com/EyeCatchinglyStrong/SmartFinance/pull/984)) · Write widget + golden tests against a02_parser_studio.png, then implement the A02 template list, header (bundle versio… | 2.5 | V2 design merged in PR #1018. |
| 018/T027 | **Done** ([PR #984](https://github.com/EyeCatchinglyStrong/SmartFinance/pull/984)) · Write tests, then implement the draft editor (YAML editor with monospace LTR, autosave every 10 s, 409 reload) and tes… | 1.8 | V2 design merged in PR #1018. |
| 018/T028 | **Done** ([PR #984](https://github.com/EyeCatchinglyStrong/SmartFinance/pull/984)) · Write tests, then implement publish confirmation with TOTP step-up and result display | 1.8 | V2 design merged in PR #1018. |

### Period 2: Sat 19 – Tue 22 Dec (4 days) · 23.9 h planned of 24 h

| Task | What | h | Depends on / needed by |
|---|---|--:|---|
| 006/T010 | Write test/core/catalog/bundle_service_test.dart: valid signed bundle v2 → active; bad signature → rejected, v1 kept; … *(verify and tick)* | 0.2 |  |
| 006/T011 | Implement lib/core/catalog/{pinned_keys.dart,bundle_service.dart,taxonomy_service.dart}: check on start when online an… *(verify and tick)* | 0.2 |  |
| 006/T021 | **Done** (verified in Flutter tests) · Write tests, then implement lib/ingestion/parse/{pattern_lint.dart,normalizers.dart,template_engine.dart} per research… *(verify and tick)* | 0.2 |  |
| 006/T022 | **Done** (verified in Flutter tests) · Write tests, then implement lib/ingestion/parse/fallback_parser.dart (keywords برداشت/واریز/خرید/انتقال/…, the largest… *(verify and tick)* | 0.2 |  |
| 006/T024 | **Done** ([PR #998](https://github.com/EyeCatchinglyStrong/SmartFinance/pull/998)) · Write tests against testdata/merchant-key-vectors.json, then implement lib/ingestion/privacy/merchant_key.dart (mk1) (… *(verify and tick)* | 0.2 |  |
| 006/T025 | **Done** (verified in Flutter tests) · Write tests, then implement lib/ingestion/ledger/account_discovery.dart (upsert by bank/kind/last4, bank from template… *(verify and tick)* | 0.2 |  |
| 006/T026 | **Done** (verified in Flutter tests) · Write tests, then implement lib/ingestion/classify/template_hint_classifier.dart (L1: type + category_hint → determini… *(verify and tick)* | 0.2 |  |
| 006/T027 | Write tests with a fake inbox bridge, then implement lib/ingestion/pipeline.dart (drain → insertIfNew → parse/fallback… *(verify and tick)* | 0.2 |  |
| 006/T033 | Implement capture/FinanceNotificationListener.kt (allow-listed packages, title + big text, skip group summaries/ongoin… *(verify and tick)* | 0.2 |  |
| 006/T034 | Add patrol/instrumented test integration_test/notification_dedupe_test.dart using a debug helper app (apps/mobile/tool… *(verify and tick)* | 0.2 |  |
| 006/T038 | Implement coalesced M05 notifications (backfill summary; review_needed at most once per 10 min; salary-type credit → i… *(verify and tick)* | 0.2 |  |
| 006/T039 | **Done** ([PR #1006](https://github.com/EyeCatchinglyStrong/SmartFinance/pull/1006)) · Synthetic SMS seeder and Patrol benchmark | 1.3 | Run the benchmark on an emulator and record SC-005. |
| 006/T043 | **Done** ([PR #981](https://github.com/EyeCatchinglyStrong/SmartFinance/pull/981)) · Document OEM battery-optimization guidance in docs/guidelines/android-background.md and add an inboxStats().lastCaptur… | 0.9 |  |
| 007/T026 | Write tests, then implement lib/classification/cascade_classifier.dart implementing 006's TransactionClassifier: L0 → … *(verify and tick)* | 0.2 |  |
| 007/T027 | Write tests, then implement lib/classification/prediction_applier.dart (FR-003 rules incl. alternatives_json, threshol… *(verify and tick)* | 0.2 |  |
| 007/T028 | Write tests (fake API: 200, level=none, 429, offline), then implement lib/classification/classification_sync.dart: bat… *(verify and tick)* | 0.2 |  |
| 007/T029 | Write tests, then implement lib/classification/dictionary_sync.dart (seed from merchant_dictionary.v1.json asset on fi… *(verify and tick)* | 0.2 |  |
| 007/T030 | **Done** (verified in Flutter tests) · Replace 006's TemplateHintClassifier binding with CascadeClassifier in the ingestion provider graph and add an integra… *(verify and tick)* | 0.2 |  |
| 007/T031 | **Done** (verified in Flutter tests) · Write tests, then implement lib/features/category_picker/category_search.dart (normalization ی/ي ک/ك ZWNJ, label + des… *(verify and tick)* | 0.2 |  |
| 007/T032 | Write widget + golden tests against m01_category_picker_modal.png, then implement category_picker_sheet.dart on Receip… *(verify and tick)* | 0.2 |  |
| 007/T033 | Write tests, then implement lib/classification/corrections.dart: confirm, change (manual + L0 rule learned + relabel n… *(verify and tick)* | 0.2 |  |
| 007/T034 | Write tests, then implement lib/features/review/review_controller.dart (watch needs_review newest first, card view-mod… *(verify and tick)* | 0.2 |  |
| 007/T035 | Write widget + golden tests against s03_review_queue.png, then implement review_queue_page.dart with ReviewCards, swip… *(verify and tick)* | 0.2 |  |
| 007/T036 | Patrol E2E integration_test/review_queue_test.dart: 5 seeded reviews → triage all four ways → empty state; screenshots… *(verify and tick)* | 0.2 |  |
| 007/T040 | **Done** (verified in Flutter tests) · Implement consent-gated feedback sending in corrections.dart (app_settings.cloud_feedback_consent, default off; debug-… *(verify and tick)* | 0.2 |  |
| 013/T016 | **Done** ([PR #1010](https://github.com/EyeCatchinglyStrong/SmartFinance/pull/1010)) · S11 V2 overview, route, goldens, and session cache | 2.5 | The persistent Drift space cache and transaction expense link remain open. |
| 013/T017 | Write tests, then implement create_join_sheet.dart (create, join by code, claim placeholder, 429/expired error copy vi… | 1.8 |  |
| 013/T019 | Write tests, then implement share_to_space_action.dart on S05: description pre-filled from the scrubbed merchant name … | 1.8 |  |
| 013/T020 | Write tests, then implement space_settings_sheet.dart (owner vs member actions, zero-balance guards with server 409 ma… | 1.8 |  |
| 013/T021 | Write widget + golden tests against s12_space_detail_splitter.png, then implement space_detail_page.dart (my balance, … | 2.5 |  |
| 013/T022 | **Done** ([PR #1011](https://github.com/EyeCatchinglyStrong/SmartFinance/pull/1011)) · Localized settlement text and PNG sharing | 1.8 | Wire the share widget into S12 under T021. |
| 018/T029 | **Done** ([PR #984](https://github.com/EyeCatchinglyStrong/SmartFinance/pull/984)) · Write widget + golden tests against a03_metrics_dashboard.png, then implement A03 with window switcher and AI-down sta… | 2.5 | V2 design merged in PR #1018. |
| 018/T030 | **Done** ([PR #984](https://github.com/EyeCatchinglyStrong/SmartFinance/pull/984)) · Playwright smoke apps/admin_web/e2e/smoke.spec.ts against the Compose stack: login (test TOTP) → A02 → draft → test → … | 1.3 | The fixture-based test is merged. The live Compose smoke run is still pending (#691). |

### Period 3: Wed 23 – Fri 25 Dec (3 days) · 18.0 h planned of 18 h

| Task | What | h | Depends on / needed by |
|---|---|--:|---|
| 016/T014 | **Done** ([PR #999](https://github.com/EyeCatchinglyStrong/SmartFinance/pull/999)) · Write migration + trigger tests (insert/update on six tables → sync_changes; no entry while sync_apply_guard is set), … | 2.5 |  |
| 016/T015 | **Done** ([PR #1000](https://github.com/EyeCatchinglyStrong/SmartFinance/pull/1000)) · Write tests (each table fixture → exact field list; raw SMS / crypto address / token markers absent), then implement s… | 1.8 |  |
| 016/T016 | **Done** ([PR #1001](https://github.com/EyeCatchinglyStrong/SmartFinance/pull/1001)) · Write tests with a fake API (push batches of 500, resume after failure at batch 7, stale → pull applies newer, pull pa… | 1.8 |  |
| 016/T017 | **Done** ([PR #1004](https://github.com/EyeCatchinglyStrong/SmartFinance/pull/1004)) · Write tests, then implement sync_scheduler.dart (foreground 30 s debounce, WorkManager 6 h unmetered/charging, start-u… | 2.5 |  |
| 016/T018 | **Done** ([PR #1004](https://github.com/EyeCatchinglyStrong/SmartFinance/pull/1004)) · Write widget + golden tests, then implement consent_sheet.dart and the S14 enable flow (guest → S16 first) | 2.5 |  |
| 016/T019 | **Done** ([PR #1004](https://github.com/EyeCatchinglyStrong/SmartFinance/pull/1004)) · Write tests, then implement restore_sheet.dart after sign-in when has_replica (restore / later; guest data kept and pu… | 1.8 |  |
| 016/T020 | Produce the backup_completed M05 notification on first success and on recovery after errors; renderer + ARB keys with … | 1.3 |  |
| 016/T021 | **Done** ([PR #1004](https://github.com/EyeCatchinglyStrong/SmartFinance/pull/1004)) · Write tests, then implement turn_off_sheet.dart (stop only / stop + DELETE /v1/sync/replica) | 1.8 |  |
| N-42 | **Done** ([PR #998](https://github.com/EyeCatchinglyStrong/SmartFinance/pull/998)) · `/speckit-converge` on 006, 007 front, 013, 016, 018 front and tick `tasks.md` | 2.0 | none |

*Stretch if ahead (6.1 h):* 006/T031 Write the instrumented test android/app/src/androidTest/.../SmsCapture; 006/T040 Add the debug ingestion log page to the 004 gallery (lib/dev/gallery/i; 010/T017 Patrol E2E integration_test/crypto_test.dart with fake providers: add ; 013/T026 Two-device Patrol E2E integration_test/spaces_test.dart against make d; 016/T026 Two-emulator Patrol E2E integration_test/sync_test.dart: enable on A →

## 11. Roham: AI service

### Period 1: Wed 16 – Fri 18 Dec (3 days) · 12.9 h planned of 18 h

| Task | What | h | Depends on / needed by |
|---|---|--:|---|
| 018/T007 | Add AI migration for template_skeletons, skeleton_clusters, template_proposals_ai (owner role sf_ai, retention job reg… | 1.3 |  |
| 018/T018 | Write tests (vectors + hypothesis red-team: only allowed placeholders, no digit runs, lexicon names rejected; metric p… | 1.8 |  |
| 018/T019 | Write tests (dedupe by hash, shape key normalization, distinct-device count, muted clusters ignored), then implement i… | 1.8 |  |
| 018/T020 | Write tests with the deterministic fake LLM (valid YAML parsed; non-RE2 or failing proposals discarded; provenance {le… | 2.5 |  |
| N-20 | TD-008 AI half: `SF_AI_LEVEL_TIMEOUT_S` default 6 s, set in compose, re-run `smartfinance-ai eval` with the LLM and record the LLM share vs the < 10 % target | 1.5 | none |
| N-21 | `KnowledgeAdminService`/`SubmitSkeletons` gRPC servicer on `ai-api` (tests with the fake LLM), so core can forward skeletons | 4.0 | none |

### Period 2: Sat 19 – Tue 22 Dec (4 days) · 14.9 h planned of 24 h

| Task | What | h | Depends on / needed by |
|---|---|--:|---|
| 001/T060 | Write services/ai/tests/test_diagnostics.py with an in-process grpc.aio server: Ping echoes the message, returns servi… *(verify and tick)* | 0.2 |  |
| 001/T061 | Write services/ai/tests/test_health.py: the grpc.health.v1 check returns SERVING; the internal HTTP /healthz → 200 {"s… *(verify and tick)* | 0.2 |  |
| 001/T064 | Implement services/ai/src/smartfinance_ai/servicers/diagnostics.py (DiagnosticsServicer.Ping), and server.py + __main_… *(verify and tick)* | 0.2 |  |
| 001/T065 | Implement services/ai/src/smartfinance_ai/health_http.py: a stdlib http.server on SF_AI_HEALTH_PORT in a daemon thread… *(verify and tick)* | 0.2 |  |
| 001/T082 | Write services/ai/tests/test_redaction.py loading the same testdata/pii-redaction-vectors.json through the structlog p… *(verify and tick)* | 0.2 |  |
| 001/T085 | Write services/ai/tests/test_logging.py: the JSON line has the contracts §2 fields; request_id is bound from gRPC meta… *(verify and tick)* | 0.2 |  |
| 002/T006 | Add services/ai/src/smartfinance_ai/healthcheck.py (python -m smartfinance_ai.healthcheck: GET the internal SF_AI_HEAL… *(verify and tick)* | 0.2 |  |
| 003/T031 | Align the AI service migrations with data-model §4 (FR-040): add 000N_outbox_events.sql (same shape as core.outbox_eve… *(verify and tick)* | 0.2 |  |
| 007/T006 | Write tests (shared testdata/pii-redaction-vectors.json + scrubber-vectors.json + a ≥ 50-string red-team list in servi… | 0.3 |  |
| 007/T025 | Write tests (testcontainers RabbitMQ + Postgres), then **change the existing AI worker (Roham's PR #21) to use a trans… | 0.2 |  |
| 007/T042 | Write tests, then implement search/{jalali_ranges.py,money_phrases.py} (deterministic relative Jalali ranges: امروز، د… | 1.8 |  |
| 007/T043 | Write prompts/search.v1.toml and tests, then implement search/interpreter.py and the KnowledgeService.InterpretLedgerQ… | 1.3 |  |
| 007/T045 | Add make ai-eval-search: run search_golden_v1.jsonl, report category/date/amount accuracy; write docs/ai/semantic-sear… | 0.8 |  |
| 018/T023 | Write tests over seeded prediction/feedback/LLM-call rows (level shares sum to 10000 bp, buckets, calibrated accuracy … | 2.5 |  |
| N-22 | Admin gRPC servicers `ListClusterSamples`, `RejectProposal`, `GetQualityStats` backed by the 018 tables | 4.0 | none |
| N-23 | Follow-ups on his 5 open PRs (#906, #907, #908, #893, #909): address review comments and rebase after the roadmap lands | 2.0 | review by a human (not a person on this plan) |

### Period 3: Wed 23 – Fri 25 Dec (3 days) · 12.0 h planned of 18 h

| Task | What | h | Depends on / needed by |
|---|---|--:|---|
| 001/T095 | Run semgrep --config p/python --config p/secrets services/ai and fix or justify every finding | 0.9 |  |
| 007/T003 | Write catalog/taxonomy/synonyms.fa.yaml (≥ 3 Persian/English synonyms per leaf, e.g. food.cafe: [قهوه, کافی‌شاپ, cafe]… | 0.8 |  |
| 007/T013 | Write tests (in-process grpc.aio + bufconn-style channel), then implement servicers/classifier.py and servicers/knowle… | 0.4 |  |
| 007/T016 | Add pytest-cov gates for cascade/, privacy/, search/, servicers/ ≥ 80% with HTML output in CI artifacts (FR-042, rubri… | 0.5 |  |
| 007/T049 | Write docs/ai/cascade.md: levels, thresholds, calibration method, eval metrics with the latest numbers, privacy gates,… | 0.9 |  |
| 017/T010 | Add an integration test in services/ai that a user.deleted message published by core's outbox relay removes the contri… | 1.3 |  |
| 020/T004 | Fill AI metric gaps on :9091 (classify latency histogram per level, LLM calls/cost counters in integer cents, consumer… | 1.3 |  |
| 020/T016 | Profile the AI service under the T008 k6 suite (py-spy flame graphs, per-level latency from T004 metrics) and optimize… | 0.9 |  |
| N-24 | 022 voice-to-label: T034 real-audio CI round trip, T032 raise the `eval-voice` gate, close v08 (phrase with no amount) | 5.0 | none |

*Stretch if ahead (4.0 h):* N-25 Stretch: 023 voice quick entry, AI/eval side only (spec, relative-date

## 12. Mahziar: DevOps

### Period 1: Wed 16 – Fri 18 Dec (3 days) · 16.5 h planned of 18 h

| Task | What | h | Depends on / needed by |
|---|---|--:|---|
| 002/T036 | Add make stack-up (docker compose … up -d --build --wait --wait-timeout 180), stack-down, stack-reset (down -v), stack… | 0.9 |  |
| 002/T045 | Write measurement-only deploy/docker/core.single-stage.Dockerfile and ai.single-stage.Dockerfile, the make image-size-… | 1.3 |  |
| 005/T002 | Add make dev-secrets (scripts/dev/gen-secrets.sh) generating an Ed25519 JWT key, OTP HMAC key, phone pepper, KEK, and … | 1.3 |  |
| 019/T001 | Add deploy/inventory/production.env.example, .sops.yaml (age recipients placeholders), git-ignore rules for decrypted … | 1.3 |  |
| 019/T005 | Implement setup-edge-nginx.sh + deploy/edge-nginx/smartfinance.conf: webroot ACME, certbot for three hosts, crontab re… | 1.3 |  |
| 019/T007 | Write helm unittest cases (replica counts per env, probes on /live /ready, PDBs, resource limits, file-mounted secrets… | 2.5 |  |
| 019/T008 | Add data-store templates: Postgres (pgvector) StatefulSet + PVC + bootstrap Job (002 bootstrap.sql, owner/runtime role… | 1.3 |  |
| 019/T009 | Add the pre-upgrade migrations Job (core migrate + AI runner, owner roles) and document the expand/contract rule in do… | 1.3 |  |
| 019/T010 | Add ingress-nginx (Helm, NodePort on localhost) and Ingress objects for api. and admin. (with /api/admin/v1 → core-api… | 1.3 |  |
| N-30 | Coverage >= 75 % with HTML reports for Go, Python and Dart as CI artifacts (rubric 3 pts) | 4.0 | none |

### Period 2: Sat 19 – Tue 22 Dec (4 days) · 21.7 h planned of 24 h

| Task | What | h | Depends on / needed by |
|---|---|--:|---|
| 002/T031 | Write deploy/docker/core.Dockerfile (multi-stage per research R7: builder golang:1.24-bookworm@sha256:… with CGO_ENABL… | 1.3 |  |
| 002/T032 | Write deploy/docker/ai.Dockerfile (builder ghcr.io/astral-sh/uv:python3.12-bookworm-slim@sha256:… with uv sync --froze… | 1.3 |  |
| 002/T042 | Write deploy/docker/mobile-build.Dockerfile on ghcr.io/cirruslabs/flutter:<pinned>@sha256:… that runs flutter pub get … | 1.3 |  |
| 002/T046 | Merge a trivial change and tag v0.1.0 (via the release PR); verify quickstart §4 (GHCR tags, attestation verify, SARIF… | 0.3 |  |
| 002/T051 | Run the nightly workflow once manually; commit the first ZAP report to docs/security/zap/2026-MM-DD.md, and fix or jus… | 0.3 |  |
| 002/T052 | Update CLAUDE.md "Commands" with make stack-*, make images, make apk, make contracts-breaking, make ci-governance | 0.3 |  |
| 002/T053 | Run the labels.yml workflow once so labels exist before the Sprint 1 issue export; replace CODEOWNERS placeholders onc… | 1.3 |  |
| 004/T037 | In the 002 mobile CI job, on PRs that change test/**/goldens/**, upload a goldens-diff artifact (alchemist failure ima… | 1.3 |  |
| 007/T002 | After the AI service proto stack (PRs #3+) is on main: move specs/007-classification-cascade/contracts/events.proto.dr… | 0.9 |  |
| 007/T015 | Wire the 002 ai-eval CI job to run make ai-eval (fake LLM) and fail on > 2-point accuracy drop or ECE > 0.08; add a ni… | 1.3 |  |
| 007/T047 | Bake the pinned multilingual-e5-small revision into deploy/docker/ai.Dockerfile (download in the builder stage with HF… | 1.3 |  |
| 019/T004 | Run provisioning on the VPS; commit ufw status verbose, nmap output, versions, and connection instructions to docs/ops… | 1.3 |  |
| 019/T011 | SOPS/age secrets: deploy/helm/secrets/{staging,production}.enc.yaml with placeholders, helm-secrets wiring, file mount… | 1.3 |  |
| 019/T012 | Write deploy/README.md: cluster bootstrap from zero, install order (ingress → observability → data → app), values per … | 1.3 |  |
| 019/T014 | Implement /usr/local/bin/sf-deploy wrapper (installed by provisioning) and the forced-command authorized_keys entry fo… | 1.3 |  |
| 019/T015 | Write .github/workflows/deploy.yml: on main after publish, deploy staging via SSH with --atomic, run smoke tests (scri… | 1.3 |  |
| 019/T016 | Write .github/workflows/rollback.yml (workflow_dispatch env + revision → sf-deploy rollback) and a staging test releas… | 1.3 |  |
| N-31 | Domain + HTTPS (Let's Encrypt) + UFW + secure headers + CORS allow-list on the VPS edge nginx | 3.0 | needs VPS access and domain from the project owner (human input), not from a teammate |

### Period 3: Wed 23 – Fri 25 Dec (3 days) · 13.7 h planned of 18 h

| Task | What | h | Depends on / needed by |
|---|---|--:|---|
| 018/T034 | Add deploy/docker/admin-web.Dockerfile (Flutter web build stage → files copied into the Nginx image layer or a static … | 1.3 |  |
| 018/T035 | CI: admin web job (analyze, test, build web), image publish tag aligned with release-please, and the Playwright smoke … | 1.3 |  |
| 019/T018 | Install kube-prometheus-stack (deploy/observability/kube-prometheus-stack.values.yaml: retention 15 d, PVC, Grafana ad… | 1.3 |  |
| 019/T019 | Provision dashboards as JSON: «Node» (CPU, RAM, disk, network), «API» (RPS, p50/p95/p99, error rate per route), «Async… | 1.3 |  |
| 019/T020 | Write promtool rule tests, then add PrometheusRules (5xx > 2% 5 m, p95 > 500 ms 10 m, DLQ > 0, outbox lag > 60 s, rest… | 2.5 |  |
| 019/T021 | Install Loki (single-binary, filesystem PVC, 14-day retention, compactor) and Grafana Alloy DaemonSet parsing JSON log… | 1.3 |  |
| 019/T024 | Write docs/ops/runbook.md (deploy, rollback, restore, cert renewal failure, node loss with RTO 1 h / RPO 24 h, self-ho… | 0.9 |  |
| 019/T026 | Run the OWASP ZAP baseline (002) against https://api.${DOMAIN} on staging and commit the report | 0.9 |  |
| 021/T011 | Verify Swagger UI at https://api-staging.${DOMAIN}/docs (staging APP_ENV), try-it-out works with a test token, and eve… | 0.9 |  |
| N-32 | Tag `v0.4.0` through release-please and confirm GHCR images and SBOM | 2.0 | Yavari 002 T043/T044 (release-please) merged in P2 |

*Stretch if ahead (3.9 h):* 005/T044 Extend the 002 nightly.yml emulator job: start the stack with APP_ENV=; 006/T041 Write scripts/dev/sms-soak.sh (1,000 synthetic messages, random am for; 019/T013 Resilience check on staging: k6 20 VUs for 60 s while deleting one cor

## 13. Done or waiting for a merge: do not redo

**Open PRs that need a human review and merge** (none of them is a task on this plan):

| PR | Content | Author |
|---|---|---|
| #906 | 022 voice-to-label (AI side) | Roham |
| #907 | split `ai` DB logins (003 T032) | Roham |
| #908 | golden set 337 rows (007 T005) | Roham |
| #893 | AI healthcheck subcommand | Roham |
| #909 | Sprint 4–6 roadmap and AI progress | Roham |
| #867, #882, #897, #914 | dependabot bumps (github-actions, uv, pub, gomod) | bot |

`sprint1/feat/aria-ready-mobile-tasks` has **27 commits not on `main` and no open PR** (dashboard Calm v2, 009 accounts, 011 notifications, 014/017 pieces). It needs a PR before Aria's period 1 starts, or the 009 and 011 items above will conflict with it.

## 14. Evidence behind "done, not ticked"

72 tasks are cited by merged commits (examples: 006 T028–T037 SMS capture by Sepehr, 008 T019–T021 delete and trash, 010 T011/T013/T016 crypto, 018 T031 skeleton builder, 001 T081/T086 logger, 006 T018–T020 bank templates). The full list is in the CSV as status `done-merged-cited`, and `tasks.md` is ticked for them in this PR.
