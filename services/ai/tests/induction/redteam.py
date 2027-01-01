"""SC-003: a thousand skeletons that each hold one value the device should have masked."""

import random

from smartfinance_ai.privacy.given_names import GIVEN_NAMES
from tests.privacy.redteam import red_team

_SCRIPTS = ("0123456789", "۰۱۲۳۴۵۶۷۸۹", "٠١٢٣٤٥٦٧٨٩", "０１２３４５６７８９")
_SKELETONS = (
    "بانک ملت\nبرداشت از حساب ****<NUM>\nمبلغ: <AMT> ریال\n{}\nمانده: <AMT> ریال",
    "بانک ملی برداشت <AMT> ریال کارت <NUM> پذیرنده {}",
    "{} واریز <AMT> ریال <DATE> <TIME>",
    "خرید <AMT> ریال از {} موجودی <AMT>",
)


def thousand_cases(seed: int = 18) -> list[str]:
    """The same list every time. Kinds and places rotate, so each pair is covered."""
    rng = random.Random(seed)  # noqa: S311 - invented test data
    listed = [case.text for case in red_team()]
    names = sorted(GIVEN_NAMES)

    def digits(count: int) -> str:
        script = rng.choice(_SCRIPTS)
        return "".join(script[rng.randrange(10)] for _ in range(count))

    def spaced(run: str) -> str:
        glue = rng.choice(["", " ", "-", "\u200c", "."])
        return glue.join(run[i : i + 4] for i in range(0, len(run), 4))

    kinds = (
        lambda: digits(rng.randint(4, 12)),
        lambda: spaced(digits(16)),
        lambda: rng.choice(["IR", "ir", "IR "]) + spaced(digits(24)),
        lambda: "09" + digits(9),
        lambda: rng.choice(names),
        lambda: f"{rng.choice(names)} {rng.choice(['عزیز', 'گرامی'])}،",
        lambda: f"{rng.choice(['آقای', 'خانم'])} {rng.choice(names)}",
        lambda: f"<{digits(5)}>",
        lambda: rng.choice(listed),
    )
    cases: dict[str, None] = {}  # a set that keeps its order
    turn = 0
    while len(cases) < 1000:
        skeleton = _SKELETONS[turn // len(kinds) % len(_SKELETONS)]
        cases[skeleton.format(kinds[turn % len(kinds)]())] = None
        turn += 1
    return list(cases)
