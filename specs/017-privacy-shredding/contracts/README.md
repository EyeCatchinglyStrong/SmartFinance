# Contracts: Privacy & Shredding (017)

| Contract | Authority | Status |
|---|---|---|
| `DELETE /v1/me`, `DELETE /v1/devices/me` | `services/core/api/openapi.yaml` (fragment [openapi-account.yaml](openapi-account.yaml)) | sealed 2026-11-15 |
| Event `user.deleted` (`UserDeleted{contributor_hmac}`) | `specs/007-classification-cascade/contracts/events.proto.draft` → `proto/smartfinance/events/v1/` | owned by 007, unchanged |

Go: `UserDeletionHandler`, `UserDeletionRegistry.Register` (consumed by 005, 013, 016).

Device: `ShredService.shred()`, `outboundAuditProvider`, route `/privacy`, `/privacy/outbound`.
