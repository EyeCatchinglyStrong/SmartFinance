-- 000012_perf_indexes.down.sql

DROP INDEX IF EXISTS core.template_parse_stats_tpl_day_idx;
DROP INDEX IF EXISTS core.replica_records_user_table_updated_idx;
DROP INDEX IF EXISTS core.space_expenses_space_occurred_idx;
