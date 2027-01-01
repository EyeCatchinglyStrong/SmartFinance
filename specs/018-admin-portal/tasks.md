---

description: "Task list for 018-admin-portal"
---

# Tasks: Web Admin Portal, Template Studio & Quality Dashboard

**Input**: `specs/018-admin-portal/`. Contracts: `openapi.yaml` (fragment `contracts/openapi-admin.yaml`, sealed), `contracts/admin.proto.draft` (→ `proto/smartfinance/ai/v1/admin.proto`).

**Prerequisites**: 002 (Nginx edge, Compose, image publish), 005 (RBAC, JWT `aud=admin`, refresh families, audit, rate limits, `api admin grant`), 006 (Go validator, publish use case, signing key secret, scrubber), 007 (AI service, PII gate, LLM gateway, prediction/feedback tables, outbox), 017 (outbound log).

**Tests**: Required.

**Sprint**: 4. Branches per domain (see plan) from fresh `main`.

## Design Gate *(required before `[front]` work)*

| Screen | Assets | Status |
|---|---|---|
| A01 Admin Login | `docs/design-system/screens/a01_admin_login.{html,png}` | APPROVED (Mohammad Yavari, 2026-10-31) |
| A02 Parser Template Studio | `a02_parser_studio.{html,png}` | APPROVED (2026-10-31) |
| A03 Quality Dashboard | `a03_metrics_dashboard.{html,png}` | APPROVED (2026-10-31) |
| c25 Template editor & tests | `c25_template_editor.{html,png}` (T001) | APPROVED (Mohammad Yavari, 2026-11-21) |
| c26 Publish confirmation | `c26_publish_confirm.{html,png}` (T001) | APPROVED (Mohammad Yavari, 2026-11-21) |
| c27 Format-sample consent (mobile) | `c27_skeleton_consent.{html,png}` (T001) | APPROVED (Mohammad Yavari, 2026-11-21) |
| A01 error states | `c28_admin_login_states.{html,png}` (T001) | APPROVED (Mohammad Yavari, 2026-11-21) |

## Format: `[ID] [P?] [Story] [domain] Description`

---

## Phase 1: Setup — design, contracts, data

- [x] T001 [design] Create `c25_template_editor`, `c26_publish_confirm`, `c28_admin_login_states` (desktop, Receipt styling consistent with A01–A03) and `c27_skeleton_consent` (mobile row under c07, explanation of placeholders, default off) as HTML+PNG; synthetic data; catalog rows Pending
- [x] T002 [back] Merge `contracts/openapi-admin.yaml` into `openapi.yaml`; `oasdiff breaking` = 0; add an `admin` client generation target producing `apps/admin_web/packages/smartfinance_admin_api`
- [x] T003 [devops] Wire `make generate` for the admin Dart client and the new proto; extend `check-generated`
- [x] T004 [P] [back] Write `testdata/skeleton-vectors.json` (≥ 80 cases: synthetic messages → expected skeleton or `drop`; red-team cases with leftover digits, IBAN shapes, names) shared by Dart, Go, and Python tests (SC-003)
- [x] T005 [ai] **Do first: core T016/T021/T022/T024 and ai T018–T023 build on this contract.** Review and move `contracts/admin.proto.draft` to `proto/smartfinance/ai/v1/admin.proto` (AI owner sign-off), add `TemplateProposed` to the events proto, `buf lint` + `buf breaking` green, generate Python and Go stubs
- [x] T006 [back] Write migration test, then add `0000NN_core_admin` (admin_credentials with role trigger, template_drafts, template_proposals, template_parse_stats + retention index); update `docs/architecture/data-model.md` §3
- [x] T007 [P] [ai] Add AI migration for `template_skeletons`, `skeleton_clusters`, `template_proposals_ai` (owner role `sf_ai`, retention job registration); update data-model §4

---

## Phase 2: User Story 1 - Admin sign-in (Priority: P1) 🎯 MVP

- [x] T008 [US1] [back] Write tests (Argon2id params, TOTP ±1 step and replay rejection, breached-password list), then implement credential primitives in `usecase/admin/auth.go` (research R1)
- [x] T009 [US1] [back] Write integration tests (login success → cookie + token; generic 401 on any wrong factor; 6th failure → 423 locked 15 min; 21st/h/IP → 429; refresh rotation + reuse detection; logout revokes; must-change-password blocks all routes except `/auth/password`), then implement `auth_controller.go` routes (FR-001, research R2)
- [x] T010 [P] [US1] [back] Extend `api admin grant` with `--email` (one-time password + TOTP URI printed once, audited) and `api admin revoke` removing credentials (FR-003)
- [x] T011 [US1] [back] Generated route-table test: every `/admin/v1/*` route except login/refresh → 401 without token, 403 with `role=user` or `aud=app`, 200/2xx with admin (SC-001, FR-002, rubric #2)

---

## Phase 3: User Story 2 - Templates, drafts, publish (Priority: P1)

- [x] T012 [US2] [back] Write tests, then implement `templates.go` + `GET /admin/v1/templates` (active bundle, fixture counts, 7-day match rate with k ≥ 5 devices else null, open proposals, review flag < 95%) and `GET /admin/v1/bundles` (FR-010)
- [x] T013 [US2] [back] Write integration tests (create from template/proposal/empty; concurrent PUT → 409; delete), then implement `drafts.go` + draft routes (FR-011)
- [x] T014 [US2] [back] Write tests (RE2-unsafe → error; 2 KB size limit; failing fixture diff; unknown taxonomy id; cluster samples matched count), then implement `test_draft.go` on 006's validator package + `:test` route (research R3)
- [x] T015 [US2] [back] Write integration tests (needs `catalog_publisher`; stale TOTP or replay → 401; failing draft → 422 with ids; `expected_active_version` mismatch → 409; signer missing → 503; audit row; parity: same input published via CLI and portal into two DBs gives identical canonical bytes and both verify with the pinned key), then implement `publish.go` + `bundles:publish` (FR-012, SC-004, research R4)

---

## Phase 4: User Story 3 - Skeletons and AI proposals (Priority: P2)

- [x] T016 [US3] [back] Write integration tests (device token required; > 20 items → 422; 21st item/day/device → 429; core PII gate drops by vectors; AI down → 503 and nothing stored in core), then implement `catalog/skeletons.go` + `POST /v1/catalog/skeletons` forwarding via `ai_admin_client.go` with contributor HMAC (FR-020, research R6)
- [x] T017 [P] [US3] [back] Write tests (day ≤ today, duplicate day per device → 409, counts only), then implement `catalog/parse_stats.go` + `POST /v1/catalog/parse-stats`
- [x] T018 [US3] [ai] Write tests (vectors + hypothesis red-team: only allowed placeholders, no digit runs, lexicon names rejected; metric `pii_gate_hits_total{stage="skeleton"}`), then implement `induction/pii_gate_skeleton.py` reusing 007's `pii_gate.py` (FR-021, SC-003)
- [x] T019 [US3] [ai] Write tests (dedupe by hash, shape key normalization, distinct-device count, muted clusters ignored), then implement `induction/cluster.py` and `SubmitSkeletons` / `ListClusterSamples` / `RejectProposal` in `induction/servicer.py` (research R7)
- [x] T020 [US3] [ai] Write tests with the deterministic fake LLM (valid YAML parsed; non-RE2 or failing proposals discarded; provenance `{level, model_id, prompt_version, calibrated_confidence}` recorded), then implement `induction/propose.py` + versioned prompt `prompts/template_induction_v1.md`, triggered at k = 3, writing `template_proposals_ai` + `ai.outbox_events` in one transaction (INV-6). The template is built from the samples, and the LLM only answers questions about them: see research R7
- [x] T021 [US3] [back] Write tests (idempotent on redelivery via `processed_events`; malformed message → DLQ), then implement `cmd/worker/template_proposed_consumer.go` storing `template_proposals` (FR-022)
- [x] T022 [US3] [back] Implement `proposals.go` + `GET /admin/v1/proposals`, `GET …/samples` (AI proxy), `POST …:reject` (AI `RejectProposal` + status update) with integration tests

---

## Phase 5: User Story 4 - Quality (Priority: P2)

- [ ] T023 [US4] [ai] Write tests over seeded prediction/feedback/LLM-call rows (level shares sum to 10000 bp, buckets, calibrated accuracy definition, integer cents, windows), then implement `quality/aggregates.py` + `QualityService.GetQualityStats` (research R8)
- [x] T024 [US4] [back] Write tests (AI down → 503; INV-9 contract scan of every admin response for synthetic user markers, phones, card shapes, amounts outside cost fields), then implement `quality.go` + `GET /admin/v1/quality` and the shared INV-9 test helper used by T011–T022 (FR-030, FR-051)

---

## Phase 6: Admin web (Flutter Web)

- [x] T025 [US1] [front] Scaffold `apps/admin_web` (Flutter Web, RTL `fa`, bundled fonts, Receipt desktop theme from 004 tokens, go_router, Riverpod, generated admin client, in-memory access token + refresh on 401); write widget + golden tests against `a01_admin_login.png`, then implement A01 + forced password change (error states after c28 approval) (FR-040, research R9)
- [x] T026 [US2] [front] Write widget + golden tests against `a02_parser_studio.png`, then implement the A02 template list, header (bundle version, signature key, hash), proposal diff panel, and sample skeleton list
- [x] T027 [US2] [front] (Blocked by c25 approval) Write tests, then implement the draft editor (YAML editor with monospace LTR, autosave every 10 s, 409 reload) and test-results panel
- [x] T028 [US2] [front] (Blocked by c26 approval) Write tests, then implement publish confirmation with TOTP step-up and result display
- [x] T029 [US4] [front] Write widget + golden tests against `a03_metrics_dashboard.png`, then implement A03 with window switcher and AI-down state (SC-005)
- [x] T030 [P] [front] Playwright smoke `apps/admin_web/e2e/smoke.spec.ts` against the Compose stack: login (test TOTP) → A02 → draft → test → publish → A03

---

## Phase 7: User Story 5 - Mobile contribution (Priority: P3)

- [x] T031 [US5] [front] Write tests from `testdata/skeleton-vectors.json`, then implement `skeleton_builder.dart` on the 006 generic-fallback path (drop on any leftover digit) and `skeleton_queue` (drift schema step) (research R5)
- [x] T032 [US5] [front] (Blocked by c27 approval) Implement the consent toggle (`skeleton_upload_consent`, default off) under the c07 row with golden test
- [x] T033 [US5] [front] Write tests (no uploads without consent; ≤ 20/day; dedupe; parse stats only with c07 consent; outbound log entries field names only), then implement `parse_stats.dart` and `catalog_upload_job.dart` (WorkManager, daily) (FR-041)

---

## Phase 8: DevOps & polish

- [ ] T034 [devops] Add `deploy/docker/admin-web.Dockerfile` (Flutter web build stage → files copied into the Nginx image layer or a static volume), Nginx `location /admin/` with `try_files … /admin/index.html`, CSP/`X-Frame-Options`/`Referrer-Policy`, `/api/admin/v1/` proxy, replacing the Compose placeholder web root (FR-050, rubric #19, #22)
- [ ] T035 [P] [devops] CI: admin web job (analyze, test, build web), image publish tag aligned with release-please, and the Playwright smoke on the Compose stack (nightly)
- [x] T036 [P] [back] Add 200 + 4xx examples for every new operation and API tests for 200/400/401/403/404/409/422/423/429/503 as applicable (rubric #4, #10)
- [x] T037 [P] [back] Update `specs/RUBRIC-COVERAGE.md` (#2 RBAC admin portal, #19 frontend in Compose, #59/#61 AI induction) and architecture §7.5 with the implemented flow

---

## Dependencies & Execution Order

```text
T001 (design) ∥ T002–T007
US1: T008 → T009 → T010–T011
US2: T012–T015 (needs T006)
US3: T005 (sealed proto) → T016–T017, T021–T022 (core, fake AI server from the proto) ∥ T018–T020 (ai)
US4: T005 → T023 (ai) ∥ T024 (core, fake QualityService)
Admin web: T025 (after T002/T003, T009) → T026, T029 → T027/T028 (after mockups) → T030
Mobile: T031 → T032 (after c27) → T033 (needs T016/T017)
DevOps: T034 after T025; T035 last
```

## Working without waiting

Each cross-team dependency below has a way to start now. Contracts are sealed, so coding against them, with fakes, is safe.

| Depends on | Owned by | How to start without it |
|---|---|---|
| Sealed admin proto (T005) | 018 ai | Build core against the generated Go stubs of the sealed 018 proto (T005 first) with an in-process fake server (`bufconn`); the AI side implements the same proto independently. |
| `template.proposed` event | 018 ai ↔ back | Producers and consumers code against the proto message and routing key; tests use the in-memory broker fake from 001/007, so neither side waits for the other's service. |
| 006 Go validator and publish use case | Sprint 1 back | Already on `main` (#524, #534); reuse them as libraries. |
| 005 RBAC, JWT `aud=admin` | Sprint 1 back | Code against the 005 ports in `specs/005-onboarding-auth/contracts/README.md` §2 (`TokenIssuer`, `RefreshStore`, `RateLimiter`, `Encryptor`, `PhoneHasher`). If they aren't on `main`, copy the interfaces verbatim into `internal/domain/ports/auth.go` and use in-memory fakes from `internal/testing/fakes/`; tell 005's owner, since identical signatures merge trivially. Auth middleware in tests: inject claims directly with a test helper. |
| Admin endpoints for the admin web (T025–T030) | 018 back | Call the endpoint through a fake HTTP layer (`http/testing.dart` `MockClient` or a Dio adapter) that returns the request/response `examples` from `openapi.yaml`; the contract is sealed, so the real server drops in later. If the generated Dart client isn't on `main` yet, write a thin typed wrapper for just these operations and replace it when the generator lands. |
| Skeleton vectors (T004) | 018 back | T004 is a setup task; T031 (Dart) and T018 (Python) start from the placeholder vocabulary in the spec and switch to the shared file when it merges. |
| c25–c28 mockups | designer | UI tasks marked *(Blocked by … approval)* wait for the designer; everything else in the feature (data, logic, tests) can start now. |

## Notes

- Issue export labels: per tag + `feature:018-admin-portal`; milestone `018 admin-portal`.
- Admin test accounts use synthetic emails and phone numbers; skeleton fixtures come from synthetic messages only.
