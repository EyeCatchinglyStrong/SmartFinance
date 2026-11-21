-- 000012_perf_indexes.up.sql
-- Performance hardening indexes for replica sync pull, 7-day parse stats, and open proposals (020 T013).

CREATE INDEX IF NOT EXISTS replica_transactions_user_updated_idx
    ON core.replica_transactions (user_id, updated_at DESC);

CREATE INDEX IF NOT EXISTS template_parse_stats_tpl_day_idx
    ON core.template_parse_stats (template_id, day);

CREATE INDEX IF NOT EXISTS template_proposals_status_created_idx
    ON core.template_proposals (status, created_at DESC);
