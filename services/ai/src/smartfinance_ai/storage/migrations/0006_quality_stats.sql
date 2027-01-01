-- What the quality dashboard needs besides ai.classification_log (018 T023, research R8).
-- The same rules hold here: no id of any kind and only hour precision. The duration of a
-- request is not a column of classification_log, because a value that all answers of one
-- request share would work as the id of that request.
CREATE TABLE ai.classify_calls (
    logged_at   timestamptz NOT NULL,
    duration_ms integer NOT NULL
);
CREATE INDEX classify_calls_logged_at ON ai.classify_calls (logged_at);

CREATE TABLE ai.llm_calls (
    logged_at        timestamptz NOT NULL,
    purpose          text NOT NULL,
    model_id         text NOT NULL,
    input_tokens     bigint NOT NULL,
    output_tokens    bigint NOT NULL,
    -- Millionths of a US cent: one call costs less than a cent.
    cost_micro_cents bigint NOT NULL
);
CREATE INDEX llm_calls_logged_at ON ai.llm_calls (logged_at);

-- Whether a user kept the category the cascade gave, or changed it.
CREATE TABLE ai.feedback_outcomes (
    logged_at timestamptz NOT NULL,
    level     text NOT NULL,
    confirmed boolean NOT NULL
);
CREATE INDEX feedback_outcomes_logged_at ON ai.feedback_outcomes (logged_at);
