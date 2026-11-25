# Feature Specification: Web Admin Portal, Template Studio & Quality Dashboard

**Feature Branch**: `018-admin-portal` (implementation: `sprint4/feat/core-admin` [back], `sprint4/feat/ai-template-induction` [ai], `sprint4/feat/admin-web` [front], `sprint4/feat/app-skeleton-upload` [front], `sprint4/chore/admin-web-deploy` [devops])

**Created**: 2026-11-15

**Status**: Draft

**Input**: Scope §3.9 Module 9 (RBAC, template bundle manager with unparsed skeletons and AI regex proposals, fixture tests, Ed25519 signing, quality dashboard without user data); screens A01–A03; architecture §7.5 template induction, ADR-0006, ADR-0013 (admin-only Flutter Web). 006 deferred skeleton upload and kept publishing in a CLI. Roadmap: Sprint 4.

## Design Readiness *(required for user-facing work)*

- **Design mockup / assets**: A01 `docs/design-system/screens/a01_admin_login.{html,png}`; A02 `a02_parser_studio.{html,png}`; A03 `a03_metrics_dashboard.{html,png}`.
- **Receipt design-system elements used**: Desktop variants of `ReceiptSlip`, `SectionHeader`, `LeaderRow`, `ReceiptStamp` («نیازمند بازبینی», «✓ منطبق»), `MonoBlock` (regex diff), `ReceiptTextField`, `ReceiptButton`, bar/distribution rows.
- **Design-system additions required**: (1) **c25 Template editor & test results** (edit pattern/fields/fixtures of a draft, run tests, per-fixture pass/fail). (2) **c26 Publish confirmation** (bundle diff summary, TOTP re-entry). (3) **c27 Mobile consent row for format samples** (a second toggle under the c07 consent: «ارسال ساختار پیامک‌های ناشناخته (بدون مبلغ، کارت یا نام)»). (4) A01 error states (wrong credentials, locked). Each needs approval.
- **Human designer approval**: A01, A02, A03 Approved (2026-10-31). c25–c27, A01 errors: **PENDING**.
- **Approver and date**: Mohammad Yavari.
- **Approval evidence**: `docs/design-system/SCREEN_CATALOG.md`.

## Context

Bank SMS formats drift. Today an operator edits YAML and runs `api catalog publish`. The portal lets trained operators see which templates are healthy, review structure-only samples of unmatched messages that consenting users sent, accept AI-proposed regex changes after testing them, and publish a signed bundle, all without ever seeing a user's financial data (INV-9). A03 shows model quality, latency, and cost as aggregates.

## Clarifications

### Session 2026-11-15

- Q: How do admins sign in? → A: A01 is email + password + TOTP. Admins are `users` rows with `role = admin` (005) plus an `admin_credentials` row. The operator CLI `api admin grant --phone … --email …` creates the credentials with a one-time password (must be changed at first login) and prints the TOTP enrollment URI once. There is no self-service. Phone OTP is not used for admin login.
- Q: Token handling in the browser? → A: Access token (EdDSA JWT, `aud=admin`, 10 min) in memory only; refresh token (8 h, rotating) in an `HttpOnly; Secure; SameSite=Strict; Path=/admin/v1/auth` cookie. Lockout after 5 failed logins for 15 min per account and IP-rate-limit 20/h.
- Q: Who can publish? → A: Admins with the `catalog_publisher` permission. Publishing requires a fresh TOTP code (c26) and runs the same validate → assemble → sign → store path as 006's CLI. Two-person review is out of MVP; every publish is audited.
- Q: What is a "skeleton"? → A: An unmatched bank message with every value replaced on the device by typed placeholders (`[مبلغ]`, `[کارت]`, `[مانده]`, `[تاریخ]`, `[ساعت]`, `[کد]`, `[نام]`, `[متن]`) by the 006 scrubber plus a tokenizer that keeps only fixed bank wording. Sender ID and bank id are kept. Raw text never leaves the device (INV-1).
- Q: Who sends skeletons and stats? → A: Only devices with the c27 consent on (default off), at most 20 skeletons per day, deduplicated by hash. Parse statistics (per template: matched / fallback counts per day) are sent with the existing c07 classification-feedback consent. Both go through `core-api` (INV-4); `core-api` forwards skeletons to the AI service over gRPC; `core` stores no skeleton text.
- Q: Where are skeletons and proposals processed? → A: In the AI service (`ai` schema): a second PII gate, clustering by bank + normalized shape, and an LLM proposal (versioned prompt, provenance per INV-6) of a regex diff with suggested fixtures. A proposal becomes visible to admins once its cluster has ≥ 3 distinct devices (k-anonymity). The AI service publishes `template.proposed`; core-worker stores a `template_proposals` row (diff, fixtures, cluster size, provenance), not the skeletons themselves. Admins see representative skeletons fetched from the AI service by cluster id.
- Q: How are A02 match rates computed? → A: From parse stats: `matched / (matched + fallback)` per template over 7 days, shown only when ≥ 5 distinct devices contributed. «N تست سبز» = fixture count passing in the validator.
- Q: Where do A03 numbers come from? → A: The AI service's `QualityService.GetQualityStats(window)` (new RPC, proto draft in this feature): share per cascade level, calibrated accuracy (agreement of predictions with later user corrections/confirmations from feedback), confidence-bucket shares, p95 gRPC latency, LLM call share and cost (USD cents). `core-api` adds nothing per-user. Window: 24 h (default), 7 d, 30 d.
- Q: Hosting? → A: Static Flutter Web build served by the edge Nginx at `/admin/` with a strict CSP; API at `/api/admin/v1/*`. In production (019) it may get its own host name; IP allow-listing is optional config.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Admin sign-in (Priority: P1)

**Independent Test**: Grant an admin via CLI on the local stack, enroll TOTP with a test secret, sign in on A01; a normal user token gets 403 on every `/admin/v1/*` route.

**Acceptance Scenarios**:

1. **Given** correct email, password, and TOTP, **Then** A01 leads to A02 with an admin session.
2. **Given** a wrong value, **Then** a generic error («اطلاعات ورود نادرست است») with no hint which field failed; the 6th failure locks for 15 min.
3. **Given** first login with the one-time password, **Then** a password change is required (≥ 12 chars, breached-password check against a bundled top-100k list).
4. **Given** a `user`-role or `aud=app` token on any admin route, **Then** 403.

---

### User Story 2 - Review templates and publish (Priority: P1)

**Acceptance Scenarios**:

1. **Given** A02, **Then** «الگوهای فعال بانک‌ها» lists templates of the active bundle with version, match rate (or «داده کافی نیست»), fixture count, and «نیازمند بازبینی» when the rate < 95% or open proposals exist, matching the approved layout.
2. **Given** a template, **When** the admin creates a draft and edits it (c25), **Then** «اجرای تست‌های محلی» runs the Go validator on all fixtures and shows per-fixture results; RE2-unsafe patterns are rejected.
3. **Given** passing drafts, **When** the admin publishes with a fresh TOTP (c26), **Then** bundle N+1 is signed, stored, audited, and served by `GET /v1/catalog/templates`; A02 header shows the new version and hash.
4. **Given** a failing fixture in any draft in the set, **Then** publish is refused (422) with the failing fixture ids.

---

### User Story 3 - AI-proposed fixes from user skeletons (Priority: P2)

**Acceptance Scenarios**:

1. **Given** ≥ 3 consenting devices sent skeletons of a new Saderat format, **Then** within 1 h a proposal appears on A02 with the regex diff («پیشنهاد هوش‌مصنوعی با استناد به تست‌ها»), representative skeletons with match marks, and the cluster size.
2. **Given** «پذیرش در پیش‌نویس», **Then** a draft is created with the proposed pattern and suggested fixtures (synthetic values) for the admin to review and test.
3. **Given** «رد», **Then** the proposal is closed with a reason and the cluster is muted for 30 days.
4. **Given** a skeleton containing anything the PII gate flags (digits runs, IBAN shape, a name from the scrubber's lexicon), **Then** it is dropped at core and again at the AI service, and counted in `pii_gate_hits_total`.

---

### User Story 4 - Quality dashboard (Priority: P2)

**Acceptance Scenarios**:

1. **Given** A03, **Then** it shows service health, calibrated accuracy, p95 latency, offline-resolved share, daily LLM cost, the cascade distribution, and confidence buckets for the chosen window, matching the approved layout.
2. **Given** any A03 or A02 response, **Then** it contains no amounts, merchant names from users, card digits, user ids, or phone numbers (contract test scanning responses).

---

### User Story 5 - Users contribute format samples (Priority: P3)

**Acceptance Scenarios**:

1. **Given** c27 consent on, **When** a message falls back to the generic parser, **Then** its skeleton is queued and uploaded at the next online check (≤ 20/day, deduplicated).
2. **Given** consent off (default), **Then** nothing is sent.
3. **Given** S15's outbound log (017), **Then** skeleton uploads appear with purpose `catalog` and field names only.

### Edge Cases

- Admin session expiry mid-edit: drafts autosave every 10 s server-side; re-login resumes.
- Two admins edit the same draft: optimistic concurrency (`version`), second save → 409 with reload.
- Signing key missing on the server: publish returns 503 problem; no partial bundle.
- AI service down: A03 shows «وضعیت سرویس: در دسترس نیست»; A02 still works without proposals.
- Proposal regex catastrophic-backtracking-free by construction (RE2), but the validator also enforces a 2 KB pattern size limit.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Admin auth endpoints (`/admin/v1/auth/{login,refresh,logout,password}`) MUST implement the clarified login, lockout, rate limits, token/cookie handling, and audit entries.
- **FR-002**: Every `/admin/v1/*` route except login MUST require `role=admin`, `aud=admin` (005 FR-060); publish additionally requires `catalog_publisher` and a TOTP code verified within the request.
- **FR-003**: `api admin grant` MUST be extended with `--email` and print a one-time password and TOTP URI once; secrets are stored as Argon2id hash and envelope-encrypted TOTP seed.
- **FR-010**: `GET /admin/v1/templates` MUST list active templates with 7-day match rate (k ≥ 5 devices), fixture count, open proposal count, and review flag.
- **FR-011**: Template drafts MUST be CRUD with optimistic concurrency; `:test` MUST run 006's Go validator (RE2 compile, size limit, fixtures, taxonomy ids) and return per-fixture results.
- **FR-012**: `POST /admin/v1/bundles:publish` MUST reuse 006's publish use case (validate → canonical JSON → Ed25519 sign → immutable insert → audit) on the active bundle plus the selected drafts.
- **FR-020**: `POST /v1/catalog/skeletons` and `POST /v1/catalog/parse-stats` MUST accept device-token calls, enforce size/rate limits (20 skeletons/day/device), run the core PII gate, forward skeletons to the AI service over gRPC, and store only parse-stat counts in `core`.
- **FR-021**: The AI service MUST implement `TemplateInductionService` (submit, list cluster samples) and `QualityService` per the proto draft, with the second PII gate, clustering, LLM proposal with INV-6 provenance, k ≥ 3 device threshold, and `template.proposed` via its outbox.
- **FR-022**: core-worker MUST consume `template.proposed` idempotently into `core.template_proposals`.
- **FR-030**: `GET /admin/v1/quality` MUST proxy `QualityService.GetQualityStats` and return aggregates only.
- **FR-040**: `apps/admin_web` (Flutter Web, Persian RTL, Receipt desktop styling) MUST implement A01–A03 and c25/c26 after approval, using a Dart client generated from the admin tag.
- **FR-041**: The mobile app MUST add the c27 consent toggle, a skeleton builder on the generic-fallback path, a daily parse-stat aggregator, and an upload job, all gated by consent.
- **FR-050**: Nginx MUST serve the admin build at `/admin/` with CSP `default-src 'self'; frame-ancestors 'none'`, and route `/api/admin/v1/*` to core-api; the Compose placeholder web root is replaced (rubric #19).
- **FR-051**: Admin responses MUST pass an INV-9 contract test (no per-user financial content).

### Key Entities

Server `core`: `admin_credentials`, `template_drafts`, `template_proposals`, `template_parse_stats`. Server `ai`: `template_skeletons`, `skeleton_clusters`, `template_proposals_ai`. Device: `skeleton_queue`, `parse_stat_daily`. See [data-model.md](data-model.md).

## Success Criteria *(mandatory)*

- **SC-001**: 100% of admin routes return 403 for user/app tokens and 401 without a token (generated route-table test).
- **SC-002**: An operator can take a proposal to a published bundle in under 10 minutes (timed run).
- **SC-003**: 0 skeletons with values (digit runs ≥ 4, IBAN/PAN shapes, lexicon names) stored in `ai.template_skeletons` across a 1,000-case red-team set.
- **SC-004**: Published bundles from the portal are byte-identical to CLI-published bundles for the same input (canonical JSON + signature verify on device).
- **SC-005**: A03 loads in < 2 s with 30-day window on the local stack.

## Assumptions

- 005 RBAC/JWT/audit/rate limits; 006 Go validator, publish use case, canonical JSON, signing key secret; 007 AI service, PII gate, LLM gateway, outbox, feedback data; 002 Nginx edge and Compose; 017 outbound log.
- Roham's AI proto stack is on `main` before T005; the new RPCs are additive.
