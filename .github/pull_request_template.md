<!--
PR title: use the commit header format, e.g. `feat(core): implement otp provider`
(types: feat|fix|docs|spec|refactor|test|chore; scopes: core|ai|app|proto|spec|docs|ci).
Branch: sprint<N>/<type>/<short-description>, cut from a fresh `main`.
See docs/guidelines/git-workflow.md.
-->

## 1. Linked task

<!-- Spec task and issue, e.g. `specs/002-ci-cd-local-env/tasks.md` T010. Closes #139 -->

- Task: `specs/NNN-feature/tasks.md` `T0xx`
- Closes #

## 2. Domain

<!-- Exactly one. Split cross-domain work into separate PRs. -->

- [ ] `front`
- [ ] `back`
- [ ] `devops`
- [ ] `ai`
- [ ] `design`

## 3. What and why

<!-- What changed, and why it was needed. The commit bodies explain the details. -->

## 4. How it was tested

<!-- Exact commands and their results. Tests are written first (red), then the code (green). -->

```text
$ command
result
```

## 5. Invariants touched

<!-- Tick every invariant this change touches and say how it is preserved. Leave all unticked if none apply. -->

- [ ] INV-1: raw SMS text stays on the device
- [ ] INV-2: account numbers, card numbers, IBANs, and person names are scrubbed before any network request
- [ ] INV-3: local encrypted SQLite is the system of record
- [ ] INV-4: the client talks only to `core-api` (no direct AI ingress)
- [ ] INV-5: strict `core` / `ai` schema isolation in PostgreSQL
- [ ] INV-6: every AI prediction records full provenance
- [ ] INV-7: money is `int64` minor units in Rials (no floats)
- [ ] INV-8: crypto portfolio is read-only (no keys, seeds, or signing)
- [ ] INV-9: admin endpoints never return per-user financial content
- [ ] INV-10: REST and gRPC contracts are sealed and contract-first

## 6. Screenshots and mockup

<!-- Required for `front` PRs: screenshots of every state, plus the link to the approved mockup in docs/design-system/. Write "n/a" otherwise. -->

## Checklist

- [ ] Tests were written first (red, then green)
- [ ] `make verify` passes
- [ ] Contracts (`openapi.yaml`, `proto/`) are unchanged, or the change was planned in `plan.md`
- [ ] No real financial data (SMS bodies, card numbers, IBANs, names, balances) in code, fixtures, mockups, prompts, or commits
- [ ] Not merged by the author: human review is required
