---

description: "Task list for 021-rubric-closeout"
---

# Tasks: Rubric Close-Out (Cross-Cutting Evidence)

**Input**: `specs/021-rubric-closeout/`

**Prerequisites**: Approved mockups (catalog), 001 UoW, 013/016 for the concurrency flows (tests can start against their repositories as soon as those merge), 019 staging host.

**Tests**: Required for the isolation work; render checks for diagrams.

**Sprint**: T001–T008 in Sprint 3; T009–T010 when 013/016 land (Sprint 4); T011–T013 in Sprint 5.

## Design Gate

Figma reproduces approved mockups only; designer review for fidelity (T003).

## Format: `[ID] [P?] [Story] [domain] Description`

---

## Phase 1: User Story 1 - Figma prototype (Priority: P1) 🎯 MVP

- [ ] T001 [design] Build the Figma component library page from Receipt tokens (colors, type, 0 px corners): buttons, inputs, slips/cards, stamps, chips, sheets, keypad, bottom nav, with variants and states (rubric #1 "base components")
- [ ] T002 [design] Build frames for S01–S16, M01–M10 (420 px) and A01–A03 (1440 px) plus c01–c08 states from the approved PNGs; mark pending screens «در انتظار تأیید»
- [ ] T003 [design] Wire prototype flows: onboarding → dashboard → review queue → ledger → detail/split; manual entry; budget; crypto add; spaces settle; settings → privacy → shred; admin login → studio → publish → quality; add the view link to `README.md` and `specs/RUBRIC-COVERAGE.md` #1 (SC-002)

---

## Phase 2: User Story 2 - Architecture evidence (Priority: P1)

- [x] T004 [P] [back] Write `docs/architecture/c4/workspace.dsl` (System Context, Container incl. mobile app, core-api, core-worker, ai-api, ai-worker, admin-web, Postgres, Redis, RabbitMQ, external providers; Component view of core-api's clean-architecture layers and modules) and export PNGs via `structurizr-cli` in Docker; link from `architecture.md` (rubric #7)
- [x] T005 [P] [back] Add `alt`/`opt`/`break` error branches to the existing §7 sequence diagrams (7.1 parse failure → generic fallback, 7.3 job failure → retry/DLQ, 7.4 no consent, 7.5 PII gate rejection) and use `-)` for async messages consistently (rubric #14)
- [x] T006 [P] [back] Add new sequence diagrams: §7.0 phone OTP login (CAPTCHA missing/invalid, rate-limited, wrong code with remaining attempts, refresh reuse), §7.6 sync push/pull (stale, clock skew, 429 backoff), §7.7 account deletion (offline → pending retry), §7.9 template induction → admin publish (k < 3, AI down); render with `make docs-diagrams` (rubric #14)
- [ ] T007 [P] [devops] CI check that every Mermaid block in `docs/architecture/*.md` renders (mermaid-cli in Docker) and that `c4/exports/` is newer than `workspace.dsl`

---

## Phase 3: User Story 4 - Board for new tasks (Priority: P2)

- [ ] T008 [devops] Extend `scripts/planning/github_issues_sync.py` and `jira_sync.py` to include features 012–021 with type labels (`feature`/`chore`; `bug` reserved for defects), one milestone per feature, and estimates from `docs/planning/next-tasks.md`; dry run, then export; add the issues to the Projects board (Todo / In Progress / Done) (rubric #16)

---

## Phase 4: User Story 3 - Isolation level (Priority: P1)

- [x] T009 [back] Write tests, then add `WithIsolation(level)` to the UoW and `tx_retry.go` (retry SQLSTATE `40001`/`40P01` up to 3 times with jitter); document the per-use-case isolation table in `backend-architecture.md` (READ COMMITTED default; REPEATABLE READ for sync push and settlement confirm) (FR-010, rubric #17)
- [ ] T010 [back] Write `tests/integration/concurrency_test.go`: 1,000 parallel iterations of competing sync pushes for one record and competing settlement confirmations → 0 lost updates, exactly one state change and audit entry (SC-003)

---

## Phase 5: Final audit (Sprint 5)

- [ ] T011 [devops] Verify Swagger UI at `https://api-staging.${DOMAIN}/docs` (staging `APP_ENV`), try-it-out works with a test token, and every operation shows 200 + 4xx examples; fix gaps or file issues (rubric #4)
- [ ] T012 [back] Final rubric audit: walk #1–#62 in `docs/grading-rubric.md`, confirm each definition-of-done bullet with an evidence link, update `specs/RUBRIC-COVERAGE.md` and the rubric status column; list any remaining gap with owner and reason (FR-030, SC-001)
- [ ] T013 [P] [back] Prepare the demo script `docs/demo/rubric-walkthrough.md` mapping each rubric item to where it is shown live (URL, command, or screen)

---

## Dependencies & Execution Order

```text
T001 → T002 → T003 ; T004–T007 in parallel ; T008 after tasks.md files merge
T009 → T010 (needs 013 T014 and 016 T010)
T011 after 019 staging; T012–T013 last
```

## Working without waiting

Each cross-team dependency below has a way to start now. Contracts are sealed, so coding against them, with fakes, is safe.

| Depends on | Owned by | How to start without it |
|---|---|---|
| Concurrency flows (T010) from 013 and 016 | 013/016 back | Write the sync-push half as soon as 016 T010 merges and the settlement half after 013 T014; both have the same owner in the current plan. |
| Staging Swagger check (T011) | 019 devops | Owned by the staging owner; last step of the sprint. |
| Final audit (T012) | everyone | By design it runs last. |

## Notes

- Issue export labels: per tag + `feature:021-rubric-closeout`; milestone `021 rubric-closeout`.
