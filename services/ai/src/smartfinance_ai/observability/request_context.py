"""The id core-api gave the request being served (001 FR-050, FR-051).

A context variable, so code far from the RPC needs no parameter for it: log lines and
error reports pick it up themselves. Every RPC runs in a task of its own, and what one
binds is invisible to the next.
"""

import re
from contextvars import ContextVar

REQUEST_ID_HEADER = "x-request-id"

# What core-api accepts and generates (presentation/middleware/request_id.go).
_VALID = re.compile(r"[A-Za-z0-9-]{8,64}")

_REQUEST_ID: ContextVar[str] = ContextVar("smartfinance_request_id", default="")


def bind_request_id(value: str) -> None:
    """Anything core-api could not have sent counts as no id."""
    _REQUEST_ID.set(value if _VALID.fullmatch(value) else "")


def current_request_id() -> str:
    return _REQUEST_ID.get()
