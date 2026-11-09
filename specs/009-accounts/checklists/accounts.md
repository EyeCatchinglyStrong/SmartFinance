# Accounts Requirements Checklist

**Purpose**: Requirements-quality review of card-data privacy, balance rules, and account lifecycle.
**Created**: 2026-11-06
**Feature**: [spec.md](../spec.md)

**Review Ownership**: Reviewer-owned. `[x]` means the requirement-quality criterion is satisfied, not that implementation is done.

- [ ] CHK001 Is every place the full card number could persist (DB, logs, crash breadcrumbs, IME learning, clipboard) addressed? [Coverage, Spec §FR-010, Research R2]
- [ ] CHK002 Is the displayed-balance rule (reported vs computed, labels, total scope) unambiguous? [Clarity, Spec Clarifications, FR-002]
- [ ] CHK003 Is the hide-balances behavior defined for every screen showing amounts? [Consistency, Spec §FR-003]
- [ ] CHK004 Are archive vs delete conditions and their visibility effects specified? [Completeness, Spec §FR-030, US4]
- [ ] CHK005 Is behavior defined when a manual card later appears in SMS? [Edge Case, Spec Clarifications]
- [ ] CHK006 Is the M09 re-approval dependency mapped to blocked tasks? [Traceability, Plan]
