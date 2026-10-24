# SmartFinance Constitution

## Preamble & Sovereign Authority

This Constitution is the foundational governing standard for the **SmartFinance** workspace. It is strictly binding on all human engineers and AI coding agents (Claude Code, Antigravity, and automated subagents). 

All Spec-Kit artifacts (`spec.md`, `plan.md`, `tasks.md`), architectural designs, pull requests, and implementations must comply with the rules, domain boundaries, and technical invariants set forth herein. Informal decisions, undocumented assumptions, or convenience hacks that contradict this document are strictly invalid.

---

## Article I: Team Topology & Task Granularity Law

### Section 1. Approved Domain Tags
All engineering tasks defined in Spec-Kit checklists (`tasks.md`) or tracked in tickets must be categorized under exactly **one** of the following approved domain tags:

- **`[front]`**: Frontend mobile application (Flutter / Dart) and native device bridges (Kotlin Android Capture Adapter).
- **`[back]`**: Backend services (`services/core` in Go 1.22+), domain modeling, use cases, outbox relay, and persistence.
- **`[devops]`**: Infrastructure as code, CI/CD pipelines, Docker, Helm/Kubernetes, linting automation, observability, and SRE.
- **`[ai]`**: Machine learning and AI services (`services/ai` in Python 3.12), pgvector kNN embeddings, prompt versioning, and gRPC servicers.
- **`[design]`**: UI/UX design specifications, user journey wireframes, visual design tokens, and interface assets.

### Section 2. Strict Single-Domain Isolation
1. **Zero Compound Tasks**: Every task item MUST carry exactly **one** domain tag. A task must never mix domains (e.g., `[back][front]` or `[ai][back]` is strictly forbidden).
2. **Decomposition Protocol**: If a feature or user story requires collaboration across boundaries (e.g., an AI-powered classification feature displayed on mobile), it must be decomposed into discrete, single-domain tasks:
   - Example breakdown:
     - `T010 [ai] Implement kNN merchant embedding search in Python gRPC servicer`
     - `T011 [back] Implement gRPC client wrapper and classification use case in Go`
     - `T012 [front] Implement classification review UI card in Flutter`
3. **Execution Decoupling**: Tasks tagged for different domains should be structured with clean contracts so that team members can work in parallel without blocking one another.

---

## Article II: Spec-Driven Development (SDD) & Contract-First Rule

### Section 1. The 5-Phase Lifecycle
Every feature must strictly progress through the standard Spec-Kit lifecycle:
1. **`/speckit-specify`**: Define user stories, functional requirements, and edge cases in `specs/<feature>/spec.md`.
2. **`/speckit-clarify`**: Resolve technical ambiguities, offline constraints, and Iranian banking notification nuances.
3. **`/speckit-plan`**: Formulate the architectural blueprint in `specs/<feature>/plan.md`.
4. **`/speckit-tasks`**: Generate the granular single-domain task list in `specs/<feature>/tasks.md`.
5. **`/speckit-implement`**: Execute tasks sequentially following strict Red → Green TDD loops.

### Section 2. Contract Sealing During Plan Stage
1. **Mandatory Contract Generation**: When a feature introduces or modifies client-server or service-to-service communication, the formal contracts MUST be authored and sealed during the **Plan stage** (`/speckit-plan`), **before** task generation (`/speckit-tasks`) and **before** any implementation code is written.
2. **Contract Authorities**:
   - **External REST API**: Authored in `services/core/api/openapi.yaml` (OpenAPI 3.1).
   - **Internal RPC / AI Service**: Authored in `proto/smartfinance/ai/v1/*.proto` (Protobuf).
3. **Parallel Enablement**: Sealing the API contract at the planning phase provides the single source of truth that allows `[back]` and `[front]` engineers to build against an immutable specification without waiting on backend deployments.

---

## Article III: Authoritative Documentation Hierarchy

All development work must align with the repository's foundational documentation:

1. **Master Feature & Scope Document (`docs/features-and-scope.md`)**:
   - The authoritative source for all system capabilities, product modules, bounded contexts, MVP definitions, and out-of-scope boundaries.
   - Any proposed spec that contradicts the scope defined here must first update this master document via approved RFC.
2. **General Architecture Guide (`docs/architecture/architecture.md`)**:
   - The master umbrella architectural guide detailing system topology, distributed flow, and cross-cutting concerns.
   - Serves as the central index linking to domain-specific guides, including:
     - **Backend Architecture Guide** (`docs/architecture/backend-architecture.md`)
     - **AI Pipeline & Calibration Architecture**
     - **Mobile Local-First & Storage Architecture**
3. **Architecture Decision Records (`docs/architecture/adr/`)**:
   - Context, alternatives considered, and rationale for all major technical decisions.

---

## Article IV: Git & Release Semantics

All contributors must adhere strictly to the repository git workflow:

### Section 1. Branching Strategy
- **Sprint-First Naming**: All branches must follow the lowercase hyphenated pattern:
  ```
  sprint<N>/<type>/<short-description>
  ```
  - Types: `feat`, `fix`, `docs`, `spec`, `refactor`, `test`, `chore`.
  - Examples: `sprint1/feat/core-otp-provider`, `sprint1/feat/app-sms-capture`, `sprint1/docs/scope-guide`.
- **Base Branch Invariant**: **All branches must branch directly from `main`**. `main` is the sole source of truth. Never branch from intermediate or unmerged feature branches.

### Section 2. Commit Message Standards (Conventional Commits 1.0)
- **Header Format**: `<type>(<scope>): <summary in imperative mood, lowercase, no period>` (Max 72 chars).
- **Approved Scopes**: `core`, `ai`, `app`, `proto`, `spec`, `docs`, `ci`.
- **The "Why" Body Requirement**: Commit messages must explain the technical motivation, system mechanics, trade-offs, and issue references (`Closes #14`).

### Section 3. Merge Protocol
- All pull requests require passing CI checks.
- Merges into `main` must use **Squash and Merge** or **Rebase and Merge** to guarantee a linear, bisectable commit history.

---

## Article V: Non-Negotiable System Invariants

Every design, pull request, and test suite must uphold the core system invariants:

- **INV-1: Raw SMS Stays on Device**: Raw SMS and notification payloads must never leave the mobile device. Ingestion, regex parsing, and PII scrubbing happen locally on Android.
- **INV-2: Privacy by Construction**: Account numbers, full card numbers, IBANs, person names, and raw balances must be scrubbed before any network request. The AI service operates a second independent PII gate.
- **INV-3: Device as Authoritative System of Record**: The mobile encrypted SQLite database (`drift` + `SQLCipher`) is the single source of truth. Offline functionality is mandatory. Cloud servers store only encrypted replicas for opt-in sync.
- **INV-4: Zero Direct AI Ingress**: Mobile clients communicate exclusively with `core-api`. The AI service has no public ingress and is completely user-agnostic.
- **INV-5: Strict Schema Isolation**: PostgreSQL maintains separate, isolated schemas (`core` and `ai`). Cross-schema SQL queries and shared tables are strictly forbidden.
- **INV-6: Prediction Provenance**: Every AI prediction must return `{level, model_id, prompt_version, calibrated_confidence}`.
- **INV-7: Monetary Value Representation**: Money is strictly modeled as an `int64` in minor units (Rials) with an ISO 4217 currency code. **Floating-point currency arithmetic is strictly prohibited.**
- **INV-8: Read-Only Crypto Tracking**: Zero private keys, seed phrases, or transaction signing. Wallets are monitored strictly via public addresses and read-only blockchain explorer APIs.
- **INV-9: Admin Data Isolation**: Administrative APIs and dashboards must never return per-user financial content.
- **INV-10: Contract Compatibility**: External REST APIs and internal gRPC definitions must maintain backward compatibility.

---

## Article VI: Engineering Discipline & Quality Gates

### Section 1. Test-Driven Development (TDD)
- All backend domain logic, application use cases, and parsing modules must adhere to the Red → Green → Refactor loop.
- Tests must verify behavior at public architectural seams; tests must never couple to internal private implementation details.
- Mock only external boundaries (HTTP third-party APIs, RabbitMQ brokers, system clocks) via dependency injection.

### Section 2. CI & Automated Verification Gates
- Automated CI gates are maintained under `[devops]` ownership.
- All branches must pass linting and static analysis (`golangci-lint`, `ruff`, `flutter analyze`).
- Protobuf schema compatibility must be validated via `buf breaking`.
- Bank SMS parser templates must be verified against committed real-world notification test fixtures.

---

## Governance & Amendments

1. This Constitution supersedes all informal agreements and guidelines.
2. Amendments to this Constitution require consensus among project leads and must be committed directly to `.specify/memory/constitution.md` with an incremented version number.

**Version**: 2.0.0 | **Ratified**: 2026-10-24 | **Status**: Active
