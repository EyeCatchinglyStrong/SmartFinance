# Dashboard Requirements Checklist

**Purpose**: Requirements-quality review of S02 figure definitions, states, and M05 behavior.
**Created**: 2026-11-06
**Feature**: [spec.md](../spec.md)

**Review Ownership**: Reviewer-owned. `[x]` means the requirement-quality criterion is satisfied, not that implementation is done.

- [ ] CHK001 Is net worth defined precisely (which accounts, which balance, crypto exclusions, stale handling)? [Clarity, Spec Clarifications, FR-002]
- [ ] CHK002 Are month-spend rules consistent with the 008 total definition (transfers, excluded, splits)? [Consistency, Spec §FR-003, 008 FR-003]
- [ ] CHK003 Are empty/partial states defined for every S02 slice? [Coverage, Spec US1 AS6, Edge Cases]
- [ ] CHK004 Is the hidden budget line justified and traceable to the out-of-scope decision? [Traceability, Spec §FR-005]
- [ ] CHK005 Are M05 read/dismiss semantics and in-scope actions unambiguous? [Clarity, Spec §FR-010, Clarifications]
- [ ] CHK006 Are performance and live-update targets measurable with a defined dataset? [Measurability, Spec §SC-002]
