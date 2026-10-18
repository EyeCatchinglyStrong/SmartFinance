# ADR-0014: Thin Kotlin capture adapter; Dart owns all ingestion logic

- **Status:** Proposed
- **Date:** 2026-10-18
- **Deciders:** Frontend lead, Backend pair
- **Supersedes / Superseded by:** —

## Context

SMS and notification capture must run in native Android code (BroadcastReceiver, NotificationListenerService), often while the Flutter engine isn't running. Parsing, scrubbing, dedupe, and classification could live in Kotlin (always available) or in Dart (shared with the rest of the app). Splitting logic across both languages would mean two implementations to keep consistent.

## Decision

- Kotlin does the **minimum**:
  - filter by bank sender allowlist and package allowlist
  - append `{content_hash, sender, body, received_at, channel}` to an **encrypted, append-only raw inbox**
  - enqueue a unique WorkManager job
- WorkManager starts a **headless Flutter engine** (background isolate), and Dart drains the inbox through a platform channel and runs the whole pipeline.
- Processing is idempotent by `content_hash`. Items are marked processed only after the transaction commits locally.

## Alternatives considered

| Option | Pros | Cons |
|--------|------|------|
| **A. Thin native capture, Dart logic (chosen)** | One implementation of logic. Pure-Dart unit tests. FE team owns it. Durable capture even if processing fails. | Headless engine start cost (~hundreds of ms, batched). Platform channel plumbing. |
| B. Full pipeline in Kotlin | Runs without Flutter | Logic duplicated or split. Fewer team members know Kotlin. Harder to test. |
| C. Capture and process in one step inside the receiver | Simplest | Receivers have ~10 s limits. Crash = lost SMS. Violates QA-3. |

## Consequences

**Positive**
- QA-3 (no lost messages): capture is decoupled from processing.
- Templates (ADR-0006) are executed by one engine only.

**Negative / accepted trade-offs**
- Doze and battery optimization can delay processing (not capture). Acceptable, because the user sees results on next open at the latest.

## Revisit when

- Headless engine startup proves unreliable on target OEM devices. Then move the parser (only) to Kotlin with shared fixtures.
