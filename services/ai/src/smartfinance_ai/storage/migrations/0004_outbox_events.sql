-- Transactional outbox (architecture §10.3, ADR-0007): ai-worker writes an event in the
-- transaction that holds the work behind it, and its relay publishes it afterwards.
-- The shape of core.outbox_events, plus the trace context, which has to outlive the
-- request that is being traced.
CREATE TABLE ai.outbox_events (
    id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    event_id     text UNIQUE NOT NULL,
    topic        text NOT NULL,
    routing_key  text NOT NULL,
    payload      jsonb NOT NULL,
    status       text NOT NULL DEFAULT 'pending'
                 CHECK (status IN ('pending', 'published', 'failed')),
    retry_count  int NOT NULL DEFAULT 0,
    last_error   text,
    created_at   timestamptz NOT NULL DEFAULT now(),
    published_at timestamptz,
    traceparent  text
);
CREATE INDEX outbox_events_pending ON ai.outbox_events (created_at) WHERE status = 'pending';
CREATE INDEX outbox_events_published ON ai.outbox_events (published_at)
    WHERE status = 'published';
