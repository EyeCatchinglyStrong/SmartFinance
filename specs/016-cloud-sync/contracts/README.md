# Contracts: Cloud Sync (016)

| Contract | Authority | Status |
|---|---|---|
| `/v1/sync/{status,push,pull,replica}`, `/v1/dashboard/summary` (tag `sync`) | `services/core/api/openapi.yaml` (fragment [openapi-sync.yaml](openapi-sync.yaml)) | sealed 2026-11-15 |
| Per-table field allow-lists | [data-model.md](../data-model.md), mirrored in Go `allowlist.go` and Dart `sync_mapper.dart` | shared, tested both sides |
| LWW vectors | `testdata/sync-lww-vectors.json` (T003) | shared Go ↔ Dart |

Ports (Go): `ReplicaRepository.Upsert(ctx, userID, []Record) ([]Result, error)`, `Changes(ctx, userID, cursor, limit)`, `DeleteAll(ctx, userID)`, `RollupRepository.Summary(ctx, userID, periodYm)`, `UserDeletionHandler` (017).

Device: `syncStatusProvider` implementation (015 interface), `SyncEngine.syncNow()`, M05 `backup_completed`.
