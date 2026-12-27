"""The queue layout both sides declare, and where a failed message goes."""

import re
from pathlib import Path

from smartfinance_ai.workers.consumer import CONSUMED, MAX_ATTEMPTS, PRODUCED, WorkQueue

CORE_TOPOLOGY = (
    Path(__file__).resolve().parents[4]
    / "services/core/internal/infrastructure/rabbitmq/topology.go"
)


def test_backoff_then_dead_letter() -> None:
    queue = WorkQueue("ai.feedback", "feedback.submitted")

    path = [queue.after_failure(n) for n in range(1, MAX_ATTEMPTS + 1)]

    assert path == [
        "ai.feedback.retry.10s",
        "ai.feedback.retry.1m",
        "ai.feedback.retry.10m",
        "ai.feedback.retry.10m",
        "ai.feedback.dlq",
    ]


def test_the_queues_are_the_ones_core_declares() -> None:
    """Both sides declare the layout. A name only one of them knows loses messages: the
    events pile up in a queue nobody reads."""
    declared = dict(
        re.findall(
            r'Name: "([a-z._]+)", RoutingKeys: \[\]string\{"([a-z.]+)"\}',
            CORE_TOPOLOGY.read_text(encoding="utf-8"),
        )
    )

    ours = {queue.name: queue.routing_key for queue in (*CONSUMED, *PRODUCED)}

    assert ours == {name: declared[name] for name in ours}
    assert {name for name in declared if name.startswith("ai.")} == {q.name for q in CONSUMED}
