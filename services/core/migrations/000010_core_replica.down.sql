-- 000010_core_replica.down.sql
DROP VIEW IF EXISTS core.replica_changes;
DROP TABLE IF EXISTS core.monthly_rollups;
DROP TABLE IF EXISTS core.sync_devices;
DROP TABLE IF EXISTS core.replica_budgets;
DROP TABLE IF EXISTS core.replica_rules;
DROP TABLE IF EXISTS core.replica_user_categories;
DROP TABLE IF EXISTS core.replica_transaction_splits;
DROP TABLE IF EXISTS core.replica_transactions;
DROP TABLE IF EXISTS core.replica_accounts;
DROP SEQUENCE IF EXISTS core.replica_seq;
