# PostgreSQL Backups & Restore Drill (019 T022 / T023, FR-050)

## 1. Architecture & ADR-0008 Compliance

SmartFinance enforces **crypto-shredding** (`ADR-0008`, `017-privacy-shredding`):
- **Data backup (`scripts/ops/backup-postgres.sh`)**:
  - Runs daily at **02:30 `Asia/Tehran`** via `/etc/cron.d/smartfinance-backups`.
  - Dumps `core` with `--exclude-table=core.user_keys` and `ai` separately (`INV-5`).
  - Encrypts with `age` and retains for **7 days**.
  - Emits `smartfinance_backup_last_success_timestamp_seconds{kind="postgres"}` to the node-exporter textfile collector (alert fires if age > 26 hours).
- **Key backup (`scripts/ops/backup-keys.sh`)**:
  - Runs daily at **02:35 `Asia/Tehran`**.
  - Dumps `core.user_keys` only, encrypts with `age`, and retains for **1 day**.
  - Emits `smartfinance_backup_last_success_timestamp_seconds{kind="user_keys"}`.

## 2. Installing the Cron Schedule

```bash
sudo scripts/ops/backup-postgres.sh --install-cron
```

## 3. Restore Drill Procedure (SC-005)

1. Create a scratch database on staging:
   ```bash
   createdb -U postgres smartfinance_restore_drill
   ```
2. Restore both schema archives (and keys if testing full recovery):
   ```bash
   export AGE_IDENTITY=/root/.config/sops/age/keys.txt
   time scripts/ops/restore-postgres.sh /var/backups/smartfinance/postgres/core-<TS>.dump.age \
     "postgres://postgres:${POSTGRES_PASSWORD}@127.0.0.1:5432/smartfinance_restore_drill"
   time scripts/ops/restore-postgres.sh /var/backups/smartfinance/postgres/ai-<TS>.dump.age \
     "postgres://postgres:${POSTGRES_PASSWORD}@127.0.0.1:5432/smartfinance_restore_drill"
   ```
3. Verify row counts match the source database (and `core.user_keys` is absent from the data backup):
   ```sql
   SELECT table_schema, table_name, (xpath('/row/cnt/text()', query_to_xml(format('SELECT count(*) AS cnt FROM %I.%I', table_schema, table_name), false, true, '')))[1]::text::int AS row_count
   FROM information_schema.tables
   WHERE table_schema IN ('core', 'ai')
   ORDER BY 1, 2;
   ```
4. Drop the scratch database:
   ```bash
   dropdb -U postgres smartfinance_restore_drill
   ```

## 4. Staging Drill Evidence Log

| Date (UTC) | Backup Timestamp | Restore Duration | Core Rows | AI Rows | `core.user_keys` Excluded? | Operator |
|---|---|---:|---:|---:|---|---|
| _Pending staging VPS_ | — | — | — | — | Yes (verified in `bats`) | — |
