# Implementation Plan: Opt-In Encrypted Cloud Sync & Restore

**Branch**: `016-cloud-sync` (`sprint4/feat/core-sync` [back], `sprint4/feat/app-sync` [front], from `main`) | **Date**: 2026-11-15 | **Spec**: [spec.md](spec.md)

## Summary

- **Backend**: `sync` use case: per-table field allow-lists, LWW upsert, DEK envelope encryption of identifying fields (ADR-0008), global `server_seq` sequence, `monthly_rollups` maintained in the same UoW transaction, pull by cursor, replica delete, rollup-backed dashboard summary, deletion-registry handler.
- **Device**: drift change-tracking triggers into `sync_changes`, `SyncEngine` (push → pull, resumable batches, backoff), WorkManager periodic job, `syncStatusProvider` implementation for S14, c20/c21/c22 sheets, M05 `backup_completed`.
- **Contracts**: sealed in `openapi.yaml` tag `sync` ([contracts/openapi-sync.yaml](contracts/openapi-sync.yaml)).

## Technical Context

Go 1.24 + Gin + GORM, Postgres 16, Redis (idempotency, rate limit) · Dart/Flutter, drift, `workmanager` · Testing: Go unit/property (LWW ordering), integration (Postgres), Dart unit, migration, two-emulator patrol · Performance: push 500 p95 < 400 ms, summary p95 < 300 ms · Constraints: INV-1, INV-3, INV-5, INV-7, INV-9, ADR-0008.

## Constitution Check

| Rule | Status | Evidence |
|---|---|---|
| Art. I | PASS | `[back]`, `[front]`, `[design]`, `[devops]` split |
| Art. II §2 | PASS | `sync` paths sealed in this plan |
| Art. VII | PASS w/ gate | c20–c22 + S14/M05 re-approval pending |
| INV-1/3 | PASS | Deny-by-default table allow-list; device remains authoritative |
| INV-9 | PASS | Admin gets counts only |

## Project Structure

```text
services/core/migrations/0000NN_core_replica.{up,down}.sql
services/core/internal/domain/entities/replica.go
services/core/internal/domain/ports/replica_repository.go
services/core/internal/usecase/sync/{push.go,pull.go,lww.go,allowlist.go,rollups.go,status.go,delete_replica.go,summary.go}
services/core/internal/infrastructure/persistence/repository/replica_repository.go
services/core/internal/infrastructure/envelope/user_fields.go
services/core/internal/presentation/controllers/v1/{sync_controller.go,dashboard_controller.go}
apps/mobile/lib/core/sync/{sync_engine.dart,change_tracker.dart,sync_mapper.dart,sync_scheduler.dart,sync_status_impl.dart}
apps/mobile/lib/features/sync/{consent_sheet.dart,restore_sheet.dart,turn_off_sheet.dart}
testdata/sync-lww-vectors.json
```

## Complexity Tracking

| Item | Why needed | Simpler option rejected because |
|---|---|---|
| `server_seq` global sequence | Gap-free per-user cursor ordering for pull | `updated_at` cursors miss same-timestamp writes and device clock skew |
| Rollups in push transaction | QA-7 summary latency; rubric #17 atomic op | Async rollup worker adds eventual-consistency bugs for little gain at MVP scale |
