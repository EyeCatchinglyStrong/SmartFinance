# ADR-0013: Web is admin-only in MVP; user web is read-only in phase 2

- **Status:** Proposed
- **Date:** 2026-10-18
- **Deciders:** Product owner, Frontend lead
- **Supersedes / Superseded by:** —

## Context

The team discussed shipping "Android and web". A browser cannot read SMS, so a user-facing web app can only show data the server holds. Under ADR-0001, that requires the user to opt into sync. FS §7.2 lists Flutter Web for the **admin panel** only.

## Decision

- **MVP**: Flutter Web is used for `admin-web` only (template management, proposals, aggregate quality metrics).
- **Phase 2**: a **read-only** user web dashboard for users who opted into sync, served from the replica and rollups.
- **Later**: editable web, only after sync is upgraded from LWW to multi-writer (ADR-0001 revisit).

## Alternatives considered

| Option | Pros | Cons |
|--------|------|------|
| **A. Admin-only now, read-only user web later (chosen)** | Keeps the privacy default. Small MVP. Same Flutter codebase reused later. | No user web at demo time |
| B. Full user web in MVP | Broader demo | Forces sync and multi-writer conflicts into MVP. Weakens the privacy story. Doubles FE surface. |
| C. No web at all | Smallest scope | Admin tasks would need the mobile app or raw DB access, which is bad for INV-9 |

## Consequences

**Positive**
- MVP scope matches FS §6.4. Avoids the hardest sync problems.

**Negative / accepted trade-offs**
- Demo has no user web. The phase-2 roadmap and the architecture show the path.

## Revisit when

- The instructor or product owner requires a user web for the MVP demo. Then deliver option A's phase-2 read-only dashboard early.
