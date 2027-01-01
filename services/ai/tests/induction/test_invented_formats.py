"""What a template reads is right, whatever format a bank comes up with (018 T020).

The test invents a format and messages in it, so it knows every value. Three phones mask their
messages, a template is made from that, and has to read the messages themselves, also some that
no phone has sent.
"""

import random

from hypothesis import given, settings
from hypothesis import strategies as st

from smartfinance_ai.induction.draft import draft
from tests.induction.device import ascii_digits
from tests.induction.invented import SHOPS, Format, formats, propose


@given(formats(), st.integers(0, 2**32))
@settings(max_examples=200)
def test_every_value_is_read_right(invented: Format, seed: int) -> None:
    rng = random.Random(seed)  # noqa: S311
    messages = [invented.message(rng, shop) for shop in rng.sample(SHOPS, k=len(SHOPS))]

    template = propose(invented, messages)

    for text, values in messages:
        assert template.read(ascii_digits(text)) == values, template.pattern
    assert draft(template, "bank-x", "0f" * 16)
