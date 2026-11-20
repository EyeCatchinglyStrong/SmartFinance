# Implementation Plan: Shared Spaces & Bill Splitting

**Branch**: `013-shared-spaces` (`sprint4/feat/core-spaces` [back], `sprint4/feat/app-spaces` [front], from `main`) | **Date**: 2026-11-15 | **Spec**: [spec.md](spec.md)

## Summary

- **Backend**: `spaces` use case in clean architecture (domain entities, ports, GORM repositories, UoW), per-space DEK envelope encryption for nicknames/names/descriptions, largest-remainder split allocation from `kernel/money`, server-computed balances and greedy settlement plan, invite codes stored as HMAC with rate-limited join, idempotent writes, audit entries, deletion-registry handler.
- **Device**: S11 and S12 screens bound to the generated Dart client, a drift `space_cache` for offline reading, c12–c14 sheets after approval, S05 «اشتراک در فضا», on-device share summary (text + PNG).
- **Contracts**: sealed in `services/core/api/openapi.yaml` (tag `spaces`), recorded in [contracts/openapi-spaces.yaml](contracts/openapi-spaces.yaml).

## Technical Context

Go 1.24 + Gin + GORM, Postgres 16 (`core` schema), Redis (rate limit, idempotency), Dart/Flutter (Riverpod, drift, `share_plus`) · Testing: Go unit + property (`testing/quick`/rapid), integration with Postgres testcontainer, Dart unit/widget/golden, two-device patrol · Constraints: INV-5 (core only), INV-7, INV-9 (admin sees nothing), ADR-0008.

## Constitution Check

| Rule | Status | Evidence |
|---|---|---|
| Art. I | PASS | `[back]`, `[front]`, `[design]`, `[devops]` tasks split |
| Art. II §2 | PASS | openapi `spaces` paths sealed in this plan |
| Art. VII | PASS w/ gate | S11/S12 approved; c12–c15 pending → blocked tasks listed |
| INV-2/7/9 | PASS | Nicknames encrypted, not SMS-derived; MinorUnits strings; no admin route |

## Project Structure

```text
services/core/migrations/0000NN_core_spaces.{up,down}.sql
services/core/internal/domain/entities/space*.go
services/core/internal/domain/ports/space_repository.go
services/core/internal/usecase/spaces/{create.go,join.go,expenses.go,balances.go,settlement_plan.go,settlements.go,members.go}
services/core/internal/infrastructure/persistence/repository/space_repository.go
services/core/internal/infrastructure/envelope/space_keys.go
services/core/internal/presentation/controllers/v1/spaces_controller.go
testdata/split-allocation-vectors.json
apps/mobile/lib/features/spaces/{spaces_page.dart,space_detail_page.dart,space_controller.dart,space_cache.dart,create_join_sheet.dart,add_expense_sheet.dart,space_settings_sheet.dart,share_summary.dart,split_allocator.dart}
apps/mobile/lib/features/ledger/detail/share_to_space_action.dart
```

## Complexity Tracking

| Item | Why needed | Simpler option rejected because |
|---|---|---|
| Per-space DEK | Nicknames are shared across users, so a per-user DEK can't decrypt for others | Plaintext nicknames would leak identifying text in DB/backups |
