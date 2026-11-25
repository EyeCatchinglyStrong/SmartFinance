# Contracts: Settings & Security (015)

No REST/gRPC changes. Internal:

| Interface | Owner | Consumers |
|---|---|---|
| `syncStatusProvider` (`SyncStatus` interface, stub `unavailable`) | 015 (interface), 016 (implementation) | S14, M05 `backup_completed` |
| `AppLockController.setTimeout`, `changePin` | 005 (added here if missing) | S14 |
| Route `/settings` | 015 | c15 app menu |
| Route `/privacy` link | 017 | S14 |
