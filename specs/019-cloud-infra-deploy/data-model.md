# Data Model: 019

No schema changes. Operational data:

- Backup files: `/var/backups/smartfinance/smartfinance-<env>-<ts>-{core,ai}.dump.age` (7 days) and `/var/backups/smartfinance/keys/user_keys-<ts>.age` (1 day).
- Metric `smartfinance_backup_last_success_timestamp_seconds{env,schema}` (node-exporter textfile collector).
- Loki labels: `namespace`, `service`, `level`, `pod`.
