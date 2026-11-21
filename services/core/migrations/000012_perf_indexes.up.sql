-- 000012_perf_indexes.up.sql
-- Performance hardening indexes for spaces expenses, replica sync pull, and 7-day parse stats (020 T013).

CREATE INDEX IF NOT EXISTS space_expenses_space_occurred_idx
    ON core.space_expenses (space_id, occurred_at DESC);

CREATE INDEX IF NOT EXISTS replica_records_user_table_updated_idx
    ON core.replica_records (user_id, table_name, updated_at DESC);

CREATE INDEX IF NOT EXISTS template_parse_stats_tpl_day_idx
    ON core.template_parse_stats (template_id, day);
