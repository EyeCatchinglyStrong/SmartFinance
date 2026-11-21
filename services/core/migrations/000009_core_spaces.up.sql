-- 000009_core_spaces.up.sql
-- Shared spaces, members, expenses, normalized shares, and settlements (013 T006).

CREATE TABLE IF NOT EXISTS core.spaces (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    name_enc bytea NOT NULL,
    dek_wrapped bytea NOT NULL,
    kek_id text NOT NULL,
    invite_code_hmac bytea UNIQUE,
    invite_expires_at timestamptz,
    currency char(3) NOT NULL DEFAULT 'IRR' CHECK (currency = 'IRR'),
    created_by uuid REFERENCES core.users(id),
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    deleted_at timestamptz
);

CREATE TABLE IF NOT EXISTS core.space_members (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    space_id uuid NOT NULL REFERENCES core.spaces(id) ON DELETE CASCADE,
    user_id uuid REFERENCES core.users(id) ON DELETE SET NULL,
    nickname_enc bytea,
    role text NOT NULL CHECK (role IN ('owner', 'member')),
    kind text NOT NULL CHECK (kind IN ('user', 'placeholder', 'deleted')),
    joined_at timestamptz NOT NULL DEFAULT now(),
    left_at timestamptz
);

CREATE UNIQUE INDEX IF NOT EXISTS space_members_active_user_unique
    ON core.space_members (space_id, user_id)
    WHERE user_id IS NOT NULL AND left_at IS NULL;

CREATE UNIQUE INDEX IF NOT EXISTS space_members_active_owner_unique
    ON core.space_members (space_id)
    WHERE role = 'owner' AND left_at IS NULL;

CREATE TABLE IF NOT EXISTS core.space_expenses (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    space_id uuid NOT NULL REFERENCES core.spaces(id) ON DELETE CASCADE,
    paid_by_member_id uuid NOT NULL REFERENCES core.space_members(id),
    created_by_member_id uuid NOT NULL REFERENCES core.space_members(id),
    total_amount_minor bigint NOT NULL CHECK (total_amount_minor > 0),
    currency char(3) NOT NULL DEFAULT 'IRR' CHECK (currency = 'IRR'),
    description_enc bytea NOT NULL,
    split_type text NOT NULL CHECK (split_type IN ('equal', 'exact', 'percent')),
    occurred_at timestamptz NOT NULL DEFAULT now(),
    created_at timestamptz NOT NULL DEFAULT now(),
    deleted_at timestamptz
);

CREATE INDEX IF NOT EXISTS space_expenses_cursor_idx
    ON core.space_expenses (space_id, occurred_at DESC, id);

CREATE TABLE IF NOT EXISTS core.space_expense_shares (
    expense_id uuid NOT NULL REFERENCES core.space_expenses(id) ON DELETE CASCADE,
    member_id uuid NOT NULL REFERENCES core.space_members(id),
    amount_minor bigint NOT NULL CHECK (amount_minor >= 0),
    percent_bp int,
    PRIMARY KEY (expense_id, member_id)
);

-- Deferred constraint trigger: SUM(space_expense_shares.amount_minor) must equal space_expenses.total_amount_minor.
CREATE OR REPLACE FUNCTION core.check_space_expense_shares_sum()
RETURNS trigger AS $$
DECLARE
    target_expense_id uuid;
    expense_total bigint;
    shares_sum bigint;
BEGIN
    IF TG_OP = 'DELETE' THEN
        target_expense_id := OLD.expense_id;
    ELSE
        target_expense_id := NEW.expense_id;
    END IF;

    SELECT total_amount_minor INTO expense_total
    FROM core.space_expenses
    WHERE id = target_expense_id AND deleted_at IS NULL;

    -- Skip if parent expense was deleted/doesn't exist.
    IF NOT FOUND THEN
        RETURN NULL;
    END IF;

    SELECT COALESCE(SUM(amount_minor), 0) INTO shares_sum
    FROM core.space_expense_shares
    WHERE expense_id = target_expense_id;

    IF shares_sum <> expense_total THEN
        RAISE EXCEPTION 'space_expense_shares sum (%) does not equal total_amount_minor (%) for expense %',
            shares_sum, expense_total, target_expense_id
            USING ERRCODE = '23514';
    END IF;

    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_check_space_expense_shares_sum ON core.space_expense_shares;
CREATE CONSTRAINT TRIGGER trg_check_space_expense_shares_sum
    AFTER INSERT OR UPDATE OR DELETE ON core.space_expense_shares
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW
    EXECUTE FUNCTION core.check_space_expense_shares_sum();

CREATE TABLE IF NOT EXISTS core.space_settlements (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    space_id uuid NOT NULL REFERENCES core.spaces(id) ON DELETE CASCADE,
    from_member_id uuid NOT NULL REFERENCES core.space_members(id),
    to_member_id uuid NOT NULL REFERENCES core.space_members(id),
    amount_minor bigint NOT NULL CHECK (amount_minor > 0),
    currency char(3) NOT NULL DEFAULT 'IRR' CHECK (currency = 'IRR'),
    method text,
    status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'confirmed', 'cancelled')),
    created_by_member_id uuid NOT NULL REFERENCES core.space_members(id),
    created_at timestamptz NOT NULL DEFAULT now(),
    confirmed_at timestamptz,
    CHECK (from_member_id <> to_member_id)
);

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'sf_core_app') THEN
        GRANT SELECT, INSERT, UPDATE ON
            core.spaces,
            core.space_members,
            core.space_expenses,
            core.space_expense_shares,
            core.space_settlements
        TO sf_core_app;
    END IF;
END $$;
