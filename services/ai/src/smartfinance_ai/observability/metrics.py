"""Prometheus metrics of the AI service (architecture §13).

Labels are low-cardinality on purpose: level, decision, provider, kind. Nothing derived
from a merchant, a request, or a user ever becomes a label.
"""

from prometheus_client import Counter, Gauge, Histogram, start_http_server

CLASSIFY_PREDICTIONS = Counter(
    "classify_predictions_total",
    "Predictions by the cascade level that answered. Proves the LLM share target (G4).",
    ["level", "decision"],
)
PREDICTION_CONFIDENCE = Histogram(
    "prediction_confidence",
    "Calibrated confidence of predictions, for quality drift.",
    ["level"],
    buckets=(0.1, 0.2, 0.3, 0.4, 0.5, 0.55, 0.6, 0.7, 0.8, 0.9, 0.95, 0.97, 0.99, 1.0),
)
CLASSIFY_DURATION = Histogram(
    "classify_duration_seconds",
    "Time per Classify RPC.",
    buckets=(0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1.0, 2.0, 3.0, 5.0),
)
LEVEL_DURATION = Histogram(
    "cascade_level_duration_seconds",
    "Time one level took for the items of one batch that got to it. A failure or a timeout "
    "counts too.",
    ["level"],
    # From a dictionary lookup to the level timeout of a backfill.
    buckets=(0.001, 0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1, 2, 3, 4, 6, 10, 30, 60),
)
LEVEL_FAILURES = Counter(
    "cascade_level_failures_total",
    "Cascade levels skipped because they failed or timed out.",
    ["level", "reason"],
)
PII_GATE_HITS = Counter(
    "pii_gate_hits_total",
    "Texts that still held PII, by what they were for. Must stay near 0 and any hit is "
    "investigated (QA-1). Except stage voice, where the PII is redacted: nobody could scrub "
    "speech before it was transcribed here. And stage skeleton: most names are left to this gate.",
    ["stage", "kind"],
)
LLM_CALLS = Counter(
    "llm_calls_total",
    "Provider calls by outcome.",
    ["provider", "outcome"],
)
LLM_TOKENS = Counter(
    "llm_tokens_total",
    "Tokens spent.",
    ["provider", "kind"],
)
LLM_COST = Counter(
    "llm_cost_usd_cents_total",
    "Estimated spend in US cents, from the configured prices. Whole cents only: what a call "
    "costs beyond the last one is counted with the next.",
    ["provider"],
)
LLM_BUDGET_REMAINING = Gauge(
    "llm_budget_remaining_tokens",
    "Tokens left in today's budget on this replica. Alert at 20%.",
)
DICTIONARY_VERSION = Gauge(
    "dictionary_version",
    "Dictionary version this process serves.",
)
FEEDBACK_OUTCOMES = Counter(
    "feedback_outcomes_total",
    "What happened to submitted feedback.",
    ["outcome"],
)
CASCADE_THRESHOLD = Gauge(
    "cascade_threshold",
    "Thresholds this process decides by. Changes on a runtime config reload.",
    ["kind"],
)
RUNTIME_CONFIG_RELOADS = Counter(
    "runtime_config_reloads_total",
    "Changes of the runtime config file, by whether they were applied. Alert on rejected.",
    ["outcome"],
)
CALL_LOG_ENTRIES = Counter(
    "classification_log_entries_total",
    "Rows for the classification call log, by whether they were written or dropped.",
    ["outcome"],
)
WORKER_EVENTS = Counter(
    "worker_events_total",
    "Events handled by ai-worker.",
    ["type", "outcome"],
)
CONSUMER_LAG = Histogram(
    "consumer_lag_seconds",
    "How old an event was when ai-worker got to it, from when core wrote it into its outbox. "
    "Retries are left out: they wait on purpose.",
    ["type"],
    buckets=(0.1, 0.5, 1, 5, 15, 60, 300, 900, 3600, 21600),
)
TEMPLATE_PROPOSALS = Counter(
    "template_proposals_total",
    "Unknown message formats that were tried for a template, by what came of it. Refused is "
    "normal, unavailable means that the LLM was.",
    ["outcome"],
)
OUTBOX_LAG = Gauge(
    "outbox_lag_seconds",
    "Age of the oldest event ai-worker has committed but not published. Core has the same.",
)


def start_metrics_server(port: int) -> None:
    """Serve ``/metrics`` from a daemon thread. Port 0 turns it off."""
    if port:
        start_http_server(port)
