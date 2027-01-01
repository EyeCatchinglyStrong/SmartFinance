"""A template as the YAML draft an admin gets to see in the parser studio (018 T020).

One template in the format of ``catalog/templates``, with invented fixtures. Written by hand:
only tests need a YAML parser, so the service does without one.
"""

import json
import re
import unicodedata
from typing import Any

from smartfinance_ai.induction.pattern import NoTemplateError, Template

MAX_BYTES = 2048  # core takes no larger draft
FIXTURES = 3  # the catalog asks for as many
# The device tries low numbers first. Nothing proposed here may get ahead of a template that
# somebody wrote and that is in use.
PRIORITY = 200

_EXPECTED = {
    "amount": "amount_minor",
    "merchant": "merchant_text",
    "counterparty": "counterparty_name",
    "balance": "balance_after_minor",
    "reference": "reference_code",
}


def draft(template: Template, bank_id: str, cluster: str) -> str:
    if not re.fullmatch(r"[a-z0-9-]+", bank_id):
        raise NoTemplateError("no bank id a template can be named after")
    for whole in (True, False):
        text = _yaml(template, bank_id, cluster, whole=whole)
        if len(text.encode()) <= MAX_BYTES:
            return text
    raise NoTemplateError("too long for a draft")


def _yaml(template: Template, bank_id: str, cluster: str, *, whole: bool) -> str:
    # An id has only letters behind the bank, and a bank can have many formats of one type.
    suffix = cluster[:6].translate(str.maketrans("0123456789abcdef", "abcdefghijklmnop"))
    name = "account" if template.type == "from_direction" else template.type
    lines = [
        f"id: {_quoted(f'{bank_id}.{name}_{suffix}.v1')}",
        f"bank_id: {_quoted(bank_id)}",
        "channel: any",
        f"priority: {PRIORITY}",
        f"pattern: {_quoted(template.pattern)}",
        "fields:",
        *(f"  {field}: {_flow(described)}" for field, described in template.fields.items()),
        f"type: {template.type}",
        "fixtures:",
    ]
    for example in template.examples(FIXTURES, whole=whole):
        expect = {_EXPECTED.get(field, field): value for field, value in example.values.items()}
        lines += [f"  - input: {_quoted(example.message)}", f"    expect: {_flow(expect)}"]
    return "\n".join(lines) + "\n"


def _flow(value: Any) -> str:
    match value:
        case dict():
            return "{" + ", ".join(f"{_key(k)}: {_flow(v)}" for k, v in value.items()) + "}"
        case list():
            return "[" + ", ".join(map(_flow, value)) + "]"
        case int():
            return str(value)
    return value if re.fullmatch(r"[a-z]{2}[a-z_]+", value) else _quoted(value)


def _key(key: str) -> str:
    return key if re.fullmatch(r"[a-z_0-9]+", key) else _quoted(key)


def _quoted(text: str) -> str:
    """A double-quoted scalar. What nobody can see is written as an escape."""
    return "".join(map(_visible, json.dumps(text, ensure_ascii=False)))


def _visible(ch: str) -> str:
    if ch == " " or unicodedata.category(ch)[0] not in "CZ":
        return ch
    return f"\\u{ord(ch):04x}" if ord(ch) <= 0xFFFF else f"\\U{ord(ch):08x}"
