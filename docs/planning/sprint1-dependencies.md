# Sprint 1 Dependency Map

How the 440 Sprint 1 tasks depend on each other: which features block which, which tasks wait on a design approval, and the explicit task-to-task links. Use it with [`sprint1-task-distribution.md`](sprint1-task-distribution.md). Source of truth for task text: `specs/0NN-*/tasks.md`. Machine-readable list: [`sprint1-assignments.csv`](sprint1-assignments.csv).

## 1. Feature dependency graph

```mermaid
flowchart LR
  F001[001 repo-foundations] --> F002[002 ci-cd-local-env]
  F001 --> F003[003 data-model]
  F001 --> F004[004 receipt-ui-kit]
  F003 --> F005[005 onboarding-auth]
  F004 --> F005
  F002 --> F005
  F005 --> F006[006 sms-ingestion]
  F003 --> F006
  F006 --> F007[007 classification-cascade]
  F005 --> F007
  F007 --> F008[008 ledger]
  F006 --> F008
  F008 --> F009[009 accounts]
  F005 --> F010[010 crypto-portfolio]
  F003 --> F010
  F008 --> F011[011 dashboard]
  F009 --> F011
  F010 --> F011
  F007 --> F011
```

**Critical path**: `001 → 003 → 004 → 005 → 006 → 007 → 008 → 011`. Every day saved on 001, 003, and 004 moves every screen forward. These three get the most experienced people and are reviewed first.

A feature edge means *some* tasks wait, not all. Each feature's Setup/Foundational phase and its data/design tasks usually start without waiting (see §4).

## 2. Rules that apply to every task (implicit dependencies)

| Rule | Meaning |
|---|---|
| Phase order | Inside a feature, user-story phases start after that feature's **Setup** and **Foundational** phases are merged. |
| Test first | A task that says *Write tests, then implement* is one task; a separate **Tests for User Story N** block must be merged (red) before the matching implementation tasks. |
| Contracts are fixed | REST (`services/core/api/openapi.yaml`), gRPC/events (`proto/`), the template schema, and the taxonomy are sealed. Front, back, and AI build against them with fakes, so they **do not** wait for each other's implementation, only for the contract. |
| Kit before screens | Every `[front]` screen task needs the 004 widgets it uses and the 004 route map (004 T029). |
| Repositories before data screens | Any task reading or writing device data needs 003 US2 repositories. |
| `[P]` | Safe to run in parallel with other `[P]` tasks of the same phase. |

## 3. Design gates (human designer: Mohammad Yavari)

These tasks cannot start until the named mockup is **APPROVED** in `docs/design-system/SCREEN_CATALOG.md`. Approving early unblocks 5 people.

| Mockup | Made by task | Blocks |
|---|---|---|
| c01 Jalali date picker | 004 T001 | 004 T034, 008 T008 (custom range), 008 T013 (date field) |
| c02 skeleton | 004 T002 | 004 T031 |
| c03 empty states | 004 T003 | 004 T032, 007 T035 (empty), 009 T005 (empty), 010 T015 (empty), 011 T006 |
| c04 error/snackbar | 004 T004 | 004 T033 |
| c05 Budget placeholder | 004 T005 | 004 T030 |
| c06 onboarding/auth states | 005 T001 | 005 T029, 005 T036, 005 T041 |
| c07 feedback consent | 007 T001 | 007 T040 (release build) |
| c08 NL search + trash | 008 T001 | 008 T017, 008 T021 |
| M07 delete (re-approve) | 003 T001 | 008 T020 |
| M09 add card (re-approve) | 003 T001 | 009 T007, 009 T009 |

Recommended order for the designer: **c06 → c01 → c03 → M07/M09 → c08 → c02/c04/c05 → c07**. That order follows who is blocked first.

## 4. Start-anytime work (no code dependency)

Data, docs, and design tasks that only need the sealed contracts. Give these to anyone who is waiting.

| Task | Owner | What |
|---|---|---|
| 001 T002 | Mahziar Mirazimi | Add .editorconfig at repo root: LF, final newline, UTF-8; 2-space indent for … |
| 001 T003 | Mahziar Mirazimi | Extend .gitignore for Go (/services/core/bin/), Python (.venv/, __pycache__/ … |
| 001 T004 | Mahziar Mirazimi | Add .tool-versions pinning go 1.24+ (minimum), python 3.12, flutter stable … |
| 001 T005 | Mohammad Yavari | Add IBM Plex Mono 400 and 500 TTF files plus OFL.txt to … |
| 001 T012 | Mahziar Mirazimi | Write testdata/money-format-vectors.json: ≥ 20 cases of {rials (string int64) … |
| 001 T013 | Mahziar Mirazimi | Write testdata/pii-redaction-vectors.json: ≥ 25 {input, expected} cases … |
| 001 T014 | Mahziar Mirazimi | Write scripts/db/bootstrap.sql: create owner roles sf_core and sf_ai (LOGIN … |
| 002 T010 | Sadra Sefidgari | Write .github/pull_request_template.md with the six sections and checklist in … |
| 002 T011 | Sadra Sefidgari | Write issue forms .github/ISSUE_TEMPLATE/{task.yml,bug.yml,spike.yml} (each … |
| 002 T012 | Mahziar Mirazimi | Write .github/CODEOWNERS covering services/core/**, services/ai/** … |
| 002 T013 | Sadra Sefidgari | Write .github/labels.yml with every label, color, and description in contracts … |
| 002 T014 | Sadra Sefidgari | Write .github/dependabot.yml: weekly Saturday 06:00 Asia/Tehran; ecosystems … |
| 002 T015 | Mahziar Mirazimi | Write docs/security/dependency-review.md: scanners and triggers (research R11 … |
| 003 T005 | Mohammad Yavari | Add make docs-diagrams (pinned npx --yes @mermaid-js/mermaid-cli@11) that … |
| 003 T006 | Mohammad Yavari | Replace docs/features-and-scope.md §5 table definitions with a summary plus a … |
| 003 T007 | Mohammad Yavari | Update docs/architecture/architecture.md §9.2 (replace the ERD with a link + … |
| 006 T001 | Sadra Sefidgari | Write catalog/templates/banks.yaml for blubank, bank-mellat, bank-melli … |
| 006 T002 | Mahziar Mirazimi | Implement scripts/catalog/scrub_check.py per FR-040 (Luhn 16-digit, IR+24 … |
| 006 T003 | Sepehr Narimani | Write testdata/scrubber-vectors.json (≥ 40 synthetic cases: cards with … |
| 006 T004 | Sadra Sefidgari | Draft a constitution clarification PR text in … |
| 006 T013 | Sadra Sefidgari | Write catalog/templates/ignore.yaml (ads, loan offers, OTP/2FA with purge_body … |
| 006 T015 | Sadra Sefidgari | Write catalog/templates/bank-mellat.yaml: templates for purchase, ATM … |
| 006 T016 | Sadra Sefidgari | Write catalog/templates/bank-melli.yaml (same message-type coverage as T015) |
| 006 T017 | Sadra Sefidgari | Write catalog/templates/blubank.yaml (SMS and in-app notification formats) |
| 006 T018 | Sadra Sefidgari | Write catalog/templates/bank-pasargad.yaml (SMS + Vipod notification formats) |
| 006 T019 | Sadra Sefidgari | Write catalog/templates/bank-saderat.yaml |
| 006 T020 | Sadra Sefidgari | Write catalog/templates/bank-tejarat.yaml |
| 007 T003 | Roham Izadidoost | Write catalog/taxonomy/synonyms.fa.yaml (≥ 3 Persian/English synonyms per leaf … |
| 007 T004 | Roham Izadidoost | Write services/ai/src/smartfinance_ai/seed/merchants_v1.yaml: ≥ 500 Iranian … |
| 007 T005 | Roham Izadidoost | Write golden sets services/ai/evals/data/golden_v1.jsonl (≥ 300 items per … |
| 010 T002 | Mohammad Yavari | Write testdata/crypto-address-vectors.json (≥ 40 cases from public … |
| 010 T003 | Mohammad Yavari | Write services/core/config/crypto_tokens.yaml (USDT/USDC contracts + decimals … |

The six bank-template tasks (006 T015–T020) need **real bank SMS layouts with synthetic values**. Anyone on the team who receives SMS from those banks can draft fixtures; the owner reviews.

## 5. Cross-feature handoffs (who waits on whom)

| Producer | Hands over | Consumers |
|---|---|---|
| Amirhossein (001 front) | Flutter shell, theme, vault, generated client (001 US4/US5) | all front |
| Mohammad Y. + Sadra (001 back) | Go skeleton, money kernel, error pipeline, Wire (001 US2/US3/US5/US7) | all back |
| Mahziar (001/002 devops) | Makefile, codegen, CI, Compose stack with Postgres/Redis/RabbitMQ | everyone |
| Mohammad Y. (003 back) + Sepehr (003 front) | core/ai tables + device repositories | 005–011 |
| Aria (004) | kit widgets, formatters, route map (T029) | all screen tasks in 005–011 |
| Amirhossein (005) | tokens/API client, capture mode, lock, redirect hook | 006, 007, 008, 010, 011 |
| Sepehr (006) | ingestion pipeline, classifier port, scrubber, unlinkTransfer | 007, 008, 011 |
| Sadra + Roham + Sepehr (007) | classify API (Sadra), AI service (Roham), M01 picker, corrections, review banner (Sepehr) | 008, 011 |
| Mohammad Amin (008) | ledger queries, computedBalanceProvider, account picker M08 | 009, 011 |
| Aria (009) | accountsProvider, hideBalancesProvider | 011 |
| Mohammad Y. + Sepehr (010) | crypto proxy (Mohammad Y.), cryptoTotalProvider (Sepehr) | 011 |

To avoid waiting, consumers build against **fakes of the interface** listed in each feature's `contracts/README.md`, then switch to the real provider when it merges.

## 6. Explicit task-to-task links

Links written in task text (`depends on`, `blocked by`, `after`, cross-feature references). Format `feature/task`.

| Task | Owner | Waits on |
|---|---|---|
| 001/T016 | Mahziar Mirazimi | 001/T015 (Mahziar) |
| 001/T026 | Mohammad Yavari | 001/T023 (Sadra) |
| 001/T059 | Mahziar Mirazimi | 001/T053 (Mahziar) |
| 001/T074 | Amirhossein Rastegar | 001/T067 (Amirhossein) |
| 001/T077 | Amirhossein Rastegar | 001/T066 (Amirhossein), 001/T069 (Amirhossein) |
| 003/T030 | Mohammad Yavari | 003/T025 (Mohammad), 003/T026 (Mohammad), 003/T029 (Mohammad) |
| 003/T032 | Roham Izadidoost | 003/T027 (Roham) |
| 003/T033 | Mahziar Mirazimi | 002/T003 (Sadra), 003/T035 (Mohammad) |
| 004/T009 | Aria Doostkhah | 004/T007 (Aria), 004/T008 (Aria) |
| 004/T019 | Aria Doostkhah | 004/T012 (Aria), 004/T018 (Aria) |
| 004/T023 | Aria Doostkhah | 004/T013 (Aria), 004/T014 (Aria), 004/T022 (Aria) |
| 004/T030 | Aria Doostkhah | 004/T005 (Mohammad) |
| 004/T031 | Aria Doostkhah | 004/T002 (Mohammad) |
| 004/T032 | Aria Doostkhah | 004/T003 (Mohammad) |
| 004/T033 | Aria Doostkhah | 004/T004 (Mohammad) |
| 004/T034 | Aria Doostkhah | 004/T001 (Mohammad), 004/T009 (Aria) |
| 004/T035 | Aria Doostkhah | 004/T031 (Aria), 004/T034 (Aria) |
| 005/T019 | Amirhossein Rastegar | 005/T011 (Amirhossein), 005/T013 (Amirhossein) |
| 005/T029 | Amirhossein Rastegar | 005/T001 (Mohammad) |
| 005/T036 | Amirhossein Rastegar | 005/T001 (Mohammad) |
| 005/T041 | Mohammad Amin Bahari | 005/T001 (Mohammad) |
| 006/T007 | Mahziar Mirazimi | 006/T014 (Sepehr) |
| 006/T012 | Mahziar Mirazimi | 006/T015 (Sadra), 006/T020 (Sadra) |
| 006/T014 | Sepehr Narimani | 006/T021 (Sepehr) |
| 006/T016 | Sadra Sefidgari | 006/T015 (Sadra) |
| 006/T021 | Sepehr Narimani | 006/T014 (Sepehr) |
| 006/T046 | Sadra Sefidgari | 006/T004 (Sadra) |
| 007/T014 | Roham Izadidoost | 007/T009 (Roham) |
| 007/T040 | Sepehr Narimani | 007/T001 (Mohammad) |
| 008/T017 | Mohammad Amin Bahari | 008/T001 (Mohammad) |
| 008/T020 | Mohammad Amin Bahari | 003/T001 (Mohammad) |
| 008/T021 | Mohammad Amin Bahari | 008/T001 (Mohammad) |
