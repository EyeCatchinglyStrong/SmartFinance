"""``smartfinance-ai serve`` with a sampling profiler in it.

py-spy needs root on macOS. This samples the stacks of all threads 200 times a second from
inside, and writes them in the collapsed format that every flame graph tool reads. Sampling
starts at SIGUSR1, which ``load.py`` sends once the service has warmed up.
"""

import collections
import os
import signal
import sys
import threading
import time
from types import FrameType

from smartfinance_ai.__main__ import main

# A thread that waits here uses no processor.
IDLE = {"select", "wait", "poll", "accept", "_worker", "sleep", "sample"}


def stack(frame: FrameType | None) -> str:
    names: list[str] = []
    while frame is not None:
        code = frame.f_code
        module = frame.f_globals.get("__name__", "?")
        names.append(f"{module}:{code.co_qualname}")
        frame = frame.f_back
    return ";".join(reversed(names))


def busy(frame: FrameType) -> bool:
    code = frame.f_code
    # Thread.run on top means the thread is in C: gRPC waiting for its next event.
    return code.co_name not in IDLE and code.co_qualname != "Thread.run"


def sample(counts: collections.Counter[str], start: threading.Event, stop: threading.Event) -> None:
    start.wait()
    while not stop.is_set():
        for frame in sys._current_frames().values():
            if busy(frame):
                counts[stack(frame)] += 1
        time.sleep(0.005)


if __name__ == "__main__":
    counts: collections.Counter[str] = collections.Counter()
    start, stop = threading.Event(), threading.Event()
    signal.signal(signal.SIGUSR1, lambda *_: start.set())
    threading.Thread(target=sample, args=(counts, start, stop), daemon=True).start()
    try:
        code = main(["serve"])
    finally:
        stop.set()
        with open(os.environ["PROFILE_OUT"], "w", encoding="utf-8") as out:
            out.writelines(f"{key} {count}\n" for key, count in counts.most_common())
    raise SystemExit(code)
