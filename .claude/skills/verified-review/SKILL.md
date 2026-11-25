---
name: verified-review
description: Comprehensive quality, security, and invariant audit protocol before submitting pull requests.
---

# Verified Code Review & PR Audit Playbook

Autonomous agents must run this checklist before opening any Pull Request.

## 1. 5-Point Self-Check

### Check 1: Scope Containment
- Run `git status` and `git diff --stat`.
- Verify only files directly related to the issue/task were modified.
- Verify no stray files, IDE configs, temporary data, or unintended edits are staged.

### Check 2: Test Rigor & Verification Pass
- Tests are present and cover happy path, error paths, and boundary conditions.
- Run the verification command relevant to the service:
  - Core: `cd services/core && go test -v -race ./... && golangci-lint run`
  - AI: `cd services/ai && uv run pytest && uv run ruff check .`
  - Mobile: `cd apps/mobile && flutter test && flutter analyze`
- Zero test failures, zero race conditions, zero lint errors.

### Check 3: System Invariants (INV-1 through INV-10)
- **INV-1 & 2**: No raw PII in tests or code. Card numbers must be synthetic test vectors with valid Luhn checksums.
- **INV-4**: No direct client-to-AI ingress routes added.
- **INV-5**: No cross-schema joins between `core` and `ai`.
- **INV-7**: Currency is modeled strictly as `int64` minor units (Rials). Zero floating-point arithmetic for money.
- **INV-8**: Crypto is read-only. Zero private keys, seed phrases, or transaction signing.
- **INV-10**: Sealed contracts (`openapi.yaml`, `proto/`) are intact unless formally approved.

### Check 4: Documentation & Traceability
- The task item in `specs/0NN-*/tasks.md` is checked: `- [x] T0XX: ...`.
- PR description explicitly contains `Closes #<ISSUE_NUM>`.

### Check 5: Clean Git History
- Rebased on latest `origin/main`.
- Commit messages follow Conventional Commits (`feat(core): ...`, `fix(ai): ...`).
- Commit body explains the "Why" and design rationale.
