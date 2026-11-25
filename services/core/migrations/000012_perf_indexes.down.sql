-- 000012_perf_indexes.down.sql

DROP INDEX IF EXISTS core.template_proposals_status_created_idx;
DROP INDEX IF EXISTS core.template_parse_stats_tpl_day_idx;
DROP INDEX IF EXISTS core.replica_transactions_user_updated_idx;
