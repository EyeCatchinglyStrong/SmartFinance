# Feature Specification: Rubric Close-Out (Cross-Cutting Evidence)

**Feature Branch**: `021-rubric-closeout` (implementation on `sprint3/docs/rubric-evidence` for design/docs, `sprint3/feat/core-tx-isolation` [back], `sprint5/docs/final-rubric-audit` for the audit)

**Created**: 2026-11-15

**Status**: Draft

**Input**: Rubric alignment check of features 001–020 against `docs/grading-rubric.md` (Mandatory Core + Tracks 1–3, items #1–#62), done 2026-11-15. Items no feature fully delivers: #1 Figma prototype, #7 C4 diagrams as tool files, #14 sequence diagrams with alternative flows, #16 issue board for the new tasks, #17 transaction isolation level, #4 live Swagger on a deployed host, and the roadmap's "final rubric compliance audit" (§7 Sprint 5).

## Design Readiness *(required for user-facing work)*

- **Design mockup / assets**: All approved HTML/PNG mockups in `docs/design-system/screens/` (S01–S16, M01–M10, A01–A03, c01–c08) plus pending c09–c28 once approved.
- **Design-system additions required**: None new. The Figma file reproduces approved mockups; it does not introduce new screens.
- **Human designer approval**: The Figma prototype is reviewed by the designer (Mohammad Yavari) for fidelity to the approved mockups. Screens still pending in the catalog appear in Figma marked «در انتظار تأیید».

## Context

Most rubric evidence comes from feature work. A few items need evidence that no single feature owns: a clickable Figma prototype, C4 diagrams drawn in a modeling tool, sequence diagrams with error paths, an up-to-date board for the new tasks, an explicit isolation-level decision with a concurrency test, Swagger reachable on the deployed staging host, and a final audit that every committed item has evidence.

## Clarifications

### Session 2026-11-15

- Q: Figma scope? → A: All 16 mobile screens, 10 modals, 3 admin screens (desktop), and the component states (c01–c08, later c09–c28) as frames built from a Figma component library (buttons, inputs, slips, stamps, chips, sheets) matching Receipt tokens; prototype links for the main journeys (onboarding → dashboard → review queue → ledger → detail; budget; crypto add; spaces settle; settings → privacy → shred; admin login → studio → publish). Responsive: mobile 420 px frames and admin desktop 1440 px frames. Link in `README.md`.
- Q: C4 tool? → A: Structurizr DSL (`docs/architecture/c4/workspace.dsl`) with System Context, Container, and Component (core-api) views; PNG/SVG exports committed; the Mermaid versions in `architecture.md` link to them.
- Q: Which sequence diagrams? → A: Keep the existing seven and add `alt`/`opt`/`break` branches where missing; add new ones for phone OTP login (005) with CAPTCHA and rate-limit failures, opt-in sync push with stale/clock-skew branches (016), account deletion with offline retry (017), and template induction → publish (018). Sync vs async messages use distinct arrow styles.
- Q: Isolation level? → A: Postgres default READ COMMITTED for most use cases; REPEATABLE READ for the sync push batch (016) and settlement confirmation (013); SERIALIZABLE not used. The UoW exposes `WithIsolation(level)`; a retry wrapper handles serialization failures (`40001`) with ≤ 3 attempts. Concurrency tests prove no lost update in those two flows.
- Q: Board? → A: Export 012–021 tasks with the existing `scripts/planning/github_issues_sync.py` and `jira_sync.py`, with type labels `bug`/`feature`/`chore` mapped from task text (`chore` for devops/docs, `feature` otherwise), milestones per feature, and a Projects board with Todo / In Progress / Done.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Graders can click through the product (Priority: P1)

**Acceptance Scenarios**:

1. **Given** the README Figma link, **Then** the prototype opens on S01 and the listed journeys are clickable end to end.
2. **Given** the Figma library page, **Then** base components (buttons, inputs, cards/slips) exist with variants.
3. **Given** admin frames, **Then** they are desktop-sized; mobile frames are 420 px.

---

### User Story 2 - Architecture evidence is complete (Priority: P1)

**Acceptance Scenarios**:

1. **Given** `docs/architecture/c4/`, **Then** Context, Container, and core-api Component views exist as DSL + exported images.
2. **Given** `architecture.md` §7, **Then** ≥ 2 sequence diagrams include alternative/error flows and separate sync/async messages; login, sync, deletion, and induction flows are present.

---

### User Story 3 - Concurrency is safe and documented (Priority: P1)

**Acceptance Scenarios**:

1. **Given** two concurrent sync pushes for the same record, **Then** LWW holds and no update is lost.
2. **Given** two concurrent settlement confirmations, **Then** exactly one state change and one audit entry result.
3. **Given** `docs/architecture/backend-architecture.md`, **Then** the isolation-level table lists every transactional use case and its level.

---

### User Story 4 - Tracking and final audit (Priority: P2)

**Acceptance Scenarios**:

1. **Given** GitHub and Jira, **Then** 012–021 tasks exist as issues with labels, milestones, and board status.
2. **Given** the end of Sprint 5, **Then** `specs/RUBRIC-COVERAGE.md` shows every committed item with Done + evidence link or a written reason.
3. **Given** staging, **Then** `https://api-staging.${DOMAIN}/docs` serves Swagger UI with try-it-out, and every operation shows 200 and 4xx examples.

### Edge Cases

- Figma free-plan limits: use one file with pages per area; if the team lacks edit seats, the designer owns the file and shares a view link.
- Pending mockups change after Figma frames are built: frames are updated in the same PR that records the approval.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: A Figma file with library, mobile frames, admin frames, and prototype flows MUST exist and be linked from `README.md` (rubric #1).
- **FR-002**: `docs/architecture/c4/workspace.dsl` with exports MUST provide Context, Container, and Component views (rubric #7).
- **FR-003**: Sequence diagrams MUST cover the listed flows with alternative paths and sync/async distinction (rubric #14).
- **FR-010**: The UoW MUST support per-transaction isolation with serialization-retry, applied as clarified, with concurrency tests (rubric #17).
- **FR-020**: The board MUST hold 012–021 issues with assignees (once assigned), labels, milestones, status, and PR links (rubric #16).
- **FR-021**: Swagger UI MUST be reachable on staging (rubric #4).
- **FR-030**: A final audit MUST update `specs/RUBRIC-COVERAGE.md` and `docs/grading-rubric.md` status columns with evidence (roadmap Sprint 5).

### Key Entities

Not applicable.

## Success Criteria *(mandatory)*

- **SC-001**: 100% of committed rubric items (#1–#62) have Done status with an evidence link, or a documented reason, at the final audit.
- **SC-002**: All 29 screens/modals appear in Figma; ≥ 8 journeys are clickable.
- **SC-003**: Concurrency tests run 1,000 parallel iterations with 0 lost updates.

## Assumptions

- Features 001–020 deliver their own rubric evidence; this feature only fills the gaps listed above.
