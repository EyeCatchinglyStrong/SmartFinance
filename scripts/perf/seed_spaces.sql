-- Idempotent synthetic seed for the shared spaces k6 scenario (013/T027).
-- Seeds 1 synthetic user, 1 space, 2 active members, and 2,000 balanced expenses
-- (50/50 split of 200,000 Rials each so trg_check_space_expense_shares_sum passes).
-- Strictly synthetic data only (no PII).

BEGIN;

INSERT INTO core.users (id, phone_hmac, role, dek_wrapped, kek_id)
VALUES
    ('01940000-0000-7000-8000-000000000001', decode('0000000000000000000000000000000000000000000000000000000000000001', 'hex'), 'user', decode('00', 'hex'), 'perf-kek-v1'),
    ('01940000-0000-7000-8000-000000000002', decode('0000000000000000000000000000000000000000000000000000000000000002', 'hex'), 'user', decode('00', 'hex'), 'perf-kek-v1')
ON CONFLICT (id) DO NOTHING;

INSERT INTO core.spaces (id, name_enc, dek_wrapped, kek_id, currency, created_by)
VALUES (
    '01940000-0000-7000-8000-000000000010',
    convert_to('perf-synthetic-space', 'UTF8'),
    decode('00', 'hex'),
    'perf-kek-v1',
    'IRR',
    '01940000-0000-7000-8000-000000000001'
)
ON CONFLICT (id) DO NOTHING;

INSERT INTO core.space_members (id, space_id, user_id, role, kind)
VALUES
    ('01940000-0000-7000-8000-000000000021', '01940000-0000-7000-8000-000000000010', '01940000-0000-7000-8000-000000000001', 'owner', 'user'),
    ('01940000-0000-7000-8000-000000000022', '01940000-0000-7000-8000-000000000010', '01940000-0000-7000-8000-000000000002', 'member', 'user')
ON CONFLICT (id) DO NOTHING;

WITH expenses AS (
    SELECT
        gs,
        ('01940000-0000-7000-9000-' || lpad(to_hex(gs), 12, '0'))::uuid AS expense_id,
        CASE WHEN gs % 2 = 0
            THEN '01940000-0000-7000-8000-000000000021'::uuid
            ELSE '01940000-0000-7000-8000-000000000022'::uuid
        END AS payer_id,
        timestamptz '2026-01-01 12:00:00+00' + (gs || ' minutes')::interval AS occurred_at
    FROM generate_series(1, 2000) AS gs
)
INSERT INTO core.space_expenses (
    id, space_id, paid_by_member_id, created_by_member_id,
    total_amount_minor, currency, description_enc, split_type, occurred_at
)
SELECT
    expense_id,
    '01940000-0000-7000-8000-000000000010',
    payer_id,
    payer_id,
    200000,
    'IRR',
    convert_to('synthetic-expense-' || gs, 'UTF8'),
    'equal',
    occurred_at
FROM expenses
ON CONFLICT (id) DO NOTHING;

WITH expenses AS (
    SELECT
        ('01940000-0000-7000-9000-' || lpad(to_hex(gs), 12, '0'))::uuid AS expense_id
    FROM generate_series(1, 2000) AS gs
)
INSERT INTO core.space_expense_shares (expense_id, member_id, amount_minor)
SELECT expense_id, '01940000-0000-7000-8000-000000000021'::uuid, 100000 FROM expenses
UNION ALL
SELECT expense_id, '01940000-0000-7000-8000-000000000022'::uuid, 100000 FROM expenses
ON CONFLICT (expense_id, member_id) DO NOTHING;

COMMIT;
