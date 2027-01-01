# SmartFinance: Software Architecture Document

| | |
|---|---|
| **Version** | 0.1 (draft for team review) |
| **Date** | 2026-10-18 |
| **Status** | Proposed |
| **Inputs** | Feasibility Study `FS-final-v2-fa` (2026-10-12), MVP screen set (receipt-style design system) |
| **Decision records** | [`adr/`](adr/README.md) |
| **C4 model** | [`c4/workspace.dsl`](c4/workspace.dsl) |

> The feasibility study (FS) says *what* we build and *why*. This document says *how the system is structured*, *which decisions shape it*, and *what we traded away for each one*. If the two disagree, the ADRs record the change and the reasoning behind it.

---

## Contents

1. [Introduction and goals](#1-introduction-and-goals)
2. [Architectural drivers](#2-architectural-drivers)
3. [Quality attribute scenarios](#3-quality-attribute-scenarios)
4. [System context](#4-system-context)
5. [Architectural principles and invariants](#5-architectural-principles-and-invariants)
6. [Container view](#6-container-view)
7. [Runtime scenarios](#7-runtime-scenarios)
8. [Component views](#8-component-views)
9. [Data architecture](#9-data-architecture)
10. [Integration contracts](#10-integration-contracts)
11. [Security and privacy architecture](#11-security-and-privacy-architecture)
12. [Deployment architecture](#12-deployment-architecture)
13. [Observability](#13-observability)
14. [Performance and scalability](#14-performance-and-scalability)
15. [Evolution and extension points](#15-evolution-and-extension-points)
16. [Architectural risks and accepted debt](#16-architectural-risks-and-accepted-debt)
17. [Ownership and team topology](#17-ownership-and-team-topology)
18. [Decision log](#18-decision-log)
19. [Open questions](#19-open-questions)
20. [Appendix A: FS traceability](#appendix-a-fs-traceability)
21. [Appendix B: Glossary](#appendix-b-glossary)

---

## 1. Introduction and goals

SmartFinance is a personal finance manager for Android. It records transactions automatically from bank SMS and bank-app notifications, categorizes them with a hybrid pipeline (deterministic rules → on-device knowledge → retrieval → cloud LLM), learns from user corrections, and shows read-only crypto holdings next to bank money. The promise to the user is **"zero manual entry"** and **"one view of all assets"**, delivered **without sending identifying financial data to the cloud**.

### 1.1 Architectural goals

Ranked. When two goals conflict, the higher one wins.

| # | Goal | Why it ranks here |
|---|------|-------------------|
| G1 | **Privacy by construction.** Identifying data never leaves the device. Server operators cannot reconstruct a user's card numbers, balances, or raw messages. | Reading SMS is the most sensitive permission on the platform. User trust and Google Play approval both depend on it. One leak ends the product. |
| G2 | **Correct financial data.** No lost SMS, no double counting, correct amounts and direction, ≥ 90 % correct categories without correction. | A finance app with wrong numbers is worse than none. |
| G3 | **Evolvability.** Bank SMS formats change. LLM providers come and go (sanctions are a real factor). Models improve. All of these must be changeable without an app release or a rewrite. | Template drift is the #1 technical risk in FS §9.1. |
| G4 | **Cost control.** Cloud LLM handles < 10 % of transactions, with hard spending caps. | Free-tier economics (FS §8.3). |
| G5 | **Operability.** Observable, self-healing, reproducible deploys. | Graded items in FS §11 (K8s, Prometheus/Grafana, Loki, backups, restart policies). |
| G6 | **Delivery within one semester by eight people.** | Hard constraint. It argues against accidental complexity. |

### 1.2 Non-goals (architecture level)

These follow from FS §2. The architecture deliberately has **no path** to support them:

- Signing transactions, holding private keys or seed phrases, moving money.
- iOS SMS ingestion (the platform does not allow it). The ingestion port lets iOS be added later through other sources.
- Investment or tax advice.

---

## 2. Architectural drivers

### 2.1 Functional drivers (MVP: FS §6.4)

| ID | Capability | Architecturally significant because |
|----|------------|-------------------------------------|
| F1 | Capture SMS and notifications, including while the app is killed | Background execution, durability, native code |
| F2 | Parse per-bank formats (amount, direction, merchant, time, card last-4, balance) | Formats change. Coverage target ≥ 95 %. |
| F3 | Hybrid categorization with confidence and a review queue | Spans device and cloud. Cost, privacy, accuracy. |
| F4 | Learn from corrections | Feedback loop. Personal vs global knowledge. |
| F5 | Dedupe SMS + notification, detect internal transfers | Correctness across two input channels |
| F6 | Ledger: search, edit, split | Local data model |
| F7 | App lock, encrypted local DB, transparency page, full delete | Security architecture |
| F8 | Dashboard: spend by category, monthly trend, net worth | Aggregation locus (device vs server) |
| F9 | Crypto read-only by public address, live prices | External rate-limited APIs, caching |
| F10 | Simple budgets with 80 % alert | Local scheduling |
| F11 | Admin: manage parser templates, anonymous quality metrics | Separate trust zone |

### 2.2 Quality attributes (priority order)

1. **Privacy and security** (G1)
2. **Correctness and accuracy** (G2)
3. **Evolvability and modifiability** (G3)
4. **Cost efficiency** (G4)
5. **Reliability and offline operation**
6. **Operability and observability** (G5)
7. **Performance**
8. **Scalability.** Expected load is small (§14.1). Over-optimizing for scale would hurt G6.

### 2.3 Constraints

| Type | Constraint | Source |
|------|-----------|--------|
| Technical | Flutter + native Kotlin. Go + Gin. PostgreSQL. Redis. RabbitMQ. gRPC internal, REST external. Docker, K8s. OTel + Prometheus + Grafana + Loki + Tempo. | FS §7.2 |
| Platform | Android only. Google Play restricts SMS permissions to approved use cases. A sideloaded APK is acceptable for the course demo. | FS §7.3 |
| Regulatory / geo | Iranian banks: Persian SMS, Jalali dates, IRR. Sanctions may block LLM and crypto providers or require proxies. | FS §9.4 |
| Organizational | 8 engineers, uneven skills, one semester, heavy use of coding agents with mandatory human review | FS §9.2, §12 |
| Course | Optional items #37–#45 (K8s, monitoring, backups, multi-stage builds, centralized logging, restart policies, backend performance) must be demonstrable | FS §11 |

---

## 3. Quality attribute scenarios

Each scenario follows the SEI format (source → stimulus → environment → response → measure). Each one is testable, and §13 lists the metric that proves it.

| ID | QA | Stimulus and environment | Response | Measure |
|----|----|--------------------------|----------|---------|
| QA-1 | Privacy | An operator with full access to the DB, logs, and backups tries to recover a user's card number, balance, or raw SMS. | Nothing is there to recover. | Automated PII scanner over staging DB dumps, logs, and LLM call logs finds **0** card numbers (Luhn), IBANs (`IR` + 24 digits), phone numbers, or raw SMS bodies. |
| QA-2 | Evolvability | In production, Bank X changes its SMS format. | An alert fires. A new template is published without an app release. Devices pick it up. | Alert ≤ 1 h after unparsed rate passes 5 % for that bank. Template live ≤ 1 working day. Devices updated ≤ 24 h after publish. |
| QA-3 | Reliability | An SMS arrives while the app is killed and the device is offline. A matching push notification arrives too. | The message is captured durably and processed later. The two inputs merge into one transaction. | **0** lost messages in a 1000-message soak test. Dedupe precision ≥ 99 % on the labeled set. |
| QA-4 | Cost | A new user backfills 6 months of SMS (≈ 360 transactions). | Most items resolve on device or from cache. Only the long tail reaches the LLM. | ≤ 10 % of items reach the LLM. Cost ≤ $0.01 per onboarding. A global daily budget breaker trips at 100 % of budget. |
| QA-5 | Accuracy | The golden labeled set is run through the full cascade. | Predictions are calibrated. High-confidence ones are auto-accepted; the rest go to review. | ≥ 90 % correct without correction. Auto-accepted precision ≥ 97 %. |
| QA-6 | Availability | The LLM provider is unreachable (outage or sanctions). | The cascade still answers from lower levels. Unresolved items go to the review queue. No error reaches the user. | Circuit breaker opens ≤ 30 s. Classify RPC error rate stays < 1 %. |
| QA-7 | Performance | 100 k MAU. A synced user opens the web or admin dashboard. | Monthly summary comes from rollups and cache. | p95 < 300 ms. Interactive classify p95 < 1.5 s. |
| QA-8 | Privacy | A user requests full deletion. | Local data becomes unreadable at once. Server data is deleted. Encrypted free-text fields in backups become unreadable. | Local: immediate (key destroyed). Server rows: ≤ 24 h. Backups: free text immediately (crypto-shredding), all traces ≤ backup retention (7 days). |
| QA-9 | Deployability | A `core-api` pod is killed during load. | The other replica serves traffic and K8s replaces the pod. | No failed requests beyond in-flight ones. New pod Ready ≤ 30 s. |
| QA-10 | Testability | A PR changes a prompt, model, or threshold. | The eval suite runs in CI. | Merge is blocked if accuracy drops > 1 pp or LLM-call rate rises > 2 pp. |

---

## 4. System context

```mermaid
flowchart LR
  user(["End user"])
  admin(["Admin / Support"])
  bank["Banks<br/>send SMS and app notifications"]
  os["Android OS<br/>SMS broadcast, NotificationListener"]

  subgraph sf["SmartFinance"]
    app["Android app<br/>Flutter + Kotlin"]
    cloud["SmartFinance cloud<br/>core platform + AI service"]
    adminweb["Admin web<br/>Flutter Web"]
  end

  llm["LLM providers<br/>hosted API or self-hosted"]
  crypto["Crypto data providers<br/>CoinGecko, Alchemy or Moralis, BTC explorer"]

  bank -- "SMS, notifications" --> os
  os -- "broadcasts" --> app
  user -- "uses" --> app
  app -- "HTTPS REST, scrubbed data only" --> cloud
  admin -- "uses" --> adminweb
  adminweb -- "HTTPS REST" --> cloud
  cloud -- "scrubbed merchant text" --> llm
  cloud -- "public addresses, price queries" --> crypto
```

**Trust boundaries.** There are three:
1. **The device.** This is the only place where raw messages, account numbers, and balances exist.
2. **The SmartFinance cloud.** It sees pseudonymous, scrubbed data. For users who opt into sync, it also holds a replica of canonical transactions (§9).
3. **Third parties.** They see only what is needed for a single request: merchant text for the LLM, public addresses for crypto providers.

---

## 5. Architectural principles and invariants

### 5.1 Principles

- **P1 Local-first.** The device is the system of record. The cloud adds value (knowledge, cheap compute, sync) but is never required for core function. → [ADR-0001](adr/0001-local-first-device-as-system-of-record.md)
- **P2 Push intelligence to the edge, escalate by uncertainty.** Every classification starts on device and escalates only when confidence is insufficient. Cost and privacy exposure both scale with escalation depth. → [ADR-0005](adr/0005-hybrid-classification-cascade.md)
- **P3 Knowledge as data, not code.** Parser templates, the category taxonomy, the merchant dictionary, prompts, and thresholds are versioned artifacts. They are distributed and changed without a release. → [ADR-0006](adr/0006-parser-templates-as-versioned-data.md)
- **P4 Contract-first boundaries.** Teams integrate through OpenAPI and protobuf specs that are versioned and checked in CI, not through shared code or shared tables. → [ADR-0012](adr/0012-contract-first-rest-external-grpc-internal.md)
- **P5 As simple as the load allows.** Separate deployables only where runtime, scaling, or failure profile truly differ. → [ADR-0003](adr/0003-modular-monolith-plus-ai-service.md)
- **P6 Secure by default, privacy by architecture.** A privacy promise is enforced by what the system *can* do (APIs, schemas, key placement), not by policy text alone.

### 5.2 Invariants

These are hard rules. Every design review checks them, and where possible a test or CI check enforces them.

| ID | Invariant | Enforced by |
|----|-----------|-------------|
| INV-1 | Raw SMS and notification text never leaves the device. | No API accepts a raw body. Scrubber runs before every network call. Masked skeletons are sent only with per-sample consent. |
| INV-2 | Account and card numbers, IBANs, balances, and person names are removed before any network call. The AI service runs a second PII gate. | Device scrubber + `ai` PII gate + QA-1 scanner in CI |
| INV-3 | Server copies are replicas. They can be deleted or rebuilt without loss of core function. | Device-only mode is the default and is fully functional. |
| INV-4 | Clients talk only to `core-api`. The AI service has no public ingress. | K8s NetworkPolicy, no Ingress for `ai-*` |
| INV-5 | Each service owns its data. No service reads another service's schema. | Separate Postgres roles per schema, no cross-schema grants |
| INV-6 | Every prediction carries provenance: `{level, model_id, prompt_version, confidence}`. | Proto field is `required` by convention and validated |
| INV-7 | Money is an `int64` in minor units (rial) plus an ISO 4217 code. Floating point is never used for money. | Shared `Money` type in each codebase, lint rule |
| INV-8 | No component accepts, stores, or transmits a seed phrase or private key, and none can sign. | Client input guard (BIP-39 word list, 64-hex, WIF patterns → reject; see the *Add Wallet: rejected key* screen), no signing libraries in dependency graph |
| INV-9 | Admin APIs cannot return per-user financial content. | Admin API surface only has aggregate and template endpoints. Separate audience in JWT. |
| INV-10 | Contracts are backward compatible within a major version. | `buf breaking`, `oasdiff` in CI |

---

## 6. Container view

```mermaid
flowchart TB
  subgraph device["Android device: trust zone 1"]
    capture["Capture adapter<br/>Kotlin: SmsReceiver, NotificationListener"]
    inbox[("Raw inbox<br/>encrypted, append-only")]
    engine["App core<br/>Dart: parser, scrubber, dedupe,<br/>local cascade, ledger, budgets"]
    localdb[("Local DB<br/>drift + SQLCipher")]
    ui["UI<br/>Flutter"]
    capture --> inbox
    inbox --> engine
    engine <--> localdb
    ui <--> engine
  end

  subgraph k8s["Kubernetes cluster: trust zone 2"]
    ingress["Ingress<br/>TLS, routing"]
    coreapi["core-api<br/>Go + Gin, modular monolith"]
    coreworker["core-worker<br/>Go: consumers, schedulers, outbox relay"]
    aiapi["ai-api<br/>Python: gRPC classify"]
    aiworker["ai-worker<br/>Python: batch, feedback, induction"]
    adminweb["admin-web<br/>static Flutter Web"]
    pg[("PostgreSQL<br/>schema core, schema ai + pgvector")]
    redis[("Redis<br/>cache, rate limits, idempotency")]
    mq[["RabbitMQ<br/>topic exchange sf.events"]]
  end

  ext["External: LLM providers, crypto providers"]

  engine -- "REST/JSON v1" --> ingress
  ingress --> coreapi
  ingress --> adminweb
  coreapi -- "gRPC, deadline 3s" --> aiapi
  coreapi --> pg
  coreapi --> redis
  coreworker --> pg
  coreworker <--> mq
  coreapi -. "outbox" .-> pg
  aiapi --> pg
  aiapi --> redis
  aiworker --> pg
  aiworker <--> mq
  aiapi --> ext
  aiworker --> ext
  coreworker --> ext
```

### 6.1 Container responsibilities

| Container | Tech | Responsibility | Does **not** do |
|-----------|------|----------------|-----------------|
| Capture adapter | Kotlin | Receive SMS and notifications. Filter by known bank sender IDs and packages. Write to the encrypted raw inbox. Schedule processing. | Parsing or business logic. It is kept minimal and dumb ([ADR-0014](adr/0014-thin-native-capture-dart-owns-logic.md)). |
| App core | Dart | Parse with the template bundle. Scrub. Dedupe. Match transfers. Run the local classification cascade. Own the ledger, budgets, local insights, and sync client. | Calling the AI service directly |
| `core-api` | Go + Gin | Device identity and auth. Distribute catalogs (templates, taxonomy, merchant dictionary). Classification gateway (rate limit, quota, fan-out to AI). Opt-in sync replica. Dashboard for synced users. Crypto proxy. Admin. Audit. | ML, prompt logic, storing raw text |
| `core-worker` | Go (same codebase, different `cmd/`) | Outbox relay. RabbitMQ consumers (classification results, template proposals, deletions). Scheduled jobs (price refresh, rollups). | Serving HTTP |
| `ai-api` | Python, gRPC | Synchronous classification cascade levels L4–L5. Dictionary delta serving. Second PII gate. LLM gateway. | Knowing who the user is ([ADR-0004](adr/0004-ai-service-in-python.md)) |
| `ai-worker` | Python | Batch classification jobs. Feedback aggregation and global promotion. Template induction. Scheduled eval runs. | |
| `admin-web` | Flutter Web, static | Template review and publishing. Proposal queue. Quality dashboards. | Viewing user content (INV-9) |
| PostgreSQL | 16 + pgvector | `core` schema (owned by core) and `ai` schema (owned by AI), with role isolation | |
| Redis | 7 | Cache, token-bucket rate limits, idempotency keys, LLM response cache (separate key prefix per owner) | Being the source of truth for anything |
| RabbitMQ | 3.13 | Async work and domain events with at-least-once delivery, retry queues, and DLQ | |

### 6.2 Why this split

A full microservice split (ledger, budget, crypto, template, and auth services) was rejected. The expected load fits one modest Go process with room to spare (§14.1). Splitting would add distributed transactions, more contracts, and more ops for no quality gain.

The AI boundary *is* real, for four reasons:
- **Different runtime and language ecosystem.** Python ML stack, embedding models.
- **Different scaling and failure profile.** Seconds-long LLM latency, provider outages, cost risk.
- **Different change cadence.** Prompts and models change weekly, the API rarely.
- **Different owner.**

So the boundary falls exactly where those differences are. See [ADR-0003](adr/0003-modular-monolith-plus-ai-service.md).

---

## 7. Runtime scenarios

Classification levels follow the single source of truth defined in [`docs/architecture/data-model.md` §6](data-model.md#6-enumerations-single-source): `user_rule` (L0), `deterministic` (L1), `dictionary` (L2), `cache`, `retrieval` (L4), `llm`, `manual`, and `none`.

### 7.0 Phone OTP login & token refresh

```mermaid
sequenceDiagram
  autonumber
  actor U as User
  participant APP as Mobile App
  participant API as core-api
  participant RL as Redis
  participant SMS as SMS Gateway

  U->>APP: enter phone number & solve CAPTCHA
  APP->>API: POST /v1/auth/otp/request {phone, captcha_token}
  alt CAPTCHA missing or invalid
    API-->>APP: 422 Unprocessable Entity (captcha-required / captcha-invalid)
  else rate-limited (GCRA)
    API-->>APP: 429 Too Many Requests (Retry-After)
  else allowed
    API->>RL: store OTP hash (TTL 2 min, max attempts=5)
    API-)SMS: send 6-digit OTP
    API-->>APP: 202 Accepted
    U->>APP: enter 6-digit OTP
    APP->>API: POST /v1/auth/otp/verify {phone, code, device_key}
    alt wrong code
      API-->>APP: 401 Unauthorized {remaining_attempts}
    else valid code
      API-->>APP: 200 OK {access_token (EdDSA), refresh_token}
    end
  end
  opt access_token expired
    APP->>API: POST /v1/auth/refresh {refresh_token}
    alt refresh token reuse detected
      API->>RL: revoke entire refresh token family
      API-->>APP: 401 Unauthorized (re-auth required)
    else valid rotation
      API-->>APP: 200 OK {new_access_token, new_refresh_token}
    end
  end
```

### 7.1 SMS capture → transaction (happy path & parse fallback, fully on device)

```mermaid
sequenceDiagram
  autonumber
  participant OS as Android OS
  participant CAP as Capture adapter (Kotlin)
  participant INB as Raw inbox
  participant WM as WorkManager
  participant ENG as App core (Dart)
  participant DB as Local DB

  OS->>CAP: SMS_RECEIVED (sender, body)
  CAP->>CAP: sender in bank allowlist?
  alt not allowlisted
    CAP-->>OS: drop (ignore non-bank SMS)
  else allowlisted
    CAP->>INB: append {id=hash(sender, body, ts), sender, body, ts}
    CAP-)WM: enqueue unique work "process-inbox"
    WM-)ENG: start headless engine, drain inbox
    ENG->>ENG: match template bundle v42, extract fields
    alt template matched
      ENG->>ENG: dedupe against notifications within 3 min
      ENG->>ENG: local cascade (user_rule, deterministic, dictionary, see data-model.md §6)
      ENG->>DB: insert transaction (category, confidence, level, status=auto)
    else parse failure
      ENG->>ENG: generic fallback (extract amount & direction only)
      ENG->>DB: insert transaction (status=needs_review, level=none)
    end
    ENG->>INB: mark processed (idempotent)
  end
```

Notes:
- Capture is **at-least-once**. The inbox key is a content hash, so a re-delivered SMS is a no-op. Processing is idempotent.
- The transaction shows up in the ledger **immediately**, even if classification later escalates to the cloud. Classification never blocks ingestion.

### 7.2 Cascade miss → cloud classification

```mermaid
sequenceDiagram
  autonumber
  participant ENG as App core
  participant API as core-api
  participant RL as Redis
  participant AI as ai-api
  participant LLM as LLM provider

  ENG->>ENG: local cascade (user_rule/deterministic/dictionary) confidence below threshold
  ENG->>ENG: build scrubbed item (merchant text, direction, amount bucket, bank, channel)
  ENG->>API: POST /v1/classify (batch up to 50, Idempotency-Key)
  API->>RL: rate limit + daily quota check (device id)
  alt rate-limited or quota exceeded
    API-->>ENG: 429 Too Many Requests (keep needs_review)
  else allowed
    API->>AI: Classify(items) over gRPC, deadline 3s
    AI->>AI: PII gate, normalize merchant
    AI->>RL: cache lookup (normalized merchant, taxonomy v, prompt v)
    alt cache hit
      AI-->>API: predictions (level=CACHE)
    else miss
      AI->>AI: retrieval (kNN over labeled merchants, see data-model.md §6)
      opt retrieval confidence below threshold and budget available
        AI->>LLM: constrained JSON, enum of category ids, few-shot from neighbors
        LLM-->>AI: category id
        AI->>AI: validate, calibrate, cache
      end
      AI-->>API: predictions with provenance
    end
    API-->>ENG: predictions
    ENG->>ENG: confidence at least t_auto then status auto, else needs_review
  end
```

If `ai-api` times out or the circuit is open, `core-api` returns `UNAVAILABLE` for those items. The device keeps them `needs_review` with the best local guess and retries with backoff. The user sees "suggested" rather than an error (QA-6).

### 7.3 Onboarding backfill (asynchronous)

Six months of history is a burst of 300–1000 items. It goes through the async path so it doesn't hold HTTP connections open or bypass cost controls.

```mermaid
sequenceDiagram
  autonumber
  participant ENG as App core
  participant API as core-api
  participant PG as Postgres core
  participant MQ as RabbitMQ
  participant DLQ as Dead-Letter Queue
  participant AIW as ai-worker

  ENG->>ENG: dedupe merchants locally (360 txns to about 80 merchants)
  ENG->>API: POST /v1/classify/jobs (80 items)
  API->>PG: insert job + outbox event in one transaction
  API-->>ENG: 202 Accepted {job_id}
  PG-)MQ: outbox relay publishes classify.job.requested
  MQ-)AIW: consume
  alt cascade succeeds
    AIW->>AIW: cascade per item, singleflight across users
    AIW-)MQ: classify.job.completed
    MQ-)API: core-worker consumes, stores results (TTL 72h)
    ENG->>API: GET /v1/classify/jobs/{id} (poll with backoff)
    API-->>ENG: results
  else job failure (transient / poison message)
    AIW-)MQ: nack -> retry with backoff (up to 3 attempts)
    opt retries exhausted
      MQ-)DLQ: route to classify.dlq for operator inspection
      API-->>ENG: GET /v1/classify/jobs/{id} -> status=failed (device keeps local guess)
    end
  end
```

### 7.4 Correction → personal rule → global knowledge

```mermaid
sequenceDiagram
  autonumber
  actor U as User
  participant ENG as App core
  participant API as core-api
  participant MQ as RabbitMQ
  participant AIW as ai-worker
  participant KB as ai schema

  U->>ENG: change category of "SNAPP*TRIP" to Transport
  ENG->>ENG: upsert user rule (merchant key to Transport), re-label matching history
  alt user consented to improve the model
    ENG->>API: POST /v1/feedback {merchant_text, from, to, level, model_id, prompt_version}
    API-)MQ: feedback.submitted {contributor = HMAC(user_id)}
    MQ-)AIW: consume
    AIW->>KB: append vote (merchant key, category, contributor)
    AIW->>AIW: promote if votes from at least 5 distinct contributors and 80 percent agreement
    AIW->>KB: dictionary entry v+1, bump dictionary version
  else no consent
    ENG-->>U: personal rule saved locally only (zero network calls)
  end
```

Design choices:
- **Personal rules win over global knowledge** and live on the device (`user_rule`, L0; see [`data-model.md` §6](data-model.md#6-enumerations-single-source)). The cloud never needs them.
- **Global promotion needs k-anonymity** (k = 5 distinct contributors) and a majority. This blocks single-user poisoning and keeps any one person's habits out of global knowledge. Conflicts go to the admin queue.

### 7.5 Unknown SMS format → template induction

```mermaid
sequenceDiagram
  autonumber
  participant ENG as App core
  participant API as core-api
  participant MQ as RabbitMQ
  participant AIA as ai-api
  participant AIW as ai-worker
  actor A as Admin
  participant ADM as admin-web

  ENG->>ENG: no template matched, generic fallback extracts amount and direction, status needs_review
  ENG->>ENG: build masked skeleton (digits to typed placeholders, names masked)
  ENG->>ENG: show preview, request user consent for this sample
  break user declines consent
    ENG-->>ENG: keep local transaction only, do not send sample
  end
  ENG->>API: POST /v1/catalog/skeletons {sender_id, skeleton, bundle_version} (+ daily POST /v1/catalog/parse-stats)
  API->>API: core PII gate check (skeleton-vectors) & rate limit (20/day/device)
  alt PII gate rejection
    API-->>ENG: 422 Unprocessable Entity (pii-detected, sample discarded)
  else clean skeleton
    API->>AIA: SubmitSkeletons (contributor HMAC)
    AIA->>AIA: second PII gate, then cluster by bank and shape key
    AIW->>AIW: pick clusters with k >= 3 distinct contributors
    AIW->>AIW: LLM says what the samples do not show (transaction or not, direction, merchant)
    AIW->>AIW: build RE2-safe regex + field map from the samples, validate on cluster
    AIW-)MQ: template.proposed
    MQ-)API: core-worker template_proposed_consumer stores core.template_proposals (processed_events idempotent)
    A->>ADM: GET /admin/v1/proposals & GET .../samples
    A->>ADM: edit draft -> POST /admin/v1/template-drafts/{id}/test (RE2 + fixture diff)
    A->>ADM: POST /admin/v1/bundles:publish {draft_id, totp} (catalog_publisher permission)
    API-->>ADM: 200 OK {bundle_version, signature}
    ENG->>API: GET /v1/catalog/templates?since=42
    API-->>ENG: delta + signature
  end
```

The device extracts the user's own transaction locally with a generic fallback parser. The cloud only learns the **structure** of the format, never the values (INV-1). Implemented endpoints in `core-api` (`CatalogTelemetryController`, `AdminStudioController`, `AdminProposalsController`) enforce the core PII gate, daily per-device quotas, RE2 safety, 2 KB pattern limits, TOTP step-up on publish, and INV-9 content isolation; `core-worker` consumes `template.proposed` idempotently via `core.processed_events`.

### 7.6 Opt-in sync

- Records have device-generated UUIDv7 IDs and a per-record `version` plus `updated_at`. The device pushes change batches (`POST /v1/sync/push`, idempotent) and pulls by cursor (`GET /v1/sync/pull?cursor=`).
- MVP conflict policy is **last-writer-wins per record**. That is acceptable because the MVP has a single writer: one phone, with web read-only. Multi-writer sync is deferred ([ADR-0013](adr/0013-web-scope-mvp.md)).

```mermaid
sequenceDiagram
  autonumber
  participant APP as Mobile App
  participant API as core-api
  participant PG as Postgres core

  APP->>API: POST /v1/sync/push {records (envelope-encrypted), Idempotency-Key}
  alt rate-limited
    API-->>APP: 429 Too Many Requests (Retry-After backoff)
  else clock skew exceeds bound
    API-->>APP: 422 Unprocessable Entity (clock-skew)
  else valid batch
    API->>PG: RunInTx (REPEATABLE READ): LWW upsert + monthly_rollups
    opt stale record in batch (older updated_at/version)
      PG-->>API: keep newer server row (no overwrite)
    end
    API-->>APP: 200 OK {applied, skipped_stale, cursor}
  end
  APP->>API: GET /v1/sync/pull?cursor={c}
  API->>PG: query changes > cursor (scoped to user_id)
  API-->>APP: 200 OK {records, next_cursor, has_more}
```

### 7.7 Account deletion

1. The device destroys its SQLCipher key in the Keystore. Local data is unreadable at once.
2. The device calls `DELETE /v1/me`.
3. `core-api` deletes the user's DEK. All envelope-encrypted fields (in live DB *and* backups) become unreadable.
4. `core-api` deletes the user's rows and emits `user.deleted`.
5. `ai-worker` deletes votes where `contributor = HMAC(user_id)`. Already-promoted global entries stay, because they are k-anonymous aggregates. The transparency page says so.
6. Backups age out within the retention window (7 days).

```mermaid
sequenceDiagram
  autonumber
  actor U as User
  participant APP as Mobile App
  participant API as core-api
  participant PG as Postgres (core + user_keys)
  participant MQ as RabbitMQ
  participant AIW as ai-worker

  U->>APP: confirm full deletion
  APP->>APP: set shred_in_progress, close Drift, delete SQLCipher DB & Keystore key
  alt device online
    APP->>API: DELETE /v1/me
    API->>PG: UoW: DeletionRegistry.RunAll + delete core.user_keys + outbox user.deleted
    PG-)MQ: outbox relay publishes user.deleted {contributor_hmac}
    MQ-)AIW: delete contributor votes (idempotent)
    API-->>APP: 204 No Content
    APP->>APP: clear shred_in_progress
  else device offline
    APP->>APP: set pending_deletion=true, wipe local data immediately
    Note over APP,API: On next reconnect, retry DELETE /v1/me or DELETE /v1/devices/me?delete_linked_user=true
  end
```

See [ADR-0008](adr/0008-envelope-encryption-and-crypto-shredding.md).

### 7.8 Crypto balances

1. The device sends addresses **in the request body** (never in URLs, which leak into logs) to `POST /v1/crypto/balances`.
2. `core-api` checks Redis (key = `sha256(chain:address)`, TTL 5 min). On a miss it calls the provider through a per-provider token bucket with request coalescing (singleflight).
3. Prices are refreshed every 60 s by a `core-worker` scheduled job and served from cache.
4. For device-only users, no address-to-user mapping is persisted.
5. Net worth is computed **on the device**.

### 7.9 Template induction → admin publish

```mermaid
sequenceDiagram
  autonumber
  participant AIW as ai-worker
  actor A as Admin
  participant ADM as admin-web
  participant API as core-api
  participant AI as ai-api
  participant PG as Postgres core

  AIW->>AIW: cluster masked unparsed skeletons
  alt cluster size k < 3
    AIW-->>AIW: hold in induction queue (await more distinct contributors)
  else k >= 3
    AIW->>AIW: LLM reads the samples, template is built from them, validate fixtures, RE2-safe lint
    AIW-)API: propose template via template.proposed
  end
  A->>ADM: open template studio & review proposal
  ADM->>API: GET /admin/v1/proposals/{id}/samples
  alt ai-api unavailable
    API-->>ADM: 503 Service Unavailable
  else ai-api healthy
    API->>AI: GetProposalSamples(id)
    AI-->>API: masked sample skeletons
    API-->>ADM: 200 OK {samples}
    A->>ADM: approve & publish with TOTP
    ADM->>API: POST /admin/v1/templates/publish {draft_id, totp}
    API->>PG: insert immutable template_bundle v+1 (signed) + audit_log
    API-->>ADM: 200 OK {bundle_version}
  end
```

---

## 8. Component views

### 8.1 Mobile app

Feature-first Clean Architecture. Domain logic is pure Dart and unit-testable without a device. For the complete, detailed 15-screen UI inventory, see [`docs/features-and-scope.md`](../features-and-scope.md#4-complete-screen-inventory-15-mobile-screens--admin-web).

```mermaid
flowchart TB
  subgraph presentation["Presentation"]
    screens["15 Screens: Onboarding, Dashboard, Ledger, Detail/Split,<br/>Manual Entry, Review Sheet, Crypto, Budget, Spaces, Transparency..."]
    state["State: one library, chosen by FE team"]
  end
  subgraph domain["Domain: pure Dart"]
    uc["Use cases"]
    model["Entities: Transaction, Money, Category,<br/>Rule, Budget, Wallet"]
    ports["Ports: SourcePort, ClassifierPort,<br/>CatalogPort, SyncPort, CryptoPort"]
  end
  subgraph pipeline["Ingestion pipeline: domain services"]
    parser["Template parser"]
    fallback["Generic fallback parser"]
    scrub["Scrubber"]
    dedupe["Deduplicator + transfer matcher"]
    cascade["Local cascade L0 to L2"]
  end
  subgraph data["Data and adapters"]
    drift["drift + SQLCipher repositories"]
    apic["API client, generated from OpenAPI"]
    chan["Platform channel to capture adapter"]
    ks["Keystore and secure storage"]
  end
  screens --> state --> uc
  uc --> model
  uc --> pipeline
  uc --> ports
  ports -.implemented by.-> data
```

Key components:

| Component | Notes |
|-----------|-------|
| **SourcePort** | Implementations: `SmsSource`, `NotificationSource`, `ManualSource`, later `CsvImportSource` and `EmailSource`. This is the seam for the Play-policy fallback (notifications only) and for any future iOS work. |
| **Template parser** | Runs a signed, versioned template bundle (§9.4). Pure function `(sender, body, bundle) → ParsedFields or NoMatch`. Table-driven tests use each template's fixtures. |
| **Generic fallback parser** | Heuristics: amount near a currency keyword, direction keywords (برداشت / واریز), Jalali date patterns. It always produces `needs_review`. |
| **Scrubber** | Strips digit runs (≥ 6), Luhn-valid numbers, `IR…` IBANs, balance clauses, and known name patterns. The **only** producer of outbound payloads (§11.3). |
| **Deduplicator** | Fingerprint is `(bank, direction, amount, card_last4?)` with a ±3 min window, across SMS and notification channels. |
| **Transfer matcher** | A debit and a credit of the same amount between two of the user's own accounts within 10 min become `transfer_group_id`. Excluded from spend. |
| **Local cascade** | L0 user rules → L1 deterministic type rules (ATM → Cash, fee → Bank fees, salary pattern → Income) → L2 dictionary snapshot. Returns calibrated confidence. |
| **Catalog updater** | Daily (and on app start) delta-pull of templates, taxonomy, and dictionary. Checks the Ed25519 signature before applying. |
| **Insights** | Budget checks, 80 % alerts, and the weekly digest are computed **locally** and shown as local notifications. No server is involved. |

### 8.2 `core-api` and `core-worker` (Go)

A Layered Clean Architecture backend service with distinct entrypoints. For full implementation details, layer boundaries, and runtime patterns, see the authoritative [Backend Architecture Guide](backend-architecture.md).

```
services/core/
  cmd/
    api/            # HTTP server entrypoint (Gin)
    worker/         # MQ consumers, schedulers, outbox relay entrypoint
    migrate/        # schema migrations (golang-migrate CLI runner)
  internal/
    domain/         # Core business entities, value objects (Money), repository & service ports
    usecase/        # Application business logic (identity, catalog, classify, sync, crypto, admin)
    infrastructure/ # Postgres (GORM + UnitOfWork), Redis, RabbitMQ outbox/consumer, gRPC AI client
    presentation/   # Gin HTTP controllers (Receive[T] / Respond[T]), middleware, RFC 7807 errors
    kernel/         # Shared primitives: Money (int64 minor units), UUIDv7, Clock
  wire/             # Google Wire compile-time DI (wire_api.go, wire_worker.go)
  api/openapi.yaml  # source of truth for REST
```

Rules:
- Standard Clean Architecture: `domain` defines core models and interfaces with zero external dependencies; `usecase` orchestrates business logic; `infrastructure` implements storage and messaging; `presentation` serves HTTP. For deep layer rules, see [Backend Architecture Guide](backend-architecture.md).
- Writes that must emit events use the **transactional outbox**: the domain row and the outbox row commit in one Postgres transaction, and the `core-worker` relays them to RabbitMQ via `SELECT ... FOR UPDATE SKIP LOCKED` ([ADR-0007](adr/0007-sync-grpc-plus-async-rabbitmq-with-outbox.md)).
- Concurrency & Queue isolation: `core-worker` is the dedicated consumer/publisher managing RabbitMQ connections, protecting `core-api`'s HTTP latency from async workload spikes.
- Architecture Guard: Automated AST linter (`tests/archtest/arch_test.go`) enforces layer boundaries and bans floating-point currency in CI.

### 8.3 AI service (Python)

```mermaid
flowchart LR
  subgraph aiapi["ai-api and ai-worker"]
    grpc["gRPC servicers<br/>Classifier, Knowledge"]
    consumers["MQ consumers<br/>jobs, feedback, samples"]
    gate["PII gate"]
    norm["Normalizer<br/>Persian text, merchant keys"]
    orch["Cascade orchestrator"]
    subgraph levels["Levels"]
      cache["Prediction cache"]
      dict["Dictionary exact"]
      knn["Retriever kNN<br/>pgvector"]
      llmstage["LLM stage"]
    end
    calib["Calibrator"]
    gw["LLM gateway<br/>router, budget, breaker, cache"]
    prompts["Prompt registry<br/>versioned in git"]
    learn["Feedback aggregator<br/>and promoter"]
    induce["Template inducer"]
  end
  providers["Provider adapters<br/>OpenAI-compatible, self-hosted vLLM or Ollama"]
  grpc --> gate --> norm --> orch
  consumers --> orch
  consumers --> learn
  consumers --> induce
  orch --> cache
  orch --> dict
  orch --> knn
  orch --> llmstage
  llmstage --> gw
  llmstage --> prompts
  induce --> gw
  orch --> calib
  gw --> providers
```

| Component | Design |
|-----------|--------|
| **Normalizer** | Unify Arabic/Persian letters (ي→ی, ك→ک), normalize ZWNJ, convert Persian digits to ASCII, strip terminal and branch codes and trailing IDs, lowercase Latin. The output is the **merchant key**, the join key for every knowledge level. |
| **PII gate** | Defense in depth for INV-2. Detects card numbers, IBANs, phone numbers, account numbers, e-mail addresses, any number of ten digits or more, and names in the places where the scrubbers mask one. It **blocks and never repairs**: a hit means the device and core-api both missed something, so the text is not classified, stored, or sent on (`pii_gate_blocked` on the prediction, `INVALID_ARGUMENT` for a query). Hits are counted by stage and kind and never logged in clear. |
| **Cascade orchestrator** | Chain of strategies. Each returns `(category_id, raw_score, evidence)`. The first level whose **calibrated** confidence ≥ `t_auto` wins. Otherwise the best suggestion is returned with `needs_review`. Thresholds live in config and are hot-reloadable. |
| **Retriever (L4)** | Multilingual sentence-embedding model, small and CPU-friendly, self-hosted in the container. Nearest neighbors over labeled merchant keys in `pgvector` (HNSW). The score combines similarity and neighbor agreement. |
| **LLM stage (L5)** | RAG prompt: taxonomy (ids + Persian/English labels), top-k neighbors as few-shot examples, scrubbed item. **Structured output constrained to an enum of category ids.** Temperature 0. Schema-validated; one retry, then fall back. SMS-derived text is treated strictly as data (prompt-injection posture, §11.4). |
| **LLM gateway** | Provider-agnostic interface ([ADR-0010](adr/0010-provider-agnostic-llm-gateway.md)): routing (primary → secondary → self-hosted), timeouts, circuit breaker, per-device and global daily budgets, token and cost accounting, response cache keyed by `(merchant_key, taxonomy_v, prompt_v, model_id)`, **request coalescing** so concurrent identical merchants trigger one call. |
| **Calibrator** | Isotonic regression per level, fit on the validation split. It makes thresholds mean the same thing across levels and model versions (QA-5). |
| **Feedback aggregator** | Votes keyed by `(merchant_key, category, contributor_hmac)`. Promotion rule as in §7.4. Every promotion is versioned and reversible. |
| **Template inducer** | Gates masked skeletons a second time and clusters them by bank and shape key (the bank's wording, the meaning of each number, the line breaks). Builds the regex with named groups and the field map from the samples, and asks the LLM only what they do not show: whether money moved, which way, and which text is the merchant. An answer that contradicts the wording gives no template. Validates on cluster members. Lints for RE2-safe constructs (no backreferences or nested quantifiers, so no ReDoS). Emits a proposal; it **never publishes on its own**. |
| **Eval harness** | `evals/` holds the golden set (synthetic + anonymized consented samples), runners, and reports. Metrics: accuracy, macro-F1, coverage at `t_auto`, precision of auto-accepted, LLM-call rate, cost per 1k, p95 latency. Runs in CI as a merge gate (QA-10) and nightly against current providers. |

```
services/ai/
  src/smartfinance_ai/
    api/          # gRPC servicers (generated stubs in gen/)
    pipeline/     # orchestrator + levels
    normalization/
    privacy/      # PII gate
    knowledge/    # taxonomy, dictionary, retriever
    llm/          # gateway, providers/, budget, breaker
    learning/     # feedback, promotion
    induction/    # template induction
    workers/      # MQ consumers
  prompts/        # versioned prompt templates (YAML)
  evals/          # datasets/, runners/, reports/
```

---

## 9. Data architecture

### 9.1 Data classification and placement

| Data class | Sensitivity | Device | `core` | `ai` | Retention |
|------------|------------|:------:|:------:|:----:|-----------|
| Raw SMS / notification body | **Critical** | ✔ encrypted | ✖ | ✖ | Default 90 days, then purged (derived txn kept). User configurable. |
| Account / card numbers, balances | **Critical** | ✔ | Balances only, sync opt-in | ✖ | Life of account |
| Canonical transaction | High | ✔ system of record | Replica, sync opt-in | ✖ | Life of account |
| Personal rules, custom categories, budgets | High | ✔ | Replica, sync opt-in | ✖ | Life of account |
| Crypto addresses | High (links on-chain wealth) | ✔ | Cache by hash, no user link (device-only) | ✖ | Cache TTL |
| Scrubbed classification inputs | Medium | n/a | ✖ (pass-through) | Cache + 30-day call log | 30 days |
| Counters for the quality dashboard (durations, LLM tokens and cost, confirmed or corrected) | Internal, no id | n/a | ✖ | ✔ | 30 days |
| Feedback votes | Medium (pseudonymous) | n/a | ✖ (pass-through) | ✔ | Until promoted or 180 days |
| Masked skeletons | Medium | n/a | ✖ | ✔ | 90 days |
| Taxonomy, templates | Public | Snapshot | **Authoritative** | Copy | Versioned forever |
| Merchant dictionary | Public / aggregate | Snapshot | Distribution cache | **Authoritative** | Versioned |
| Audit log | Internal | ✖ | ✔ append-only | ✖ | 1 year |
| Logs, metrics, traces | Internal, no PII | Opt-in counters | ✔ | ✔ | 14 days logs, 30 days metrics |

### 9.2 Canonical transaction

The device and `core` replica share one logical schema. This is the most important data contract in the system. The complete, authoritative unified database schema across all device, server `core`, and server `ai` tables is specified in [`docs/architecture/data-model.md`](data-model.md) (with rendered ERDs in `docs/architecture/img/`).

Key architectural decisions formalized in the unified model:
- **Global taxonomy + user categories mapped to a global parent** ([ADR-0009](adr/0009-global-taxonomy-with-user-mapping.md)): Natural lowercase string category IDs (`food.groceries`). The AI predicts global IDs only; user-defined categories map via `parent_category_id`.
- **Separation of lifecycle `status` and transaction `type`**: Transaction lifecycle state (`auto`, `needs_review`, `confirmed`) is strictly decoupled from financial classification kind (`purchase`, `transfer_in`, `transfer_out`, `atm`, `fee`, `salary`, `refund`, `other`). Internal transfers are modeled as two transaction rows joined by a shared `transfer_group_id` with `is_internal_transfer = 1`.
- **Explicit `transaction_splits` table**: Split transactions are modeled in a dedicated `transaction_splits` child table whose parts sum exactly to the parent transaction's amount. The parent transaction retains the full amount to prevent double-counting in ledger summaries.
- **Strict int64 minor units in Rials (INV-7)**: All monetary quantities are represented as 64-bit signed integers in minor units (Rials), eliminating floating-point rounding errors.
- **Deduplication via content hash and fingerprint**: Raw incoming messages are deduplicated on-device using SHA-256 content hashes. Transactions are deduplicated using a deterministic `fingerprint` (based on account, timestamp window, amount, and counterparty).
- **Soft delete with 30-day trash recovery**: Transactions marked deleted receive a `deleted_at` timestamp and are hidden from active ledger views and dashboard calculations. They remain restorable in Trash for 30 days before background purging.
- **UTC storage, Jalali at presentation only**: All database timestamps are persisted in UTC. Jalali conversions and calendar month boundaries are computed exclusively in the presentation layer.

### 9.3 Transaction lifecycle

Transaction lifecycle states are `auto`, `needs_review`, `confirmed`, plus soft-deleted `trash` with 30-day recovery (see [`docs/architecture/data-model.md` §6](data-model.md#6-enumerations-single-source)):

```mermaid
stateDiagram-v2
  [*] --> Captured: SMS or notification
  Captured --> Parsed: template match
  Captured --> NeedsReview: fallback parser only
  Parsed --> Duplicate: fingerprint match
  Duplicate --> [*]: merged / ignored
  Parsed --> Auto: confidence >= t_auto
  Parsed --> NeedsReview: confidence < t_auto
  NeedsReview --> Confirmed: user accepts or edits
  Auto --> Confirmed: user edits
  Auto --> Auto: cloud classification raises confidence
  Auto --> Trash: user deletes
  NeedsReview --> Trash: user deletes
  Confirmed --> Trash: user deletes
  Trash --> Confirmed: user restores within 30 days
  Trash --> [*]: permanently purged after 30 days
  Confirmed --> [*]
```

### 9.4 Template bundle format

The bundle format is defined by a JSON Schema, which is the source of truth: [`catalog/templates/bundle.schema.json`](../../catalog/templates/bundle.schema.json) (sealed by feature 006). The YAML below is a trimmed illustration. If it disagrees with the schema, the schema wins.

```yaml
bundle_version: 43
taxonomy_version: 3
banks:
  - bank_id: bank-melli
    label_fa: <Persian display name>
    senders: ["<sms sender id>"]
    packages: ["<android.app.package>"]
    bins: ["<6-digit card BIN>"]
templates:
  - id: bank-melli.purchase.v3
    bank_id: bank-melli
    channel: sms                  # sms | notification | any
    pattern: '(?P<direction>برداشت|واریز)\s*:?\s*(?P<amount>[\d,]+)\s*ریال'
    fields:
      amount: { group: amount, normalize: [persian_digits, strip_separators] }
      direction: { group: direction, map: { "برداشت": debit, "واریز": credit } }
    unit: rial                    # rial | toman
    type: purchase
    fixtures:                     # at least 3 per template
      - input: "<real message layout, synthetic values only>"
        expect: { amount_minor: 1250000, direction: debit }
ignore: []                        # patterns for messages to skip, e.g. ads and OTP (purge_body: true)
name_markers: []                  # Persian words that precede person names, used by the scrubber
```

- Templates are **data**. Patterns are restricted to an RE2-compatible subset, so Go validation and Dart execution agree and ReDoS is impossible.
- Every template carries at least three fixtures, written with real bank message layouts and **synthetic values only**. CI runs all fixtures on every bundle change.
- **Dual-engine parity.** The same fixtures run in two engines: the Go validator (`api catalog validate`, using RE2) and the Dart engine on the device. A template change fails CI if either engine disagrees with a fixture's `expect` (see [ADR-0006](adr/0006-parser-templates-as-versioned-data.md)). The device normalizes Persian digits in the whole message first, then matches the pattern, then applies the per-field normalizers.
- Bundles are **signed** (Ed25519). The signature is not a field inside the bundle. `GET /v1/catalog/templates` returns an envelope with `key_id`, `signature`, and `bundle`, the canonical JSON (RFC 8785) of the bundle encoded as base64url. The device verifies the signature over those exact bytes against its pinned keys and rejects unsigned or tampered bundles, so an attacker who compromises the CDN or proxy cannot inject parsing rules.

### 9.5 Schema ownership in PostgreSQL

One cluster with two schemas, `core` and `ai`. Each is owned by its own login role, with **no cross-schema grants** (INV-5). This gives database-per-service *isolation* without the operational cost of two clusters. Splitting into two clusters later is a connection-string change ([ADR-0011](adr/0011-single-postgres-cluster-schema-per-service.md)).

---

## 10. Integration contracts

### 10.1 External REST API (`core-api`, `/v1`)

Source of truth: `services/core/api/openapi.yaml`. The Dart client is generated from it.

| Endpoint | Purpose | Notes |
|----------|---------|-------|
| `POST /v1/devices/register` | Anonymous device identity | Device public key, returns tokens |
| `POST /v1/auth/refresh` | Rotate tokens | Refresh rotation with reuse detection |
| `POST /v1/accounts/link` | Upgrade to cloud account (opt-in) | Phase 1 optional |
| `GET /v1/catalog/templates?since=` | Template bundle delta | ETag, signature |
| `GET /v1/catalog/taxonomy` | Category taxonomy | ETag |
| `GET /v1/catalog/merchant-dictionary?since=` | Dictionary delta | ETag, Redis cached |
| `POST /v1/classify` | Sync classify, ≤ 50 items | `Idempotency-Key`, quota |
| `POST /v1/classify/jobs`, `GET /v1/classify/jobs/{id}` | Async batch | 202 + polling |
| `POST /v1/feedback` | Consented corrections | |
| `POST /v1/catalog/skeletons`, `POST /v1/catalog/parse-stats` | Consented masked skeletons & aggregate parse stats | Rate-limited (20/day), core PII gate |
| `POST /v1/sync/push`, `GET /v1/sync/pull?cursor=` | Opt-in replica | Cursor = server sequence |
| `GET /v1/dashboard/summary?month=` | Aggregates for synced users | Served from rollups |
| `POST /v1/crypto/balances`, `GET /v1/crypto/prices?ids=` | Crypto proxy | Addresses in body only |
| `GET /v1/me/export`, `DELETE /v1/me` | Data rights | |
| `/admin/v1/*` | Templates, proposals, aggregate metrics, support | Separate ingress host + JWT audience |

Conventions: RFC 7807 problem details, cursor (keyset) pagination, `Idempotency-Key` on every non-idempotent POST (stored in Redis for 24 h), `ETag`/`If-None-Match` on catalogs, and an `X-Request-Id` that is also the trace ID.

### 10.2 Internal gRPC (`core-api` → `ai-api`)

Source of truth: `proto/smartfinance/ai/v1/*.proto`, linted and breaking-checked with `buf`. The sealed files are `diagnostics.proto` (001), and `types.proto`, `classifier.proto`, `knowledge.proto` from the AI service stack (007 `contracts/README.md` has the full status; `InterpretLedgerQuery` is added to `KnowledgeService` by 007 T013). The sketch below shows the shape only. Where it differs from the sealed protos, the protos win.

**Enum naming.** `buf` STANDARD lint requires enum values to carry the enum name as a prefix, so the sealed protos use `DIRECTION_DEBIT`, `DIRECTION_CREDIT`, `LEVEL_CACHE`, `LEVEL_DICTIONARY`, `LEVEL_RETRIEVAL`, `LEVEL_LLM`, `LEVEL_NONE`. The unprefixed names in the sketch (`DEBIT`, `CACHE`, ...) are shorthand for those values.

```proto
syntax = "proto3";
package smartfinance.ai.v1;

service Classifier {
  rpc Classify(ClassifyRequest) returns (ClassifyResponse);
}

service Knowledge {
  rpc GetDictionaryDelta(GetDictionaryDeltaRequest) returns (GetDictionaryDeltaResponse);
}

enum Direction { DIRECTION_UNSPECIFIED = 0; DEBIT = 1; CREDIT = 2; }
enum Level {
  LEVEL_UNSPECIFIED = 0; CACHE = 1; DICTIONARY = 2; RETRIEVAL = 3; LLM = 4; NONE = 5;
}

message ClassifyItem {
  string item_id = 1;          // opaque, device-generated
  string merchant_text = 2;    // scrubbed
  Direction direction = 3;
  int32 amount_bucket = 4;     // floor(log10(amount_minor)), not the exact amount
  string bank_id = 5;
  string txn_type = 6;         // from template
  string locale = 7;
}

message ClassifyRequest {
  repeated ClassifyItem items = 1;   // max 50
  int32 taxonomy_version = 2;
  string request_id = 3;
}

message Prediction {
  string item_id = 1;
  string category_id = 2;
  float confidence = 3;              // calibrated
  Level level = 4;
  string model_id = 5;
  string prompt_version = 6;
  string merchant_key = 7;
  repeated Alternative alternatives = 8;
}

message Alternative { string category_id = 1; float confidence = 2; }
message ClassifyResponse { repeated Prediction predictions = 1; }
```

The request carries **no user identifier**. Quotas and attribution stay in `core`. The AI service is user-agnostic by construction (G1).

#### Level Mapping to Canonical Data Model
The gRPC `Level` enum defines server-side classification tiers. Per [`docs/architecture/data-model.md` §6](data-model.md#6-enumerations-single-source), these map directly to the canonical `class_level` enumeration stored with transactions:
- `LEVEL_CACHE` → `cache`
- `LEVEL_DICTIONARY` → `dictionary`
- `LEVEL_RETRIEVAL` → `retrieval`
- `LEVEL_LLM` → `llm`
- `LEVEL_NONE` → `none`

Client-only classification levels (`user_rule`, `deterministic`, `manual`) originate on-device and are never returned by the cloud AI service.

### 10.3 Events (RabbitMQ)

Topic exchange `sf.events`. Envelope: **CloudEvents 1.0** (`id`, `source`, `type`, `time`, `dataschema`, plus `traceparent` extension).

| Routing key | Producer → consumer | Payload (summary) |
|-------------|--------------------|--------------------|
| `classify.job.requested` | core → ai | job_id, items[] (as `ClassifyItem`) |
| `classify.job.completed` | ai → core | job_id, predictions[] |
| `feedback.submitted` | core → ai | merchant_text, from, to, level, model_ref, contributor_hmac |
| `template.proposed` | ai → core | proposal with pattern, field map, cluster stats, fixtures |
| `dictionary.updated` | ai → core | new version (cache invalidation) |
| `user.deleted` | core → ai | contributor_hmac |
| `crypto.refresh.requested` | core-api → core-worker | asset ids |

Delivery semantics:
- **At-least-once.** Every consumer is idempotent, through a `processed_events(event_id)` table in its own schema.
- **Retries.** Exponential backoff through TTL'd retry queues (10 s, 1 min, 10 min). After 5 attempts the message goes to a **DLQ**, and DLQ depth > 0 raises an alert.
- **Ordering** is not guaranteed and not required. Each payload is self-contained and versioned.
- **Transactional outbox** on both producers, so there is never a "DB committed but event lost" dual-write.

Queues and idempotency (classification, from 007 `contracts/README.md`):

| Routing key | Producer → consumer queue | Idempotency |
|-------------|--------------------------|-------------|
| `classify.job.requested` | core outbox → `ai.classify.jobs` | `ai.processed_events` |
| `classify.job.completed` | ai outbox → `core.classify.results` | `core.processed_events` |
| `feedback.submitted` | core outbox → `ai.feedback` | `ai.processed_events` |
| `dictionary.updated` | ai outbox → `core.dictionary.updated` | idempotent by version |
| `user.deleted` | core outbox → `ai.user_deleted` | idempotent delete |

Each queue has retry queues `<queue>.retry.10s`, `<queue>.retry.1m` and `<queue>.retry.10m`, and a dead-letter queue `<queue>.dlq` that receives the message after 5 failed attempts. Payload schemas are the protobuf messages in `proto/smartfinance/events/v1/events.proto`, carried as protojson in the CloudEvents `data` field. SMS skeletons do not travel as events: core forwards them over gRPC (`SubmitSkeletons`, 018).

---

## 11. Security and privacy architecture

### 11.1 Threat model (STRIDE-oriented summary)

| Asset | Threat | Mitigation |
|-------|--------|-----------|
| Raw SMS on device | Lost or stolen phone, other apps, backups | SQLCipher DB + encrypted raw inbox. Key in hardware-backed Android Keystore, unlocked by app lock (PIN/biometric). `allowBackup=false`. `FLAG_SECURE` on sensitive screens. Raw retention 90 days. |
| Data in transit | MITM, hostile network | TLS 1.3 only. Certificate pinning (with backup pin). HSTS on web. |
| Server data | DB breach, insider admin | Free-text fields envelope-encrypted with per-user DEK (§11.2). RBAC. Admin API has no content endpoints (INV-9). Audit log for every admin action. Network policies. |
| Catalogs | Malicious template or dictionary injection | Signed bundles (Ed25519), device-side verification, admin two-step publish |
| Global knowledge | Data poisoning by fake users | k-anonymity promotion (k=5, ≥ 80 % agreement), per-device feedback rate limits, reversible versions |
| LLM stage | **Prompt injection via SMS content** (attacker-controlled spam SMS) | Merchant text is delimited and declared as data. Output constrained to an enum of category IDs. No tools, no actions. Worst case is one wrong category for one item, caught by calibration and review. |
| LLM provider | Data retention or reuse | Only scrubbed merchant text and an amount bucket are sent. Prefer zero-retention endpoints. Self-hosted fallback. DPA (FS §9.4). |
| Crypto | User tricked into pasting a seed phrase or private key | INV-8 input guard rejects and educates (*Add Wallet: rejected key* screen). Exchange keys (phase 3) are read-only scope, validated, stored in device Keystore only. |
| Cost | Abuse of classify API (fake devices) | Per-device token bucket, daily quota, global budget breaker. Play Integrity attestation as phase 2 hardening. |
| Supply chain | Malicious dependency | `govulncheck`, `pip-audit`, `flutter pub outdated`, Trivy image scan, SBOM, license check, pinned versions |

### 11.2 Keys and encryption

```mermaid
flowchart LR
  subgraph dev["Device"]
    ksd["Android Keystore"] --> dbk["SQLCipher key"]
    ksd --> devk["Device identity key, Ed25519"]
  end
  subgraph srv["Server"]
    kek["KEK, from K8s Secret or Vault"] --> dek["Per-user DEK, stored wrapped"]
    dek --> fields["Encrypted columns:<br/>merchant_text, alias, note"]
    sign["Catalog signing key"]
  end
```

- **Envelope encryption.** Free-text columns are encrypted with a per-user DEK, and the DEK is wrapped by the KEK. Numeric and categorical columns stay plaintext so that SQL aggregation (dashboards, rollups) works. Deleting the DEK = **crypto-shredding**: those fields become unreadable everywhere, backups included ([ADR-0008](adr/0008-envelope-encryption-and-crypto-shredding.md)).
- The trade-off is explicit. Numeric data of a deleted user persists in backups until the 7-day retention expires. The transparency page states this.
- End-to-end encrypted sync (the server cannot read anything) was considered and deferred. It would make server-side aggregation and shared spaces impossible or expensive ([ADR-0001](adr/0001-local-first-device-as-system-of-record.md)).

### 11.3 Scrub-before-send pipeline

The rule is **one door out**. `OutboundPayloadFactory` on the device is the only code allowed to build cloud-bound DTOs, and it requires scrubbed types. `ScrubbedText` is a distinct Dart type that only the scrubber can construct, so the compiler blocks accidental raw leaks. The AI-side PII gate is the second wall, and a gate hit is an incident metric.

### 11.4 Identity and authorization

- **Device identity** is the default. On first run the device generates a keypair and registers. Access JWT lives 15 min. The refresh token rotates every use, with reuse detection, for 30 days.
- **Cloud account** is opt-in and needed only for sync or web. Phone OTP or email (open question §19).
- **Roles** come from FS §5 and are enforced at the HTTP layer through route-level policies: Guest, User, Space member, Space admin, Admin/Support, System service.
- **Service-to-service.** NetworkPolicies allow `core-*` → `ai-api` only. Service tokens on gRPC metadata. mTLS through a mesh is phase 2 hardening.

---

## 12. Deployment architecture

### 12.1 Environments

| Env | Runtime | Purpose |
|-----|---------|---------|
| Local | Docker Compose (`restart: always`) | Dev, integration tests, demo fallback |
| CI | Ephemeral Compose in GitHub Actions | Contract, integration, eval gates |
| Staging / Demo | Kubernetes (k3s on a VM, or managed) | Course demonstration of #37–#45 |

### 12.2 Kubernetes topology

```mermaid
flowchart TB
  subgraph ns["namespace: smartfinance"]
    ing["Ingress<br/>api.host and admin.host"]
    subgraph stateless["Deployments"]
      api["core-api x2-6<br/>HPA CPU 70 percent, PDB minAvailable 1"]
      wk["core-worker x1-2"]
      aia["ai-api x2"]
      aiw["ai-worker x1+"]
      adm["admin-web x1"]
    end
    subgraph stateful["StatefulSets with PVC"]
      pg[("postgres + pgvector")]
      rmq[["rabbitmq"]]
      rds[("redis")]
    end
    cron["CronJob pg-backup daily<br/>keep 7, restore drill"]
    np["NetworkPolicies: ai-* ingress from core-* only"]
  end
  subgraph obs["namespace: observability"]
    otel["OTel Collector"]
    prom["Prometheus + node-exporter"]
    loki["Loki + Promtail"]
    tempo["Tempo"]
    graf["Grafana"]
  end
  ing --> api
  ing --> adm
  api --> aia
  api --> pg
  api --> rds
  wk --> rmq
  aiw --> rmq
  aia --> pg
  cron --> pg
  stateless -. "OTLP" .-> otel
  otel --> tempo
  otel --> prom
  prom --> graf
  loki --> graf
  tempo --> graf
```

- **Probes.** Liveness checks the process only. Readiness checks DB, MQ, and model loaded (for `ai-api`). Every container has resource requests and limits.
- **Images.** Multi-stage builds. Go goes to `distroless/static` (≈ 20 MB vs ≈ 800 MB SDK image, measured and reported in README per FS #40). Python uses `python:slim` + `uv`, and embedding model weights are baked in at a pinned revision.
- **Config.** 12-factor env vars. ConfigMaps for thresholds and routing (hot-reloaded by `ai-api`). Secrets via Sealed Secrets or SOPS, never in git.
- **Backups.** Daily `pg_dump` CronJob to a separate volume or bucket. At least 3 latest kept (FS #39), default 7. A restore drill is scripted and demoed.

### 12.3 CI/CD

| Stage | Checks |
|-------|--------|
| PR | Lint (golangci-lint, ruff, dart analyze). Unit tests. `buf lint` + `buf breaking`. `oasdiff` breaking. Module-boundary lint. Template fixtures. **AI eval gate** (when `services/ai/**` or `prompts/**` change). Trivy scan. Build images. |
| Main | Push images tagged by git SHA. Deploy to staging (kustomize/helm). Smoke tests. |
| Policy | Every PR needs ≥ 1 human reviewer who can explain the change (FS §12). Agent-authored commits carry `Co-Authored-By`. |

---

## 13. Observability

**Telemetry pipeline.** OTel SDKs in Go and Python. W3C `traceparent` is propagated through HTTP headers, gRPC metadata, and **AMQP message headers**, so one trace follows a backfill job from device request → outbox → queue → `ai-worker` → result.

| Signal | What we measure | Proves |
|--------|----------------|--------|
| RED metrics | Rate, errors, duration per route and RPC | QA-7, QA-9 |
| `classify_predictions_total{level}` | Distribution across cascade levels | **LLM share < 10 %** live (G4) |
| `llm_tokens_total{provider,kind}`, `llm_cost_usd_cents_total{provider}` | Spend | QA-4 |
| `prediction_confidence` histogram, `review_rate`, `correction_rate` | Quality drift | QA-5 |
| `parser_unparsed_total{bank,bundle_version}` | From opt-in, aggregated device counters (daily, no content) | QA-2 |
| `pii_gate_hits_total{stage,kind}` | Must stay ~0; any hit is investigated. Except `stage="voice"`: speech cannot be scrubbed before it is transcribed, so there the service redacts. And `stage="skeleton"`: the device masks a name only behind words like «به نام», the others are left to this side | QA-1 |
| `template_proposals_total{outcome}` | Unknown message formats tried for a template, by what came of it | QA-2 |
| Queue depth, DLQ depth, outbox lag, `consumer_lag_seconds{type}` | Async health | QA-3, QA-6 |
| Node CPU, RAM, disk, network | Platform health | FS #38 |

- **Logs.** Structured JSON with `trace_id`, shipped by Promtail to Loki. Labels are low-cardinality only (`service`, `level`, `env`). A redaction middleware strips PII patterns from logs.
- **Dashboards.** Platform, API, AI quality & cost, Async pipeline.
- **Alerts.** SLO burn-rate, DLQ > 0, outbox lag > 60 s, LLM budget at 80 %, unparsed spike per bank, PII gate hit.

---

## 14. Performance and scalability

### 14.1 Load estimate (FS §7.4 assumptions)

| Quantity | Value |
|----------|------|
| MAU | 100,000 |
| Transactions per user per month | 60 → 6 M / month ≈ **2.3 / s average** |
| Share escalated past device (L0–L2 miss) | ≈ 15–25 % → ≈ 0.5 / s average, ~5 / s peak |
| Reaching LLM after cross-user cache + retrieval | A small fraction of the above, since the merchant long tail is shared across users |
| Synced replica growth (if all users synced) | ≈ 6 M rows × ~300 B ≈ 1.8 GB / month |

**Conclusion.** One `core-api` replica could carry this load. Two replicas exist for **availability**, not throughput. The design spends its complexity budget on privacy, correctness, and evolvability instead (supports ADR-0003).

### 14.2 Techniques

- **Offload to the edge.** Most work happens on device (cascade L0–L2, insights, budgets).
- **Cross-user caching.** Merchant keys are shared across users, so the hit rate rises with user count. Cost per user *falls* as the system grows.
- **Coalescing.** Singleflight on identical in-flight merchant keys (AI) and crypto addresses (core).
- **Batching.** Classify ≤ 50 per call. Backfill dedupes merchants on device first.
- **Database.**
  - Composite indexes `(user_id, occurred_at DESC)` and `(user_id, category_id, occurred_at)`.
  - Keyset pagination.
  - Monthly rollup table `(user_id, month, category_id) → sum, count`, updated on sync push. Dashboards read rollups, not raw rows.
  - Batch loading (no N+1). `pgxpool`.
  - Partition by month once tables exceed ~50 M rows.
- **Redis.** Dashboard summaries (invalidated on push), prices (60 s), dictionary deltas (by version), idempotency keys.
- **Measured, not assumed.** k6 load scripts with before/after numbers for each optimization (FS #45).

---

## 15. Evolution and extension points

| Future capability | Extension point that makes it cheap |
|-------------------|-------------------------------------|
| On-device ML model (phase 2) | Cascade slot **L3**. Distilled from L5 labels (teacher → student, TFLite). Shipped as a versioned catalog artifact. |
| New input channels (email receipts, CSV, bank APIs, iOS) | `SourcePort` adapters. The pipeline is source-agnostic after parsing. |
| New LLM providers, self-hosted model | LLM gateway adapter + routing config |
| Shared spaces (MVP delivery) | Implemented as part of the 15-screen MVP scope (FS §6.1 Module 9). Shared transactions become explicit server-side aggregates, opt-in per transaction. See [`docs/features-and-scope.md`](../features-and-scope.md#37-module-7-shared-spaces--bill-splitting). |
| Chat with your money (phase 3) | Must run where the data is: on device (small model or summaries) or for synced users only. Needs its own ADR because it changes the privacy posture. |
| Multi-device and editable web | Upgrade sync from LWW to per-field HLC or CRDT. The data model already has `version` and `updated_at`. |
| Exchange read-only APIs (phase 3) | Device-side adapters, keys in Keystore, same `CryptoPort` |
| Second region or split DB | Schema-per-service makes the DB split a config change |

---

## 16. Architectural risks and accepted debt

### 16.1 Risks

| Risk | Architectural consequence | Mitigation |
|------|---------------------------|-----------|
| Google Play rejects SMS permission | SMS source unavailable | `NotificationSource` adapter is first-class. APK distribution for the demo. |
| Bank format drift | Coverage drops | Templates as data, unparsed telemetry, induction pipeline, generic fallback |
| LLM provider blocked (sanctions) or price change | L5 unavailable | Provider-agnostic gateway, self-hosted fallback, cascade degrades gracefully |
| Poor accuracy erodes trust | Users stop trusting numbers | Calibration, review queue, auto-accept only above precision target |
| Polyglot backend (Go + Python) | Two toolchains, smaller bus factor on AI | Contract-first proto, eval harness as executable spec, one backend dev pairs on AI service |
| Local-first complicates support and debugging | No server copy to inspect | Opt-in diagnostic export (scrubbed), rich anonymous counters |
| Device-side scrubber misses a name pattern | Privacy leak | Defense in depth (AI PII gate), consent preview for skeletons, QA-1 scanner, red-team test set |

### 16.2 Deliberately accepted technical debt (MVP)

- Last-writer-wins sync with a single writer.
- Single Postgres instance (no HA). Mitigated by backups and a restore drill.
- No service mesh or mTLS. NetworkPolicies + service tokens instead.
- Admin web on a separate host with RBAC, but no SSO.
- Numeric data in backups until retention expires (see §11.2).

Each item has a revisit trigger in its ADR.

---

## 17. Ownership and team topology

Ownership follows boundaries (Conway's law used on purpose). Each container has one owning group, and contracts are co-owned by producer and consumer.

| Component | Owner (proposed) | Contract they own or co-own |
|-----------|------------------|-----------------------------|
| Mobile app: UI, state, domain | Frontend: Arya Doostkhah, Mohammad Amin Bahari, Sepehr Narimani | Consumer of OpenAPI |
| Capture adapter (Kotlin) + ingestion pipeline | Frontend + one backend pairing | Template bundle format (with Catalog) |
| `core-api` / `core-worker` modules | Backend: Sadra Sefidgari, Mohammad Yavari, Amirhossein Rastegar | OpenAPI (owner), proto (consumer), events |
| AI service, prompts, eval harness | AI: Roham Izadi Doost (+ backend pair) | proto (owner), events, eval metrics |
| Platform, CI/CD, observability, backups | DevOps/SRE: Mahziar Mirazimi | K8s manifests, dashboards, alerts |
| Architecture & ADRs | All leads; Scrum master facilitates | This document |

---

## 18. Decision log

See [`adr/README.md`](adr/README.md) for the full index. Summary:

| ADR | Decision | Status |
|-----|----------|--------|
| [0001](adr/0001-local-first-device-as-system-of-record.md) | Local-first. Device is the system of record. Server replica is opt-in. | Proposed |
| [0002](adr/0002-raw-sms-never-leaves-device.md) | Raw SMS never leaves the device. Scrub before send. | Proposed |
| [0003](adr/0003-modular-monolith-plus-ai-service.md) | Go modular monolith + separate AI service, not microservices | Proposed |
| [0004](adr/0004-ai-service-in-python.md) | AI service in Python (amends FS §7.2) | Proposed |
| [0005](adr/0005-hybrid-classification-cascade.md) | Confidence-gated classification cascade, device-first | Proposed |
| [0006](adr/0006-parser-templates-as-versioned-data.md) | Parser templates as signed, versioned data | Proposed |
| [0007](adr/0007-sync-grpc-plus-async-rabbitmq-with-outbox.md) | gRPC for interactive, RabbitMQ for bulk, transactional outbox | Proposed |
| [0008](adr/0008-envelope-encryption-and-crypto-shredding.md) | Envelope encryption + crypto-shredding | Proposed |
| [0009](adr/0009-global-taxonomy-with-user-mapping.md) | Global taxonomy, user categories mapped to it | Proposed |
| [0010](adr/0010-provider-agnostic-llm-gateway.md) | Provider-agnostic LLM gateway with self-hosted fallback | Proposed |
| [0011](adr/0011-single-postgres-cluster-schema-per-service.md) | One Postgres cluster, schema-per-service, role isolation | Proposed |
| [0012](adr/0012-contract-first-rest-external-grpc-internal.md) | Contract-first. REST/OpenAPI external, gRPC/protobuf internal. | Proposed |
| [0013](adr/0013-web-scope-mvp.md) | Web is admin-only in MVP. User web read-only in phase 2. | Proposed |
| [0014](adr/0014-thin-native-capture-dart-owns-logic.md) | Thin Kotlin capture, all logic in Dart | Proposed |

---

## 19. Open questions

| # | Question | Needed by | Default if undecided |
|---|----------|-----------|----------------------|
| Q1 | Confirm Python for the AI service (ADR-0004 amends FS) | Sprint 1 | Confirmed: Python 3.12 |
| Q2 | Is a user-facing web needed in MVP? (ADR-0013 says no) | Sprint 1 | Confirmed: Admin-only Web |
| Q3 | Primary LLM provider given sanctions and retention terms. Is a self-hosted fallback feasible on demo infra? | Sprint 2 | OpenAI-compatible hosted + small self-hosted |
| Q4 | Cloud account identity: phone/messenger OTP (SMS gateway or Bale Bot via pluggable `OTPProvider`) vs. email magic link (both under consideration, to be decided later) | Sprint 3 | Pluggable `OTPProvider` (Email or SMS/Bale) |
| Q5 | Default raw SMS retention on device | Sprint 2 | 90 days |
| Q6 | k-anonymity threshold for global promotion | Sprint 3 | k = 5, 80 % agreement |
| Q7 | Demo hosting: k3s on a VM or managed K8s | Sprint 2 | k3s VM (to be decided later) |
| Q8 | Flutter state-management library | Sprint 1 | FE team decision, record as ADR |
| Q9 | Target banks for MVP parser coverage | Sprint 1 | Baseline: BluBank (Saman), Mellat, Melli (BAM), Pasargad (Vipod), Saderat/Tejarat |

---

## Appendix A: FS traceability

| FS item | Architectural element |
|---------|----------------------|
| §6.1 Module 1, ingest & parse | Capture adapter, raw inbox, template parser, fallback parser, §7.1, ADR-0006, ADR-0014 |
| §6.1 Module 2, smart categorization | Local cascade + AI service, §7.2–7.4, ADR-0005, ADR-0009, ADR-0010 |
| §6.1 Module 3, ledger | Canonical transaction model §9.2, dedupe, transfer matcher, split |
| §6.1 Module 4, identity & privacy | §11, ADR-0001, ADR-0002, ADR-0008 |
| §6.1 Module 5, dashboard | On-device aggregates. Rollups for synced users §14.2. |
| §6.1 Module 8, crypto | §7.8, INV-8 |
| §6.1 Module 10, admin | `admin` module, `admin-web`, INV-9 |
| §6.2 hybrid pipeline, correction learning, dedupe, confidence & review, scrub-before-send, bank–crypto link | §7.2, §7.4, §8.1, §9.3, §11.3 |
| §6.3 crypto read methods, red line | INV-8, §11.1 |
| §7.2 stack | §6, ADR-0004 records the one deviation |
| §11 #37 K8s | §12.2 |
| §11 #38 Prometheus/Grafana | §13 |
| §11 #39 Backups | §12.2 CronJob |
| §11 #40 Multi-stage | §12.2 Images |
| §11 #41 Loki | §13 |
| §11 #43 Restart policies | §12.1, K8s defaults |
| §11 #45 Backend perf | §14.2 |
| §12 AI honesty rules | §12.3 Policy |

## Appendix B: Glossary

| Term | Meaning |
|------|---------|
| Cascade level | One stage of classification (L0 user rules … L5 LLM) |
| Merchant key | Normalized merchant string, the join key for knowledge |
| `t_auto` | Calibrated confidence threshold above which a prediction is auto-accepted |
| Skeleton | SMS text with all values replaced by typed placeholders |
| DEK / KEK | Data / key encryption key (envelope encryption) |
| Crypto-shredding | Deleting data by destroying its encryption key |
| Outbox | Table written in the same transaction as domain data, relayed to the broker |
| Replica | Server copy of device-owned data for synced users |
