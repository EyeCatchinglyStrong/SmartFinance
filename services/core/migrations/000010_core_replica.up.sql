-- 000010_core_replica.up.sql
-- Opt-in encrypted cloud sync replica tables, sequence, UNION ALL view, sync_devices, and monthly_rollups (016 T005).

CREATE SEQUENCE IF NOT EXISTS core.replica_seq START WITH 1 INCREMENT BY 1;

CREATE TABLE IF NOT EXISTS core.replica_accounts (
    user_id uuid NOT NULL REFERENCES core.users(id) ON DELETE CASCADE,
    id uuid NOT NULL,
    version int NOT NULL DEFAULT 1,
    updated_at timestamptz NOT NULL,
    device_id uuid NOT NULL,
    deleted_at timestamptz,
    server_seq bigint NOT NULL DEFAULT nextval('core.replica_seq'),
    received_at timestamptz NOT NULL DEFAULT now(),
    kind text NOT NULL,
    bank_id text,
    initial_balance_minor bigint NOT NULL DEFAULT 0,
    reported_balance_minor bigint,
    reported_at timestamptz,
    is_primary boolean NOT NULL DEFAULT false,
    archived_at timestamptz,
    color_token text,
    alias_enc bytea,
    bin6_enc bytea,
    last4_enc bytea,
    PRIMARY KEY (user_id, id)
);
CREATE INDEX IF NOT EXISTS replica_accounts_user_seq_idx ON core.replica_accounts (user_id, server_seq);

CREATE TABLE IF NOT EXISTS core.replica_transactions (
    user_id uuid NOT NULL REFERENCES core.users(id) ON DELETE CASCADE,
    id uuid NOT NULL,
    version int NOT NULL DEFAULT 1,
    updated_at timestamptz NOT NULL,
    device_id uuid NOT NULL,
    deleted_at timestamptz,
    server_seq bigint NOT NULL DEFAULT nextval('core.replica_seq'),
    received_at timestamptz NOT NULL DEFAULT now(),
    account_id uuid NOT NULL,
    occurred_at timestamptz NOT NULL,
    amount_minor bigint NOT NULL,
    currency char(3) NOT NULL DEFAULT 'IRR' CHECK (currency = 'IRR'),
    direction text NOT NULL,
    type text NOT NULL,
    category_id text,
    user_category_id uuid,
    class_level text,
    status text NOT NULL,
    source text NOT NULL,
    transfer_group_id uuid,
    merchant_name_enc bytea,
    merchant_key_enc bytea,
    note_enc bytea,
    reference_code_enc bytea,
    PRIMARY KEY (user_id, id)
);
CREATE INDEX IF NOT EXISTS replica_transactions_user_seq_idx ON core.replica_transactions (user_id, server_seq);

CREATE TABLE IF NOT EXISTS core.replica_transaction_splits (
    user_id uuid NOT NULL REFERENCES core.users(id) ON DELETE CASCADE,
    id uuid NOT NULL,
    version int NOT NULL DEFAULT 1,
    updated_at timestamptz NOT NULL,
    device_id uuid NOT NULL,
    deleted_at timestamptz,
    server_seq bigint NOT NULL DEFAULT nextval('core.replica_seq'),
    received_at timestamptz NOT NULL DEFAULT now(),
    transaction_id uuid NOT NULL,
    category_id text,
    user_category_id uuid,
    amount_minor bigint NOT NULL,
    is_business boolean NOT NULL DEFAULT false,
    note_enc bytea,
    PRIMARY KEY (user_id, id)
);
CREATE INDEX IF NOT EXISTS replica_transaction_splits_user_seq_idx ON core.replica_transaction_splits (user_id, server_seq);

CREATE TABLE IF NOT EXISTS core.replica_user_categories (
    user_id uuid NOT NULL REFERENCES core.users(id) ON DELETE CASCADE,
    id uuid NOT NULL,
    version int NOT NULL DEFAULT 1,
    updated_at timestamptz NOT NULL,
    device_id uuid NOT NULL,
    deleted_at timestamptz,
    server_seq bigint NOT NULL DEFAULT nextval('core.replica_seq'),
    received_at timestamptz NOT NULL DEFAULT now(),
    parent_category_id text,
    icon text,
    color_token text,
    name_enc bytea,
    PRIMARY KEY (user_id, id)
);
CREATE INDEX IF NOT EXISTS replica_user_categories_user_seq_idx ON core.replica_user_categories (user_id, server_seq);

CREATE TABLE IF NOT EXISTS core.replica_rules (
    user_id uuid NOT NULL REFERENCES core.users(id) ON DELETE CASCADE,
    id uuid NOT NULL,
    version int NOT NULL DEFAULT 1,
    updated_at timestamptz NOT NULL,
    device_id uuid NOT NULL,
    deleted_at timestamptz,
    server_seq bigint NOT NULL DEFAULT nextval('core.replica_seq'),
    received_at timestamptz NOT NULL DEFAULT now(),
    category_id text,
    user_category_id uuid,
    match_kind text NOT NULL,
    priority int NOT NULL DEFAULT 0,
    pattern_enc bytea,
    PRIMARY KEY (user_id, id)
);
CREATE INDEX IF NOT EXISTS replica_rules_user_seq_idx ON core.replica_rules (user_id, server_seq);

CREATE TABLE IF NOT EXISTS core.replica_budgets (
    user_id uuid NOT NULL REFERENCES core.users(id) ON DELETE CASCADE,
    id uuid NOT NULL,
    version int NOT NULL DEFAULT 1,
    updated_at timestamptz NOT NULL,
    device_id uuid NOT NULL,
    deleted_at timestamptz,
    server_seq bigint NOT NULL DEFAULT nextval('core.replica_seq'),
    received_at timestamptz NOT NULL DEFAULT now(),
    category_id text,
    user_category_id uuid,
    limit_amount_minor bigint NOT NULL,
    currency char(3) NOT NULL DEFAULT 'IRR' CHECK (currency = 'IRR'),
    effective_from_ym int NOT NULL,
    removed_from_ym int,
    PRIMARY KEY (user_id, id)
);
CREATE INDEX IF NOT EXISTS replica_budgets_user_seq_idx ON core.replica_budgets (user_id, server_seq);

CREATE TABLE IF NOT EXISTS core.sync_devices (
    user_id uuid NOT NULL REFERENCES core.users(id) ON DELETE CASCADE,
    device_id uuid NOT NULL,
    last_push_at timestamptz,
    last_pull_at timestamptz,
    PRIMARY KEY (user_id, device_id)
);

CREATE TABLE IF NOT EXISTS core.monthly_rollups (
    user_id uuid NOT NULL REFERENCES core.users(id) ON DELETE CASCADE,
    period_ym int NOT NULL,
    category_id text NOT NULL,
    direction text NOT NULL,
    sum_minor bigint NOT NULL DEFAULT 0,
    count int NOT NULL DEFAULT 0,
    PRIMARY KEY (user_id, period_ym, category_id, direction)
);

CREATE OR REPLACE VIEW core.replica_changes AS
    SELECT 'accounts'::text AS table_name, user_id, id, version, updated_at, device_id, deleted_at, server_seq, received_at FROM core.replica_accounts
    UNION ALL
    SELECT 'transactions'::text AS table_name, user_id, id, version, updated_at, device_id, deleted_at, server_seq, received_at FROM core.replica_transactions
    UNION ALL
    SELECT 'transaction_splits'::text AS table_name, user_id, id, version, updated_at, device_id, deleted_at, server_seq, received_at FROM core.replica_transaction_splits
    UNION ALL
    SELECT 'user_categories'::text AS table_name, user_id, id, version, updated_at, device_id, deleted_at, server_seq, received_at FROM core.replica_user_categories
    UNION ALL
    SELECT 'rules'::text AS table_name, user_id, id, version, updated_at, device_id, deleted_at, server_seq, received_at FROM core.replica_rules
    UNION ALL
    SELECT 'budgets'::text AS table_name, user_id, id, version, updated_at, device_id, deleted_at, server_seq, received_at FROM core.replica_budgets;

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'sf_core_app') THEN
        GRANT USAGE, SELECT ON SEQUENCE core.replica_seq TO sf_core_app;
        GRANT SELECT, INSERT, UPDATE, DELETE ON
            core.replica_accounts,
            core.replica_transactions,
            core.replica_transaction_splits,
            core.replica_user_categories,
            core.replica_rules,
            core.replica_budgets,
            core.sync_devices,
            core.monthly_rollups,
            core.replica_changes
        TO sf_core_app;
    END IF;
END $$;
