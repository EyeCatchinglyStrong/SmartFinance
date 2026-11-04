-- 30-day log of classification calls (architecture §9.1). Deliberately no id of any kind and
-- only hour precision: rows must not be joinable into one person's spending (pipeline/call_log.py).
CREATE TABLE ai.classification_log (
    logged_at        timestamptz NOT NULL,
    merchant_text    text NOT NULL,
    merchant_key     text NOT NULL,
    direction        text NOT NULL,
    amount_bucket    integer,
    bank_id          text NOT NULL,
    transaction_type text NOT NULL,
    channel          text NOT NULL,
    locale           text NOT NULL,
    decision         text NOT NULL,
    level            text NOT NULL,
    category_id      text NOT NULL,
    confidence       real NOT NULL,
    model_id         text NOT NULL,
    prompt_version   text NOT NULL
);
CREATE INDEX classification_log_logged_at ON ai.classification_log (logged_at);
