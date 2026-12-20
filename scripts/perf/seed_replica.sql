-- Idempotent synthetic seed for the cloud sync k6 scenario (016/T027).
-- Seeds 1 synthetic user, 1 sync device, 2 replica accounts, 500 replica
-- transactions, and monthly_rollups aggregates (int64 Rials, no PII).

BEGIN;

INSERT INTO core.users (id, phone_hmac, role, dek_wrapped, kek_id)
VALUES (
    '01940000-0000-7000-8000-000000000101',
    decode('0000000000000000000000000000000000000000000000000000000000000101', 'hex'),
    'user',
    decode('00', 'hex'),
    'perf-kek-v1'
)
ON CONFLICT (id) DO NOTHING;

INSERT INTO core.sync_devices (user_id, device_id, last_push_at, last_pull_at)
VALUES (
    '01940000-0000-7000-8000-000000000101',
    '01940000-0000-7000-8000-000000000111',
    now(),
    now()
)
ON CONFLICT (user_id, device_id) DO NOTHING;

INSERT INTO core.replica_accounts (
    user_id, id, version, updated_at, device_id, kind, bank_id, initial_balance_minor
)
VALUES
    ('01940000-0000-7000-8000-000000000101', '01940000-0000-7000-8000-000000000121', 1, now(), '01940000-0000-7000-8000-000000000111', 'debit', 'bank-mellat', 10000000),
    ('01940000-0000-7000-8000-000000000101', '01940000-0000-7000-8000-000000000122', 1, now(), '01940000-0000-7000-8000-000000000111', 'savings', 'bank-saman', 25000000)
ON CONFLICT (user_id, id) DO NOTHING;

INSERT INTO core.replica_transactions (
    user_id, id, version, updated_at, device_id, account_id,
    occurred_at, amount_minor, currency, direction, type,
    category_id, status, source
)
SELECT
    '01940000-0000-7000-8000-000000000101'::uuid,
    ('01940000-0000-7000-a000-' || lpad(to_hex(gs), 12, '0'))::uuid,
    1,
    now(),
    '01940000-0000-7000-8000-000000000111'::uuid,
    CASE WHEN gs % 2 = 0
        THEN '01940000-0000-7000-8000-000000000121'::uuid
        ELSE '01940000-0000-7000-8000-000000000122'::uuid
    END,
    timestamptz '2026-01-01 08:00:00+00' + (gs || ' hours')::interval,
    100000 + (gs * 1000),
    'IRR',
    CASE WHEN gs % 5 = 0 THEN 'credit' ELSE 'debit' END,
    CASE WHEN gs % 5 = 0 THEN 'deposit' ELSE 'purchase' END,
    CASE WHEN gs % 3 = 0 THEN 'food.groceries' ELSE 'transport.taxi' END,
    'confirmed',
    'sms'
FROM generate_series(1, 500) AS gs
ON CONFLICT (user_id, id) DO NOTHING;

INSERT INTO core.monthly_rollups (user_id, period_ym, category_id, direction, sum_minor, count)
VALUES
    ('01940000-0000-7000-8000-000000000101', 140401, 'food.groceries', 'debit', 25000000, 120),
    ('01940000-0000-7000-8000-000000000101', 140401, 'transport.taxi', 'debit', 15000000, 80),
    ('01940000-0000-7000-8000-000000000101', 140401, 'income.salary', 'credit', 80000000, 1)
ON CONFLICT (user_id, period_ym, category_id, direction) DO NOTHING;

COMMIT;
