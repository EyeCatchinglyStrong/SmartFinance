# Implementation Plan: Privacy Audit, Transparency & Crypto-Shredding

**Branch**: `017-privacy-shredding` (`sprint3/feat/core-account-deletion` [back], `sprint3/feat/app-privacy` [front], from `main`) | **Date**: 2026-11-15 | **Spec**: [spec.md](spec.md)

## Summary

- **Backend**: `UserDeletionRegistry` + full `usecase/account/delete.go` (DEK null, handlers, phone scrub, audit, `user.deleted` outbox) behind `DELETE /v1/me` and `DELETE /v1/devices/me`; admin CLI reuses it; backup-restore crypto-shred test.
- **Device**: S15 page (live scrubber, storage facts, JSON download, outbound log entry), `outbound_audit` interceptor on the 005 API client, M02 confirmation, `ShredService` with resumable wipe and pending server deletion.
- **Contracts**: sealed in `openapi.yaml` ([contracts/openapi-account.yaml](contracts/openapi-account.yaml)); event `user.deleted` already in 007's events draft.

## Technical Context

Go 1.24, GORM, outbox (001/007), Redis · Dart/Flutter, drift, `flutter_secure_storage`, SQLCipher, WorkManager · Testing: Go integration with Postgres + RabbitMQ testcontainers, backup-restore test, Dart unit/widget/golden, instrumented Android test for file deletion · Constraints: INV-1, INV-2, INV-9, ADR-0008.

## Constitution Check

| Rule | Status | Evidence |
|---|---|---|
| Art. I | PASS | `[back]`, `[front]`, `[ai]`, `[design]`, `[devops]` split |
| Art. II §2 | PASS | Two DELETE operations sealed here |
| Art. VII | PASS w/ gate | S15/M02 re-approval after copy fix; c23, c24 pending |
| INV-1/2 | PASS | Scrubber local only; outbound log stores field names only |

## Project Structure

```text
services/core/internal/usecase/account/{delete.go,registry.go}
services/core/internal/presentation/controllers/v1/account_controller.go
services/core/cmd/api/admin_user_delete.go
services/core/tests/integration/account_deletion_test.go
scripts/db/test_backup_shred.sh
apps/mobile/lib/features/privacy/{privacy_page.dart,scrubber_panel.dart,storage_facts.dart,outbound_log_page.dart,shred_dialog.dart}
apps/mobile/lib/core/privacy/{shred_service.dart,outbound_audit_interceptor.dart}
apps/mobile/lib/core/db/tables/outbound_audit.dart
docs/security/data-protection.md
```

## Complexity Tracking

None.
