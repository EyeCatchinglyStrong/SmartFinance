# Crypto Requirements Checklist

**Purpose**: Requirements-quality review of read-only guarantees, address privacy, valuation exactness, and provider resilience.
**Created**: 2026-11-06
**Feature**: [spec.md](../spec.md)

**Review Ownership**: Reviewer-owned. `[x]` means the requirement-quality criterion is satisfied, not that implementation is done.

- [ ] CHK001 Are all secret-input cases (mnemonic lengths, hex keys, WIF keys?) covered by the refusal requirement? [Coverage, Spec §FR-003]
- [ ] CHK002 Is every server surface where an address could leak (logs, traces, metrics, Sentry, cache keys) addressed? [Completeness, Spec §FR-013, Clarifications]
- [ ] CHK003 Is the valuation formula specified with rounding direction and overflow handling? [Clarity, Spec Clarifications, Research R5]
- [ ] CHK004 Are stale, partial-failure, and total-failure behaviors defined for both device and server? [Coverage, Spec US2 AS2–AS3, US4 AS3]
- [ ] CHK005 Are refresh triggers and limits specified so the app can't hammer providers? [Clarity, Spec Clarifications, FR-013]
- [ ] CHK006 Is provider reachability from the hosting region identified as a risk with a mitigation? [Assumption, Spec Assumptions]
- [ ] CHK007 Is the explorer-link privacy disclosure specified? [Completeness, Spec US3 AS3]
