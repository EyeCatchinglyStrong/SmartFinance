# SmartFinance — Midterm (End of Sprint 3) Live Demo Execution & Agent Task Plan

> **Purpose**: Single source of truth for the entire 8-person SmartFinance team to ship a crash-free, server-deployed, end-to-end live demo for the **Software Engineering Midterm Presentation (End of Sprint 3)**.
>
> **How to use this document**:
> 1. Read **§1–§3** once as a team (5 minutes) so everyone aligns on the exact vertical slice, server deployment target, and freeze schedule.
> 2. Each team member copies **their own section in §4** verbatim into their AI coding agent (Antigravity, Claude Code, Codex, Cursor, etc.). Every section is self-contained with exact repo paths, sealed contracts, invariants, tests, and Definition of Done.
> 3. Once every checkbox in **§5 (End-to-End Acceptance Gate)** is green, **100% of tasks required for the midterm demo are complete**.

---

## 1. Midterm Rubric Targets & Hard Constraints

From the official course midterm guide (`12 minutes total = 10:00 hard stop + 2:00 Q&A`):

| Criterion | Weight | What Must Be Proven Live |
|---|---:|---|
| **Live Demo & Working Code** | **35 pts** | One complete E2E user journey (**UI → Deployed Backend API → Real Database**) with zero crashes, realistic Persian data (no `test123`/`asdf`), explicit **Real vs. Mock** disclosure, and a visible **Monetization Hook** in the UX. |
| **Business Justification & Monetization** | **25 pts** | Narrow beachhead user persona, concrete evidence why current solutions fail, logical Freemium pricing (`Free` vs `Pro`) with clear **why-pay triggers**, and customer acquisition strategy. *(No real payment gateway required, but plan limits & upgrade UI must exist.)* |
| **Technical Transparency & Roadmap** | **20 pts** | Clean boxes-and-arrows architecture + DB isolation diagram, 1 concrete technical challenge & trade-offs, realistic Sprint 4–5 roadmap. |
| **Presentation Skills & Q&A** | **20 pts** | Strict `< 10:00` delivery (rehearse to `9:00`), 2–3 main speakers, all 8 members present in front row for `< 25s` routed Q&A answers. |

### Non-Negotiable Rules for All Team Members & Agents

1. **System Invariants (`INV-1`–`INV-10`) remain mandatory** (see [`AGENTS.md`](../../AGENTS.md)):
   - **INV-1 / INV-2**: Raw SMS text, 16-digit PANs, IBANs, full names, and raw crypto addresses never leave the device un-scrubbed or appear in server logs/Sentry.
   - **INV-3**: Device encrypted SQLite (`drift` + `SQLCipher`) is local source of truth.
   - **INV-4**: Client talks **only** to `core-api` — never directly to `ai-service`.
   - **INV-5**: PostgreSQL strictly separates `core` and `ai` schemas with separate least-privilege roles (`sf_core_app`, `sf_ai_app`).
   - **INV-6**: Every AI prediction carries `{level, model_id, prompt_version, calibrated_confidence}`.
   - **INV-7**: All monetary math uses `int64` minor units (Rials); **zero floats**.
   - **INV-8**: Crypto portfolio is strictly read-only public addresses (zero private keys/seed phrases).
   - **INV-9**: Admin endpoints return aggregate metrics only — zero per-user financial records.
   - **INV-10**: Do **not** make breaking changes to `services/core/api/openapi.yaml` or `proto/`.
2. **Branching & PRs**: Branch from `main` using `sprint3/demo/<short-desc>` (or existing `sprint1/...` feature branch). Never merge directly to `main` without CI + human review by `@myavarih`.
3. **Demo Code Freeze (T-12h)**: Tag `midterm-demo-v1` at least **12 hours before presentation**. Zero PR merges, schema changes, or server config edits on presentation morning.

---

## 2. The Single E2E Demo Vertical Slice ("Arash's Story")

We do **NOT** demo registration, login, forgot-password, or profile settings. The app opens **already authenticated** as our realistic persona **«آرش محمدی»** (27-year-old software engineer with Mellat + BluBank cards and 1 read-only Tron/ETH USDT wallet).

### Scripted 3.5-Minute Live Flow (Every Step Hits Real Deployed Infrastructure)

| Step | Screen | User Action on Stage | Real Infrastructure Exercised |
|---|---|---|---|
| **1. Unified Net Worth** | `S02` Dashboard | Show Arash's total Net Worth (Bank cards + Read-only Crypto in Tomans), top spend categories, and *"۳ تراکنش نیاز به بررسی دارد"* banner. | Local Drift SQLite (`S02` ledger aggregates) + live `POST /v1/crypto/balances` & `GET /v1/crypto/prices` from deployed `core-api` (cached in Redis). |
| **2. Auto-Parse + Live AI Cascade** | `S02` → `S04` Ledger | Trigger an incoming realistic Persian bank SMS (via `adb emu sms send` **or** in-app *"شبیه‌سازی پیامک بانکی"* demo trigger) e.g. Mellat POS `اسنپ‌فود ۲۸۴,۰۰۰ تومان` + one ambiguous merchant `پرداخت پارس ۷۲۰,۰۰۰ تومان`. | On-device Bank Template Parser (`006`) + PII Scrubber (`INV-1`/`INV-2`) → `POST /v1/classify` on deployed `core-api` → gRPC `ClassifierService` on `ai-service` (`L3 pgvector` / `L4 LLM`) → returns category + provenance + confidence → saved locally & persisted in `ai` classification log. |
| **3. Human-in-the-Loop Correction** | `S03` Review Queue + `M01` | Open Review Queue (`S03`), see the low-confidence item with AI suggestion badge, change/confirm category via `M01` Category Picker. | Creates local `L0` user rule + calls deployed `POST /v1/feedback` (`core-api` → `core.outbox_events` → RabbitMQ → `ai-worker` → Postgres `ai.votes`). Reopen/reload to prove real persistence. |
| **4. Ledger & Provenance Proof** | `S04` Ledger + `S05` Detail | Open `S04` grouped by Jalali date (`امروز` / `دیروز`), run a search (`POST /v1/search/interpret` or local FTS), open `S05` to show exact source (`پیامک بانکی`), AI level, and confidence %. | Real local SQLite query + deployed `POST /v1/search/interpret` (or local FTS fallback). |
| **5. Crypto Read-Only + Monetization Hook** | `S08` Crypto / `S07` Cards → `c09` Pro Modal | Show read-only wallet valuation on `S08` (with *"فقط‌خواندنی"* stamp). Tap **"+ افزودن کیف پول دوم"** (or **"+ افزودن کارت سوم"** in `S07`) → hits Free tier limit → opens **`c09` Pro Upgrade Modal** (`۹۹,۰۰۰ تومان/ماه`, Free vs. Pro comparison, transparent note that payment gateway is next sprint). | Live `POST /v1/crypto/balances` + `GET /v1/crypto/prices` + client-side plan-limit gate enforcing Free tier (`max 2 cards`, `max 1 crypto wallet`). |

### Explicit Real vs. Mock Boundary (Must Match Slide 6)

- **100% Real & Deployed**: Go `core-api`, `core-worker`, Python `ai-service` (gRPC + pgvector + cascade), PostgreSQL (`core` + `ai` schemas), Redis cache, RabbitMQ + transactional Outbox, signed Ed25519 template bundle, read-only crypto balance/price proxy, Flutter client UI + local SQLite persistence.
- **Explicitly Mocked / Deferred to Sprint 4–5**:
  - Real Iranian payment gateway (Zarinpal/Shaparak) — Pro plan logic & paywall UX are real, checkout button shows *"درگاه پرداخت در اسپرینت ۴ متصل می‌شود"*.
  - Real OTP SMS gateway (Ferz) — uses `OTP_PROVIDER=fake` in demo environment; presentation starts pre-authenticated.
  - Multi-device cloud sync & Shared Spaces bill-splitting settlement (shown in roadmap).
  - Live telecom SIM SMS on projector — triggered deterministically via `adb emu sms send` or the in-app synthetic bank SMS simulator button (using the exact same Kotlin/Dart parser pipeline).

---

## 3. Dependency Graph & Execution Waves

```mermaid
flowchart LR
    subgraph W1 ["Wave 1 — Unblockers (Start Immediately)"]
        M1["Mohammad Y.: c09 Pro Modal Design + TD-003 Nobitex + Seed Fixture"]
        R1["Roham: Rebase & Merge AI PRs #2-#21 + Healthcheck + Seed Merchants"]
        S1["Sadra: Wire /v1/classify, /v1/feedback, /v1/catalog/* + 4 Bank Templates"]
        AH1["Amirhossein: Flutter Shell (apps/mobile) + 005 Auth/Guest Bootstrap"]
        MZ1["Mahziar: Dockerfiles + Compose + VPS Deploy with HTTPS"]
    end

    subgraph W2 ["Wave 2 — UI Vertical Slice & Wiring"]
        AR1["Aria: Receipt UI Kit + S02 Dashboard + S07 Cards (3rd card Pro hook)"]
        SP1["Sepehr: Drift DB + SMS Parse/Scrub + Classify Client + S03/M01 + S08"]
        MA1["Mohammad Amin: S04 Ledger + S05 Detail + S06 Manual + c09 Pro Modal"]
    end

    subgraph W3 ["Wave 3 — Server Integration, Smoke & Freeze"]
        INT["All Leads: Point APK/Web to Live HTTPS URL -> Smoke Test -> Seed Arash -> Tag midterm-demo-v1 (T-12h)"]
    end

    AH1 --> AR1 & SP1 & MA1
    M1 --> MA1 & INT
    R1 & S1 --> MZ1
    AR1 & SP1 & MA1 & MZ1 --> INT
```

---

## 4. Per-Member Agent-Ready Task Briefs

> **Instructions for each teammate**: Copy your entire subsection below (from `### Context for Agent` through `### Definition of Done`) and paste it directly as the prompt for your coding agent inside your local `SmartFinance` workspace.

---

### 4.1 Mohammad Yavari — Tech Lead, Designer, Crypto Hardening & Demo Seed

#### Context for Agent
```text
You are working in the SmartFinance monorepo (/home/emmwhy/Projects/SmartFinance) on behalf of Mohammad Yavari (Tech Lead, Backend, Product Designer).
Read AGENTS.md, docs/design-system/DESIGN.md, docs/design-system/SCREEN_CATALOG.md, and docs/planning/tech-debt.md before editing anything.
Enforce all 10 invariants (INV-1..INV-10). Do NOT introduce floats for money (INV-7) or real PII in fixtures (INV-2).
```

#### Tasks
1. **Design & Approve Monetization Hook Modal (`c09_pro_plan_modal`)** *(blocks Mohammad Amin)*:
   - Create `docs/design-system/screens/c09_pro_plan_modal.html` and `docs/design-system/screens/c09_pro_plan_modal.png` matching the Receipt Design System (`#F3F1EA` thermal paper, `#1E1E1A` ink, `#6A3FA0` purple Pro stamp, `0px` sharp corners, `IBM Plex Sans Arabic`, no "شماره برگ" or print date).
   - Content: Title *"ارتقا به نسخه حرفه‌ای (Pro)"*, trigger context banner (e.g., *"در نسخه رایگان امکان ثبت حداکثر ۲ کارت بانکی / ۱ کیف پول رمزارز وجود دارد"*), crisp Free vs. Pro table (`رایگان` vs `۹۹,۰۰۰ تومان/ماه` or `۸۹۰,۰۰۰ تومان/سال`), Pro features list (unlimited cards, multi-chain crypto wallets, L3/L4 AI + NL search, encrypted cloud sync, Shared Spaces, Excel/PDF export), primary CTA *"فعال‌سازی دوره آزمایشی ۱۴ روزه (به‌زودی)"* with transparent note *"اتصال درگاه پرداخت در اسپرینت ۴"*.
   - Register `c09` as `APPROVED` in `docs/design-system/SCREEN_CATALOG.md`.
2. **Create Realistic Persian Demo Seed Fixture & Reset Script** *(blocks Sepehr, Mahziar)*:
   - Create `testdata/demo-persona-arash.json` containing deterministic synthetic data for persona **«آرش محمدی»**:
     - 2 bank accounts: `کارت حقوق (بانک ملت •••• ۴۵۶۷)` balance `۴۲,۸۵۰,۰۰۰` Toman (`428500000` Rials `int64`), `بلوبانک •••• ۸۸۱۲` balance `۱۲,۴۰۰,۰۰۰` Toman (`124000000` Rials).
     - 1 read-only crypto public address (known valid synthetic/public address from `testdata/crypto-address-vectors.json`, e.g., Tron USDT or ETH) so `S08` + `S02` Net Worth shows real bank + crypto total.
     - 15 realistic Persian transactions across Jalali dates (`امروز`, `دیروز`, last 7 days) — e.g., `اسنپ‌فود ۲۸۴,۰۰۰ تومان`, `فروشگاه شهروند ۱,۴۵۰,۰۰۰ تومان`, `اشتراک فیلیمو ۱۵۰,۰۰۰ تومان`, `کافه لميز ۲۱۰,۰۰۰ تومان`, `شارژ اینترنت ایرانسل ۱۹۵,۰۰۰ تومان`, `واریز حقوق ۵۵,۰۰۰,۰۰۰ تومان`, etc.
     - 3 realistic pending Review Queue (`S03`) transactions with calibrated confidence `0.58–0.74` (e.g., `پرداخت الکترونیک پارس ۷۲۰,۰۰۰ تومان`, `فروشگاه بهار ۴۳۰,۰۰۰ تومان`, `انتقال پایا ۱,۲۰۰,۰۰۰ تومان`).
     - 2 sample synthetic bank SMS payloads (1 high-confidence Mellat POS `اسنپ‌فود`, 1 ambiguous BluBank POS) for the live ingestion demo trigger.
   - Create `scripts/demo/reset-demo.sh` to reset demo DB state cleanly before each rehearsal and before going on stage.
3. **Close `TD-003` (Crypto Live Price Unit & Safe Stale Fallback on Staging)**:
   - Verify `services/core/internal/infrastructure/crypto/nobitex.go` against live Iran-egress Nobitex `/v3/orderbook/USDTIRT` (confirm IRR vs IRT unit so no `10x` bug occurs) OR add a configurable fallback/seeded Redis price cache (`DEMO_CRYPTO_FALLBACK=true` / stale cache warm-up) so crypto prices never return `503` if upstream explorers rate-limit during the live class demo.
   - Once Amirhossein's `005` JWT middleware merges, close `TD-001` by mounting real JWT auth on `/v1/crypto/*` (keeping guest tokens allowed for `/v1/crypto/*` per `openapi.yaml`).
4. **Release Gate & T-12h Freeze**:
   - Review/merge all Wave 1–2 demo PRs, run the full E2E check in §5, and create annotated git tag `midterm-demo-v1` at T-12h.

#### Verification & Definition of Done
- `docs/design-system/screens/c09_pro_plan_modal.{html,png}` exists and is listed in `SCREEN_CATALOG.md`.
- `testdata/demo-persona-arash.json` passes `scripts/catalog/scrub_check.py` (zero real PII) and all amounts are exact `int64` Rials.
- `make core-test && make core-format-check` passes cleanly; `GET /v1/crypto/prices` returns accurate Tomans/Rials on the deployed server with zero `503`s.

---

### 4.2 Sadra Sefidgari — Backend (`services/core` Classify, Feedback, Catalog & Bank Templates)

#### Context for Agent
```text
You are working in the SmartFinance monorepo (/home/emmwhy/Projects/SmartFinance) on behalf of Sadra Sefidgari (Backend Go engineer).
Read AGENTS.md, services/core/api/openapi.yaml, docs/architecture/backend-architecture.md, and specs/006-sms-ingestion/ + specs/007-classification-cascade/.
Follow Go Clean Architecture (domain -> usecase -> infrastructure -> presentation). Never break openapi.yaml (INV-10), never log PII (INV-2), and keep core-test / core-coverage / archtest green.
```

#### Tasks
1. **Complete Live Wiring for Classification, Feedback, Dictionary & Search Endpoints (`007`)**:
   - Verify/implement full HTTP controllers, Wire bindings (`services/core/wire/sets.go`), and route registrations (`services/core/internal/presentation/routes/routes.go`) for:
     - `POST /v1/classify` (calls real gRPC `ai-service` via `internal/infrastructure/grpc/ai_client.go` with circuit breaker + graceful fallback).
     - `POST /v1/feedback` (writes to `core.outbox_events` in a DB transaction → `core-worker` relays CloudEvent to RabbitMQ for `ai-worker`).
     - `GET /v1/catalog/taxonomy`, `GET /v1/catalog/templates`, `GET /v1/catalog/merchant-dictionary`.
     - `POST /v1/search/interpret` (proxies scrubbed NL ledger query to `ai-service` or returns structured filter).
   - Wire Redis `IdempotencyStore` (or bounded safe fallback if Redis URL is provided) so `POST /v1/classify` and `POST /v1/feedback` work reliably under live traffic.
2. **Ship Signed v1 Iranian Bank SMS Templates (`006/T001, T013, T015–T018`)**:
   - Author valid RE2 YAML templates under `catalog/templates/` for at least **4 demo banks**: `bank-mellat.yaml`, `blubank.yaml`, `bank-melli.yaml`, `bank-saman.yaml` (plus `banks.yaml` and `ignore.yaml` for OTP/ads).
   - Ensure every template parses the synthetic demo SMS samples in `testdata/demo-persona-arash.json` with 100% accuracy (amount, direction, card last-4, merchant, balance).
   - Validate and sign the v1 bundle using `api catalog validate` and `api catalog publish`, and commit `apps/mobile/assets/catalog/bundle.v1.json` (in sync with Mahziar/Sepehr).
3. **Verify `core-api` + `core-worker` + RabbitMQ + `ai-service` E2E**:
   - Verify `make core-ping-ai` succeeds against Roham's `ai-service`.
   - Verify `POST /v1/classify` returns real `level`, `model_id`, `prompt_version`, `calibrated_confidence` (`INV-6`).
   - Verify `POST /v1/feedback` produces a `published` row in `core.outbox_events` and delivers the message to RabbitMQ.

#### Verification & Definition of Done
- `make core-format-check && make core-test && make core-coverage && make contracts-breaking` all pass.
- `go run ./cmd/api catalog validate` passes with 0 errors and signs `bundle.v1.json`.
- Live curl against deployed `core-api` succeeds for `/v1/catalog/taxonomy`, `/v1/catalog/templates`, `/v1/classify`, and `/v1/feedback`.

---

### 4.3 Roham Izadidoost — AI Service (`services/ai` Cascade, Merge, Seed & Health)

#### Context for Agent
```text
You are working in the SmartFinance monorepo (/home/emmwhy/Projects/SmartFinance) on behalf of Roham Izadidoost (AI/ML engineer).
Read AGENTS.md, docs/planning/roham-ai-progress.md, proto/, catalog/taxonomy/v1.yaml, and specs/007-classification-cascade/.
Enforce INV-2 (second independent PII gate), INV-4 (no public ingress; gRPC only from core-api), INV-5 (ai schema only, separate migrate vs app DB roles), and INV-6 (full provenance fields on every prediction).
```

#### Tasks
1. **Rebase & Merge Core AI Stack onto `main`**:
   - Rebase and merge the essential PRs from `#2`–`#24` onto current `main` (prioritizing gRPC `ClassifierService` + `KnowledgeService`, PII gate, embeddings `multilingual-e5-small`, pgvector retriever L3, LLM gateway L4 with budget & circuit breaker, calibration, RabbitMQ worker, and storage migrations).
   - Regenerate `services/ai/src/smartfinance_ai/catalog/taxonomy_v1.json` from `catalog/taxonomy/v1.yaml` via `make generate` so taxonomy IDs match `core` and `mobile` 100%.
2. **Add Compose/Deploy Readiness Probes (`001/T060, T061, T064, T065`, `002/T006`)**:
   - Implement `DiagnosticsService/Ping` gRPC servicer so `core-api`'s `ping-ai` and `/readyz` checks pass.
   - Implement lightweight HTTP `/healthz` and `/readyz` (`services/ai/src/smartfinance_ai/health_http.py`) and `python -m smartfinance_ai.healthcheck` for Docker Compose healthchecks.
   - Split DB DSNs into `SF_AI_MIGRATE_POSTGRES_DSN` (owner role `sf_ai`) and `SF_AI_POSTGRES_DSN` (runtime role `sf_ai_app`, `INV-5`).
3. **Seed Demo-Ready Iranian Merchant Dictionary & Safe LLM Fallback (`007/T004, T010`)**:
   - Expand `merchants_v1.yaml` (target ≥ 150–500 Iranian merchants, definitely including all demo merchants: `اسنپ‌فود`, `اسنپ`, `تپسی`, `دیجی‌کالا`, `شهروند`, `افق کوروش`, `هایپراستار`, `فیلیمو`, `نماوا`, `ایرانسل`, `همراه اول`, `کافه لميز`, `داروخانه`, etc.) and verify `python -m smartfinance_ai.seed` populates `ai.dictionary_entries` and `ai.merchant_embeddings` cleanly in deployed Postgres.
   - Verify two deterministic behaviors for the live demo:
     - Known merchants (e.g., `اسنپ‌فود`) resolve at **L2/L3** with high calibrated confidence (`≥ 0.90`, zero LLM latency).
     - Intentionally ambiguous merchant (e.g., `پرداخت پارس`) resolves with lower confidence (`< 0.80`) or clean fallback so it demonstrably enters Arash's **Review Queue (`S03`)**.
   - Ensure LLM gateway supports safe timeout (`≤ 2.5s`) + circuit breaker + `fake`/cached fallback mode if the external LLM provider is slow or sanctioned during class.
4. **Verify RabbitMQ Feedback Consumer (`ai-worker`)**:
   - Confirm `ai-worker` consumes feedback vote events published by Sadra's `core-worker` and inserts an anonymized row into `ai.votes` (verifiable via SQL count during Q&A/rehearsal).

#### Verification & Definition of Done
- `ruff check`, `mypy`, and `pytest` pass on `services/ai`.
- `python -m smartfinance_ai.healthcheck` returns exit code `0` against running container.
- `core-api` `make core-ping-ai` and `POST /v1/classify` succeed end-to-end against `ai-service` with valid `INV-6` provenance fields and zero PII in logs.

---

### 4.4 Mahziar Mirazimi — DevOps, Docker Compose & Live Server Deployment

#### Context for Agent
```text
You are working in the SmartFinance monorepo (/home/emmwhy/Projects/SmartFinance) on behalf of Mahziar Mirazimi (DevOps engineer).
Read AGENTS.md, deploy/compose/versions.env, deploy/compose/.env.example, deploy/compose/postgres/01-bootstrap.sh, and specs/002-ci-cd-docker/.
Remember: A LIVE SERVER-DEPLOYED version is MANDATORY for the midterm grading rubric (35 pts). Never commit real secrets or API keys to git.
```

#### Tasks
1. **Complete Multi-Stage Dockerfiles & Compose Stack (`002/T031–T036`, `003/T033`, `007/T046–T047`)**:
   - Create `deploy/docker/core.Dockerfile` (multi-stage Go build producing `api`, `worker`, and `migrate` binaries; non-root runtime user; healthcheck binary built-in).
   - Create `deploy/docker/ai.Dockerfile` (multi-stage Python 3.12 + `uv`, baking pinned `multilingual-e5-small` model weights into the image so container startup doesn't download from HuggingFace on demo day!).
   - Create `deploy/compose/compose.yaml` bringing up: `postgres` (with `01-bootstrap.sh` creating `core` & `ai` schemas/roles), `redis`, `rabbitmq`, `core-migrate`, `ai-migrate`, `core-api`, `core-worker`, `ai-service`, `ai-worker`, and `nginx` reverse proxy (`deploy/compose/nginx/templates/default.conf.template`).
   - Add `make stack-up`, `make stack-down`, `make stack-logs` targets to root `Makefile`.
2. **Provision & Deploy Live Demo Server**:
   - Deploy the full stack onto the team's public VPS/server with **HTTPS (Let's Encrypt / Caddy / Nginx TLS)** and clean domain (e.g., `https://api.smartfinance.ir` or assigned server domain).
   - Verify `ai-service`, `postgres`, `redis`, and `rabbitmq` ports are **NOT exposed publicly** (`INV-4` — only `nginx` → `core-api` is publicly reachable).
   - If the team also hosts a Flutter Web build (demo client or Admin portal), serve it via `nginx` on the same HTTPS origin (or configure strict CORS headers for the deployed origin).
   - Configure server `.env` (via `scripts/dev/gen-secrets.sh` / real Ed25519 keys, `OTP_PROVIDER=fake`, Nobitex/crypto env vars, and proxy if needed for Iran egress / LLM API).
3. **Create Live Demo Smoke-Test & Pre-Flight Script (`scripts/demo/smoke-check.sh`)**:
   - Script takes `BASE_URL` (e.g., `https://...`) and verifies in `< 10 seconds`:
     1. `GET /healthz` → `200`
     2. `GET /readyz` → `200` (DB + Redis + RabbitMQ + AI all `ok`)
     3. `GET /v1/catalog/taxonomy` → `200` (non-empty)
     4. `GET /v1/catalog/templates` → `200` (signed v1 bundle)
     5. `POST /v1/classify` (synthetic scrubbed item `اسنپ‌فود`) → `200` with valid `level` & `calibrated_confidence`
     6. `GET /v1/crypto/prices` → `200` (non-zero IRR prices)
     7. `POST /v1/feedback` → `202`/`200`
   - Test `smoke-check.sh` from **both university Wi-Fi and an Iranian mobile hotspot** at least 24 hours before presentation.
4. **T-12h Freeze Deployment**:
   - Pull exact git tag `midterm-demo-v1` on the server, rebuild & deploy once, run `smoke-check.sh`, and lock the server until presentation ends.

#### Verification & Definition of Done
- `docker compose -f deploy/compose/compose.yaml up -d --build --wait` reaches 100% healthy on a fresh machine/VPS.
- `scripts/demo/smoke-check.sh https://<deployed-domain>` passes 7/7 checks from an external network.
- `nmap` / port check confirms only ports `80`/`443` are exposed publicly (`INV-4`).

---

### 4.5 Amirhossein Rastegar — Flutter App Shell (`apps/mobile`) + Auth/Device Registration (`005`)

#### Context for Agent
```text
You are working in the SmartFinance monorepo (/home/emmwhy/Projects/SmartFinance) on behalf of Amirhossein Rastegar (Full-Stack Flutter + Go engineer).
Read AGENTS.md, services/core/api/openapi.yaml, docs/design-system/DESIGN.md, specs/001-foundation/, and specs/005-onboarding-auth/.
Enforce INV-3 (offline-first local DB), INV-7 (int64 minor units, never double/float for money), and INV-10 (match openapi.yaml exactly).
```

#### Tasks
1. **Bootstrap `apps/mobile/` Flutter Project IMMEDIATELY (`001/T010, T011, T073–T079`)** *(critical path unblocking Aria, Sepehr, Mohammad Amin)*:
   - Initialize Flutter app in `apps/mobile/` (`ir.smartfinance`, Android + Web target enabled if needed for backup browser demo).
   - Copy `docs/design-system/fonts/ibm-plex-sans-arabic-*.ttf` and `ibm-plex-mono-*.ttf` into `apps/mobile/assets/fonts/` and register them in `pubspec.yaml`.
   - Implement `apps/mobile/lib/core/theme/receipt_tokens.dart` with exact Receipt Design System colors (`paper #F3F1EA`, `ink #1E1E1A`, `fadedInk #5E5D53`, `desk #2A2926`, all 6 stamp inks + 2 highlighters, `0px` radius).
   - Configure Persian RTL localization (`Directionality.rtl`, `app_fa.arb`), `AppConfig` reading `--dart-define=CORE_API_BASE_URL=https://...`, and Riverpod + `go_router` shell entry (`main.dart`, `app.dart`).
   - Provide typed Dio HTTP client (`lib/data/remote/core_api_client.dart`) covering the demo endpoints: `/v1/devices/challenge`, `/v1/devices/register`, `/v1/catalog/*`, `/v1/classify`, `/v1/feedback`, `/v1/search/interpret`, `/v1/crypto/balances`, `/v1/crypto/prices`.
2. **Backend Minimal Auth & Device Session (`005/T004–T008, T016–T022`)**:
   - Implement EdDSA JWT issuer/verifier middleware (`services/core/internal/presentation/middleware/auth.go`), `/v1/devices/challenge`, `/v1/devices/register` (guest JWT issuance), and `/v1/auth/otp/{send,verify}` using `OTP_PROVIDER=fake` so all authenticated demo endpoints verify real JWT tokens cleanly.
   - Wire into `services/core/wire/sets.go` and `routes.go`.
3. **Pre-Logged-In Demo Bootstrap**:
   - Add a `--dart-define=DEMO_MODE=true` startup path in Flutter that automatically registers/restores Arash's device token against the deployed `CORE_API_BASE_URL` and routes directly into `S02` Dashboard (skipping `S01`/`S16` during the live demo so zero stage time is wasted on login screens).
   - Verify release Android APK (`flutter build apk --release --dart-define=CORE_API_BASE_URL=... --dart-define=DEMO_MODE=true`) installs and runs cleanly on a real Android phone / emulator mirrored via `scrcpy`.

#### Verification & Definition of Done
- `flutter analyze` and `flutter test` pass in `apps/mobile/`.
- Backend `make core-test` passes with JWT middleware active on `/v1/classify`, `/v1/feedback`, and `/v1/crypto/*`.
- Launching the built APK lands directly on `S02` Dashboard authenticated against the live deployed server with zero manual login steps.

---

### 4.6 Aria Doostkhah — Receipt UI Kit (`004`), Dashboard (`S02`) & Cards (`S07`)

#### Context for Agent
```text
You are working in the SmartFinance monorepo (/home/emmwhy/Projects/SmartFinance) on behalf of Aria Doostkhah (Frontend Flutter engineer).
Read AGENTS.md, docs/design-system/DESIGN.md, docs/design-system/screens/s02_dashboard.{html,png}, s07_accounts_cards.{html,png}, and specs/004-receipt-ui-kit/ + specs/011-dashboard/.
STRICT DESIGN RULES: Warm paper #F3F1EA, carbon ink #1E1E1A, 0px corners, IBM Plex Sans Arabic, tabular Persian digits, NO "شماره برگ" or print dates in headers, NO float math for money (INV-7).
```

#### Tasks
1. **Build Core Receipt UI Kit Primitives (`004`)** *(unblocks Sepehr & Mohammad Amin)*:
   - Implement reusable widgets in `apps/mobile/lib/ui/receipt/`:
     - `ReceiptSlip` (paper card `#F3F1EA` with subtle border & zigzag serrated bottom edge).
     - `ReceiptLedgerRow` (merchant + stamp badge on right, dotted leader line, tabular Persian Toman amount on left, bank/time subtitle).
     - `ReceiptStampBadge` (rotated/double-bordered semantic ink stamps: `واریز`, `برداشت`, `رمزارز`, `هوشمند`, `فقط‌خواندنی`, `! مبهم`, `Pro`).
     - `ReceiptPrimaryButton` (`2px solid #1E1E1A`, sharp `0px` corners, min-height `44px`/`56px`).
     - `ReceiptTapeNav` (4-tab docked bottom bar: `[ داشبورد ]`, `[ تراکنش‌ها ]`, `[ رمزارز ]`, `[ کارت‌ها ]` or `[ بودجه ]` wired to `go_router` `StatefulShellRoute`).
     - `MoneyFormatter` (`int64` Rials → formatted Persian Tomans `۲۸۴,۰۰۰ تومان` with Rial toggle, zero floating-point math) and `JalaliDateFormatter` (`امروز`, `دیروز`, `۲۴ آبان`).
2. **Implement Master Dashboard (`S02`)**:
   - Match `docs/design-system/screens/s02_dashboard.png`:
     - Top bar with currency toggle (`تومان | ریال`) + demo SMS quick-trigger icon (visible only when `DEMO_MODE=true` so Sepehr/Speaker 2 can trigger live SMS parsing in 1 tap on stage!).
     - **Unified Net Worth Card**: Live sum of Arash's Bank Accounts (local Drift DB) + Read-Only Crypto Portfolio value (synced from deployed `core-api` `/v1/crypto/balances` + `/v1/crypto/prices`) highlighted with `#F4DE6B` marker accent.
     - **Review Queue Banner**: Soft yellow `#F6EBB4` dashed banner showing live count (*"۳ تراکنش نیاز به بررسی دارد"*) tapping straight into `S03`. Automatically hides/updates to *"همه‌چیز مرتب است"* once items are triaged!
     - **Top Spend Categories** progress bars + **Recent 5 Transactions** list updating reactively via Riverpod streams.
3. **Implement Accounts & Cards (`S07`) + Monetization Trigger**:
   - Display Arash's 2 bank cards (`کارت حقوق ملت` + `بلوبانک`) with masked card numbers (`۶۰۳۷-****-****-۴۵۶۷`) and balances.
   - Wire the **"+ افزودن کارت جدید"** button so that when Free tier already has 2 cards, tapping it opens Mohammad Amin's **`c09` Pro Upgrade Modal** (providing a clear, natural monetization hook directly in the demo UX).

#### Verification & Definition of Done
- Widget tests pass for `MoneyFormatter`, `ReceiptLedgerRow`, `S02` Dashboard (populated + zero-review state), and `S07` Pro-limit trigger.
- `S02` Net Worth updates reactively within `< 500ms` when a new transaction is added or a review item is confirmed.
- Visual layout faithfully matches `s02_dashboard.png` with zero text overflow in Persian RTL at 390×844 / 1080p projector mirroring.

---

### 4.7 Sepehr Narimani — Drift Local DB (`003`), SMS Parse/Classify Pipeline (`006`/`007`), Review Queue (`S03`) & Crypto (`S08`/`S09`)

#### Context for Agent
```text
You are working in the SmartFinance monorepo (/home/emmwhy/Projects/SmartFinance) on behalf of Sepehr Narimani (Frontend Flutter + Kotlin engineer).
Read AGENTS.md, docs/design-system/screens/s03_review_queue.{html,png}, m01_category_picker_modal.{html,png}, s08_crypto_portfolio.{html,png}, s09_add_crypto_address.{html,png}, specs/003-data-model/, specs/006-sms-ingestion/, specs/007-classification-cascade/, and specs/010-crypto-portfolio/.
Enforce INV-1 (raw SMS stays on device), INV-2 (scrub PAN/IBAN/names before POST /v1/classify), INV-6 (store AI provenance), INV-7 (int64 minor units), and INV-8 (read-only crypto addresses only).
```

#### Tasks
1. **Local Drift SQLite Schema, Repositories & Demo Seeder (`003`)**:
   - Implement Drift tables & repositories (`TransactionRepository`, `AccountRepository`, `CategoryRepository`, `RuleRepository`, `CryptoRepository`) in `apps/mobile/lib/data/local/`.
   - Load taxonomy from bundled `apps/mobile/assets/catalog/taxonomy.v1.json`.
   - Implement a `DemoSeeder` that loads `testdata/demo-persona-arash.json` (bundled as demo asset when `DEMO_MODE=true`) and exposes a one-tap *"ریست داده‌های دمو"* action in debug menu so rehearsals reset cleanly.
2. **SMS Parsing + Local PII Scrubber + Live Classify Cascade (`006` + `007`)**:
   - Implement Dart template parser reading Sadra's signed `apps/mobile/assets/catalog/bundle.v1.json` + local PII scrubber (`INV-1`/`INV-2`: strips 16-digit PANs, `IR...` IBANs, phone numbers, and personal names before leaving device).
   - Implement `CascadeClassifier`: checks `L0` (local `user_rules`) → `L1` (template hint) → `L2` (local dictionary) → calls deployed **`POST /v1/classify`** on `core-api` (which routes to `ai-service` `L3`/`L4`).
   - Persist prediction provenance (`level`, `model_id`, `prompt_version`, `calibrated_confidence`) on each transaction; if `calibrated_confidence < 0.80`, set `needs_review = true`.
   - Wire both: (a) Kotlin Android `SmsReceiver` (if running on Android emulator/device via `adb emu sms send`) AND (b) an in-app **`DEMO_MODE` Bank SMS Simulator sheet** with 2 one-tap realistic Persian bank SMS buttons (high-confidence `اسنپ‌فود` + low-confidence `پرداخت پارس`) that feed directly into the exact same parser + scrubber + live `/v1/classify` pipeline!
3. **Review Queue (`S03`) + Category Picker (`M01`) + Live Feedback Loop**:
   - Implement `S03` matching `s03_review_queue.png`: shows bank name, Jalali timestamp, Toman amount, AI suggestion chip with confidence % (`پیشنهاد هوشمند: خواربار • ۶۸٪`), and quick actions (`تأیید`, `تغییر دسته‌بندی` → opens `M01`, `نادیده گرفتن`).
   - On confirm/change: update transaction in local Drift DB, upsert a permanent `L0` local rule for that merchant, and fire **`POST /v1/feedback`** to deployed `core-api` (with scrubbed merchant key + HMAC contributor — zero PII).
4. **Read-Only Crypto Portfolio (`S08`) & Add Address (`S09`) + Pro Limit Hook**:
   - Implement `S08` matching `s08_crypto_portfolio.png`: fetches live balances via deployed `POST /v1/crypto/balances` and unit prices via `GET /v1/crypto/prices`, displays total valuation in Tomans & USD, **"فقط‌خواندنی"** ink stamp, and graceful stale-cache banner if upstream times out.
   - Implement `S09` (public address input + client format validation, zero private keys). When Free tier already has **1 tracked wallet**, tapping **"+ افزودن آدرس جدید"** opens **`c09` Pro Upgrade Modal** (monetization hook).

#### Verification & Definition of Done
- Unit tests verify: (a) PII scrubber strips card/IBAN/phone before network call (`INV-2`), (b) parser extracts exact `int64` Rials from Mellat/BluBank SMS, (c) `S03` confirmation persists `L0` rule and dispatches `POST /v1/feedback`.
- End-to-end manual run against deployed `CORE_API_BASE_URL`: triggering synthetic SMS creates a categorized row in `S04`, triaging in `S03` clears the `S02` banner and returns `200`/`202` from `/v1/feedback`, and `S08` renders real balances/prices from `/v1/crypto/*`.

---

### 4.8 Mohammad Amin Bahari — Ledger (`S04`), Transaction Detail (`S05`), Manual Entry (`S06`) & Pro Modal (`c09`)

#### Context for Agent
```text
You are working in the SmartFinance monorepo (/home/emmwhy/Projects/SmartFinance) on behalf of Mohammad Amin Bahari (Frontend Flutter engineer).
Read AGENTS.md, docs/design-system/DESIGN.md, docs/design-system/screens/s04_ledger_history.{html,png}, s05_transaction_detail_split.{html,png}, s06_manual_entry.{html,png}, c09_pro_plan_modal.{html,png}, and specs/008-ledger/.
Enforce INV-7 (int64 minor units only, zero floats) and exact Receipt Design System styling.
```

#### Tasks
1. **Implement Reusable Pro Plan / Monetization Hook Modal (`c09_pro_plan_modal`)** *(blocks Aria & Sepehr's Pro limit buttons)*:
   - Build `apps/mobile/lib/features/monetization/pro_upgrade_sheet.dart` matching Mohammad Yavari's approved `c09_pro_plan_modal.png`.
   - Accept a dynamic `triggerReason` parameter (e.g., *"شما به سقف ۲ کارت نسخه رایگان رسیده‌اید"*, *"ردیابی بیش از ۱ کیف پول رمزارز ویژه نسخه حرفه‌ای است"*, *"خروجی اکسل و جستجوی هوشمند ویژه نسخه حرفه‌ای است"*).
   - Display crisp Free vs. Pro comparison (`۹۹,۰۰۰ تومان/ماه`), Pro perks, and CTA button that shows a clean Receipt snackbar: *"درگاه پرداخت واقعی در اسپرینت ۴ فعال می‌شود — پلن Pro شما ثبت علاقه‌مندی شد"*.
2. **Implement Ledger History (`S04`) + Smart Search**:
   - Match `s04_ledger_history.png`: chronological transactions grouped by Jalali date headers (`امروز`, `دیروز`, etc.), category filter chips, instant local search by merchant/note, and optional smart-search toggle calling deployed `POST /v1/search/interpret` (gracefully falling back to local search if offline).
   - Add a subtle *"خروجی گزارش (Pro)"* button in the header that also triggers `pro_upgrade_sheet.dart` if needed during Q&A/demo.
3. **Implement Transaction Detail (`S05`) & Manual Entry (`S06`)**:
   - `S05` (`s05_transaction_detail_split.png`): Shows merchant, exact Toman amount, Jalali date/time, **Source Badge** (`پیامک بانکی` / `دستی`), **AI Provenance Box** (`سطح L3 • اطمینان ۹۴٪ • مدل ...`, directly proving `INV-6` on stage!), editable category (opens `M01`), and note field saved to Drift DB.
   - `S06` (`s06_manual_entry.png`): Clean numeric keypad entry (`هزینه` / `درآمد` / `انتقال`), account selector, category picker, saves directly into Drift DB so it immediately appears at the top of `S04` and updates `S02` Net Worth.

#### Verification & Definition of Done
- Widget tests pass for `pro_upgrade_sheet.dart`, `S04` date grouping & filtering, `S05` provenance rendering, and `S06` int-only validation (rejects zero/negative amounts).
- Static check confirms zero `double` usage in any money calculation across `apps/mobile/lib/features/ledger/` and `transaction/`.
- Tapping any Pro-gated action in `S07`, `S08`, or `S04` opens `ProUpgradeSheet` smoothly with zero overflow.

---

## 5. End-to-End Acceptance Gate ("Done Means Done")

Once **all 10 checkboxes** below pass against the **live deployed server**, 100% of demo tasks are complete:

- [ ] **1. Live Server Health**: `scripts/demo/smoke-check.sh https://<deployed-domain>` passes 7/7 from **both** university Wi-Fi and mobile hotspot.
- [ ] **2. Zero Public Internal Ports (`INV-4`)**: Only `nginx` (`80`/`443`) is reachable publicly; `ai-service`, `postgres`, `redis`, and `rabbitmq` are private.
- [ ] **3. Pre-Logged-In Launch**: Opening the demo APK (or Web build) lands directly on `S02` Dashboard for **«آرش محمدی»** with realistic Persian data (zero `test123`, zero login screens).
- [ ] **4. Live SMS Parse → Deployed AI Classify**: Triggering a realistic Persian bank SMS parses locally, scrubs PII (`INV-1`/`INV-2`), calls deployed `POST /v1/classify` → `ai-service`, returns provenance (`INV-6`), and appears immediately in `S04` + `S02`.
- [ ] **5. Review Queue → Deployed Feedback Persistence**: Triaging an ambiguous item in `S03` updates `S02` banner count, writes local `L0` rule, and persists an anonymized vote through `POST /v1/feedback` → Outbox → RabbitMQ → Postgres `ai.votes`.
- [ ] **6. Real Persistence Proof**: Closing and reopening the app (and querying Postgres `core.outbox_events` / `ai.classification_log` / `ai.votes` if asked in Q&A) preserves all changes.
- [ ] **7. Read-Only Crypto Live Valuation**: `S08` renders real balances/prices from deployed `/v1/crypto/balances` & `/v1/crypto/prices` with *"فقط‌خواندنی"* stamp and feeds into `S02` Net Worth.
- [ ] **8. Monetization Hook Visible in UX**: Tapping **"+ افزودن کارت جدید"** (`S07`) or **"+ افزودن آدرس جدید"** (`S08`) opens `c09` Pro Upgrade Modal (`۹۹,۰۰۰ تومان/ماه`) cleanly.
- [ ] **9. T-12h Freeze & Reset**: Tag `midterm-demo-v1` is deployed on the server at least 12 hours before class; `scripts/demo/reset-demo.sh` restores Arash's pristine demo state in `< 5 seconds`; a 90s emergency backup video is saved locally on the presentation laptop.
- [ ] **10. Presentation Rehearsal**: 3 timed full dry runs with Speakers 1–3 finish in **≤ 9:00**; all 8 members know their Q&A routing domains and keep answers under **25 seconds**.

---

## 6. Presentation Day Team Roster & Q&A Routing Matrix

| Role | Team Member(s) | Responsibility on Stage |
|---|---|---|
| **Speaker 1 (0:00–4:00)** | *(Assign Product/Biz lead)* | Problem, Narrow Target Persona, Freemium Business Model, Unit Economics & GTM |
| **Speaker 2 (4:00–7:30)** | *(Assign Demo narrator + optional silent driver)* | Real vs. Mock transparency + 3.5-min live "Arash" E2E walkthrough |
| **Speaker 3 (7:30–10:00)** | *(Assign Tech Lead — e.g., Mohammad Y. / Sadra)* | System & DB Architecture, Hybrid Cascade + Privacy Trade-off, Sprint 4–5 Roadmap |
| **Front-Row Q&A Owners (10:00–12:00)** | Mohammad Y. (`Money/DB/Crypto`), Sadra (`Go API/Outbox/Catalog`), Roham (`AI Cascade/pgvector/LLM`), Mahziar (`Docker/VPS/CI`), Amirhossein (`Auth/Flutter`), Sepehr (`SQLCipher/SMS/Review`), Aria (`UI Kit/Dashboard`), Mohammad Amin (`Ledger/Pro UX`) | Instant handoff when a question hits their module; answer in **`Direct Answer + 1 Fact (< 25s)`** |
