# ADR-0001: Local-first, device is the system of record

- **Status:** Proposed
- **Date:** 2026-10-18
- **Deciders:** All leads
- **Supersedes / Superseded by:** —

## Context

The product reads bank SMS, the most sensitive permission on Android. FS §5 states that "main financial data stays on the user's device, encrypted" and that the admin never sees transaction content. FS also lists optional cloud sync (module 4), a web surface, and shared spaces (phase 3), and all of these need server-side data. We have to decide where the truth lives, because that one choice shapes sync, security, the dashboard, and backend scope.

## Decision

The **device is the system of record**. It is fully functional with no cloud account: ingestion, ledger, budgets, dashboard, and insights all run locally. The cloud provides **knowledge** (templates, taxonomy, merchant dictionary), **compute** (classification of uncertain items), and, **only for users who opt in**, a **replica** of canonical (already scrubbed) transactions for backup, restore, and read-only web.

## Alternatives considered

| Option | Pros | Cons |
|--------|------|------|
| **A. Local-first + opt-in replica (chosen)** | Strongest privacy default. Works offline. Server breach exposes nothing for most users. Smaller server load. | Sync logic needed. Support and debugging harder. Web needs opt-in. |
| B. Cloud-first (server is truth) | Simple multi-device and web. Easy analytics. | Breaks the core privacy promise. Raises Play-policy risk. A server breach is catastrophic. |
| C. Local-first + end-to-end encrypted sync | Server never reads data | No server-side aggregation, so the backend-performance work (FS #45) can't happen there. Key recovery UX is hard. Shared spaces need group key management. Too costly for one semester. |
| D. Device only, no server data at all | Maximum privacy | No backup (lost phone = lost history). No web. No shared spaces ever. |

## Consequences

**Positive**
- Meets G1 without depending on policy alone. For the default user, the server holds nothing to leak.
- Offline-capable by design (QA-3).
- Server load shrinks to the escalated long tail, which supports ADR-0003.

**Negative / accepted trade-offs**
- Two places implement aggregation: the device (always) and `core` (for synced users). The shared canonical schema (§9.2) limits the drift.
- MVP sync is last-writer-wins with a single writer. Multi-writer is deferred.
- Support can't inspect a user's data. Mitigated by an opt-in scrubbed diagnostic export.

## Revisit when

- Multi-device editing becomes an MVP requirement. Then upgrade sync to HLC/CRDT.
- Shared spaces start (phase 3). Write a separate ADR for space data ownership.
- A course or business requirement needs server-side analytics on all users.
