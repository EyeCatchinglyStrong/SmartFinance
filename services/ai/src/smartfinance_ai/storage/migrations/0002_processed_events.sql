-- Consumer idempotency (architecture §10.3): events already handled are skipped.
CREATE TABLE ai.processed_events (
    event_id     text PRIMARY KEY,
    processed_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX processed_events_at ON ai.processed_events (processed_at);
