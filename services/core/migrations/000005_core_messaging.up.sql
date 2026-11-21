-- 000005_core_messaging.up.sql
-- Core schema: outbox events with partial pending index, and processed events
-- References: data-model.md §3, backend-architecture.md §5.1, FR-034, FR-035

CREATE TABLE IF NOT EXISTS core.outbox_events (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    event_id text UNIQUE NOT NULL,
    topic text NOT NULL,
    routing_key text NOT NULL,
    payload jsonb NOT NULL,
    status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'published', 'failed')),
    retry_count int NOT NULL DEFAULT 0,
    last_error text,
    created_at timestamptz NOT NULL DEFAULT now(),
    published_at timestamptz
);

CREATE INDEX IF NOT EXISTS outbox_events_pending_idx
ON core.outbox_events (created_at)
WHERE status = 'pending';

CREATE TABLE IF NOT EXISTS core.processed_events (
    event_id text NOT NULL,
    consumer text NOT NULL,
    processed_at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (event_id, consumer)
);
