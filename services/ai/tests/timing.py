"""Does the running time of a function stay proportional to the length of its input?"""

import time
from collections.abc import Callable

# Four times the input takes about 4 times as long in linear time and 16 times in quadratic
# time. The limit sits in between.
_FACTOR = 4
_LIMIT = 8.0
_ATTEMPTS = 3


def growth(run: Callable[[str], object], unit: str, *, size: int = 12_500) -> float:
    """How much longer ``run`` takes for four times ``size`` characters of repeated ``unit``."""
    run(unit)  # compile patterns and fill caches outside the measurement
    short = _cpu_seconds(run, unit * (size // len(unit)))
    long = _cpu_seconds(run, unit * (size * _FACTOR // len(unit)))
    return long / short


def assert_linear(run: Callable[[str], object], unit: str) -> None:
    """Fail when the time grows clearly faster than the input.

    A limit in seconds would depend on the machine: with coverage switched on, a busy CI
    runner takes ten times as long as a laptop for the same linear work.
    """
    ratios: list[float] = []
    for _ in range(_ATTEMPTS):  # one interrupted measurement is not a finding
        ratios.append(growth(run, unit))
        if ratios[-1] < _LIMIT:
            return
    raise AssertionError(
        f"{_FACTOR} times the input took {min(ratios):.1f} times as long, for {unit!r}"
    )


def _cpu_seconds(run: Callable[[str], object], text: str) -> float:
    started = time.process_time()
    run(text)
    return max(time.process_time() - started, 1e-6)
