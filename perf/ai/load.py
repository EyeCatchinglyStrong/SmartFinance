"""Load test of the AI service alone (020 T016).

Starts a real ``ai-api`` and an LLM that answers after a fixed 400 ms, as the reference
environment does (``perf/env/reference-machine.md``). Then it plays the phone: every virtual
user sends a Classify request, waits for the answer and 200 ms more, and starts over, like the
k6 scenarios next door.

    message   one transaction per request, what the phone sends after a bank message
    backlog   50 transactions per request, what it sends after the first sync

Merchants follow a Zipf distribution: a few shops make up most of the traffic, and behind them
is a long tail of names nobody has labeled. All of them are synthetic.

How to run it, and the results: ``docs/performance/ai-service.md``.
"""

import argparse
import asyncio
import json
import os
import random
import signal
import statistics
import subprocess
import sys
import time
import urllib.request
import zlib
from collections import Counter
from pathlib import Path
from typing import Any

os.environ.setdefault("GRPC_ENABLE_FORK_SUPPORT", "0")  # or it logs at every subprocess

import grpc
import redis
from smartfinance.ai.v1 import classifier_pb2, classifier_pb2_grpc, types_pb2

ROOT = Path(__file__).resolve().parents[2]
SERVICE = ROOT / "services" / "ai"
GOLDEN = SERVICE / "evals" / "datasets" / "golden_v1.jsonl"
GRPC, METRICS, HEALTH, LLM = 51061, 51100, 51081, 51999
LLM_DELAY_S = 0.4
THINK_S = 0.2
LEVELS = ("dictionary", "cache", "retrieval", "llm", "none")
PLACES = [
    *("ونک", "تجریش", "صادقیه", "پونک", "نارمک", "ستارخان", "سعادت آباد", "رشت", "تبریز"),
    *("شیراز", "اصفهان", "مشهد", "کرج", "قم", "اهواز", "یزد", "کرمان", "ساری", "همدان"),
]


def merchants(size: int) -> list[dict[str, str]]:
    """The labeled merchants, most popular first, then branches of them in other places."""
    rows = [json.loads(line) for line in GOLDEN.read_text(encoding="utf-8").splitlines() if line]
    rng = random.Random(7)
    rng.shuffle(rows)
    population = [dict(row) for row in rows]
    while len(population) < size:
        row = rng.choice(rows)
        name = f"{row['merchant_text']} {rng.choice(PLACES)} {rng.choice(PLACES)}"
        population.append({**row, "merchant_text": name})
    return population[:size]


# ---------------------------------------------------------------------------- the fake LLM


def confidence(merchant: str) -> float:
    """Spread like the answers of a real model on the golden set: a quarter of them end up at
    0.90 or more after calibration, two thirds between 0.80 and 0.90."""
    share = zlib.crc32(merchant.encode()) % 100
    return 0.99 if share < 25 else 0.95 if share < 91 else 0.8


async def fake_llm(population: int) -> None:
    labels = {m["merchant_text"]: m["expected"] for m in merchants(population)}

    async def serve(reader: asyncio.StreamReader, writer: asyncio.StreamWriter) -> None:
        try:
            while head := await reader.readuntil(b"\r\n\r\n"):
                length = next(
                    int(line.split(b":")[1])
                    for line in head.split(b"\r\n")
                    if line.lower().startswith(b"content-length")
                )
                body = json.loads(await reader.readexactly(length))
                text = body["messages"][-1]["content"]
                items = json.loads(text[text.index("[") : text.rindex("]") + 1])
                results = [
                    {
                        "ref": i["ref"],
                        "category_id": labels.get(i["merchant"], "other"),
                        "confidence": confidence(i["merchant"]),
                    }
                    for i in items
                ]
                await asyncio.sleep(LLM_DELAY_S)
                answer = {
                    "choices": [{"message": {"content": json.dumps({"results": results})}}],
                    "usage": {"prompt_tokens": 2300, "completion_tokens": 15 * len(items)},
                }
                raw = json.dumps(answer).encode()
                writer.write(
                    b"HTTP/1.1 200 OK\r\ncontent-type: application/json\r\ncontent-length: "
                    + str(len(raw)).encode()
                    + b"\r\n\r\n"
                    + raw
                )
                await writer.drain()
        except (asyncio.IncompleteReadError, ConnectionError):
            pass
        finally:
            writer.close()

    server = await asyncio.start_server(serve, "127.0.0.1", LLM, backlog=1024)
    await server.serve_forever()


# ------------------------------------------------------------------------------- the load


DIRECTIONS = {"debit": types_pb2.DIRECTION_DEBIT, "credit": types_pb2.DIRECTION_CREDIT}


class Traffic:
    def __init__(self, population: int, seed: int) -> None:
        self._pool = merchants(population)
        self._weights = [1 / rank for rank in range(1, population + 1)]
        self._rng = random.Random(seed)

    def request(self, size: int) -> classifier_pb2.ClassifyRequest:
        picked = self._rng.choices(self._pool, self._weights, k=size)
        return classifier_pb2.ClassifyRequest(
            taxonomy_version=1,
            items=[
                classifier_pb2.ClassifyItem(
                    item_id=str(n),
                    merchant_text=m["merchant_text"],
                    direction=DIRECTIONS.get(m.get("direction", ""), 0),
                )
                for n, m in enumerate(picked)
            ],
        )


async def play(traffic: Traffic, vus: int, seconds: float, size: int) -> dict[str, Any]:
    took: list[float] = []
    without_llm: list[float] = []
    levels: Counter[int] = Counter()
    errors: Counter[str] = Counter()
    end = time.perf_counter() + seconds
    # One channel per 50 users, as several core-api replicas would have.
    channels = [
        grpc.aio.insecure_channel(f"127.0.0.1:{GRPC}", options=[("grpc.channel_id", n)])
        for n in range(1 + vus // 50)
    ]

    async def user(number: int) -> None:
        stub = classifier_pb2_grpc.ClassifierServiceStub(channels[number % len(channels)])
        await asyncio.sleep(random.uniform(0, THINK_S))
        while time.perf_counter() < end:
            request = traffic.request(size)
            started = time.perf_counter()
            try:
                answer = await stub.Classify(request, timeout=8)
            except grpc.aio.AioRpcError as exc:
                errors[exc.code().name] += 1
            else:
                took.append((time.perf_counter() - started) * 1000)
                by = [p.level for p in answer.predictions]
                levels.update(by)
                if types_pb2.LEVEL_LLM not in by:
                    without_llm.append(took[-1])
            await asyncio.sleep(THINK_S)

    before, cpu = scrape(), cpu_s()
    await asyncio.gather(*(user(n) for n in range(vus)))
    for channel in channels:
        await channel.close()
    after = scrape()
    took.sort()
    without_llm.sort()
    total = sum(levels.values()) or 1

    def delta(name: str) -> float:
        return after.get(name, 0.0) - before.get(name, 0.0)

    result = {
        "vus": vus,
        "requests": len(took),
        "rps": len(took) / seconds,
        "p50": statistics.median(took),
        "p95": took[int(len(took) * 0.95)],
        "p99": took[int(len(took) * 0.99)],
        "p95_without_llm": without_llm[int(len(without_llm) * 0.95)] if without_llm else None,
        "errors": sum(errors.values()),
        "cpu_ms_per_request": (cpu_s() - cpu) * 1000 / max(1, len(took)),
        "llm_calls": delta('llm_calls_total{outcome="success",provider="primary"}'),
        "llm_failed": delta('llm_calls_total{outcome="failure",provider="primary"}'),
    }
    for level in LEVELS:
        number = types_pb2.Level.Value(f"LEVEL_{level.upper()}")
        result[f"share_{level}"] = levels[number] / total
        count = delta(f'cascade_level_duration_seconds_count{{level="{level}"}}')
        spent = delta(f'cascade_level_duration_seconds_sum{{level="{level}"}}')
        result[f"ms_{level}"] = spent / count * 1000 if count else 0.0
    return result


def report(scenario: str, row: dict[str, Any]) -> str:
    shares = " ".join(f"{level} {row['share_' + level]:.0%}" for level in LEVELS)
    times = " ".join(f"{level} {row['ms_' + level]:.1f}" for level in LEVELS[:-1])
    return (
        f"{scenario} {row['vus']:4} users: {row['rps']:4.0f}/s"
        f"  p50 {row['p50']:4.0f}  p95 {row['p95']:4.0f}  p99 {row['p99']:4.0f} ms"
        f"  errors {row['errors']}  cpu {row['cpu_ms_per_request']:.1f} ms/request"
        f"  LLM calls {row['llm_calls']:.0f} (failed {row['llm_failed']:.0f})"
        f"  answered by {shares}  ms per level {times}"
    )


# ------------------------------------------------------------------------- the service


SERVER: subprocess.Popen[bytes] | None = None


def scrape() -> dict[str, float]:
    with urllib.request.urlopen(f"http://127.0.0.1:{METRICS}/metrics", timeout=5) as response:
        lines = response.read().decode().splitlines()
    samples = (line.rsplit(" ", 1) for line in lines if line and not line.startswith("#"))
    return {name: float(value) for name, value in samples}


def cpu_s() -> float:
    """Processor time of the service so far."""
    assert SERVER is not None
    command = ["ps", "-o", "time=", "-p", str(SERVER.pid)]
    out = subprocess.run(command, capture_output=True, text=True, check=True).stdout
    minutes, seconds = out.strip().rsplit(":", 1)
    hours, _, minutes = minutes.rpartition(":")
    return int(hours or 0) * 3600 + int(minutes) * 60 + float(seconds)


def start(args: argparse.Namespace) -> subprocess.Popen[bytes]:
    env = {
        **{k: v for k, v in os.environ.items() if not k.startswith("SF_AI_")},
        "SF_AI_POSTGRES_DSN": args.dsn,
        "SF_AI_MIGRATE_POSTGRES_DSN": args.dsn,
        "SF_AI_REQUIRE_DML_ONLY_ROLE": "false",
        "SF_AI_REDIS_URL": args.redis,
        "SF_AI_EMBEDDING_MODEL_DIR": str(SERVICE / ".models" / "multilingual-e5-small"),
        "SF_AI_LLM_BASE_URL": f"http://127.0.0.1:{LLM}",
        "SF_AI_LLM_MODEL": "fake",
        "SF_AI_LLM_DAILY_TOKEN_BUDGET": "2000000000",
        "SF_AI_GRPC_PORT": str(GRPC),
        "SF_AI_METRICS_PORT": str(METRICS),
        "SF_AI_HEALTH_PORT": str(HEALTH),
        "SF_AI_LOG_LEVEL": "ERROR",
        "PROFILE_OUT": args.profile or "",
    }
    cli = [sys.executable, "-m", "smartfinance_ai"]
    profiled = [sys.executable, str(Path(__file__).with_name("profiled.py"))]
    # Not from services/ai: the .env there may hold the key of a real provider.
    subprocess.run([*cli, "migrate"], env=env, cwd="/", check=True)
    command = profiled if args.profile else [*cli, "serve"]
    server = subprocess.Popen(command, env=env, cwd="/", start_new_session=True)
    for _ in range(240):
        try:
            with urllib.request.urlopen(f"http://127.0.0.1:{METRICS}/metrics", timeout=1):
                return server
        except OSError:
            if server.poll() is not None:
                raise SystemExit("ai-api did not start") from None
            time.sleep(0.25)
    raise SystemExit("ai-api did not answer within a minute")


async def main(args: argparse.Namespace) -> None:
    global SERVER
    llm = subprocess.Popen([sys.executable, __file__, "llm", "--population", str(args.population)])
    SERVER = start(args)
    rows = []
    try:
        cache = redis.Redis.from_url(args.redis)
        cache.flushdb()
        size = 1 if args.scenario == "message" else 50
        traffic = Traffic(args.population, seed=1)
        await play(traffic, 5, 2, size)  # connections, lazy imports
        if args.profile:
            SERVER.send_signal(signal.SIGUSR1)
        for vus in args.vus:
            if not args.keep_cache:
                cache.flushdb()
            row = await play(traffic, vus, args.seconds, size)
            rows.append(row)
            print(report(args.scenario, row), flush=True)
    finally:
        SERVER.send_signal(signal.SIGTERM)
        llm.terminate()
        SERVER.wait(20)
    if args.out:
        Path(args.out).write_text(json.dumps({"scenario": args.scenario, "rows": rows}, indent=1))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("scenario", choices=["message", "backlog", "llm"])
    parser.add_argument("--vus", type=int, nargs="+", default=[10, 50, 100, 200])
    parser.add_argument("--seconds", type=float, default=10)
    parser.add_argument("--population", type=int, default=3000, help="distinct merchants")
    parser.add_argument("--dsn", default="postgresql://postgres:perf@127.0.0.1:55461/postgres")
    parser.add_argument("--redis", default="redis://127.0.0.1:56461/0")
    parser.add_argument("--keep-cache", action="store_true", help="do not empty it at each step")
    parser.add_argument("--profile", help="write collapsed stacks here")
    parser.add_argument("--out", help="write the numbers here as JSON")
    arguments = parser.parse_args()
    asyncio.run(fake_llm(arguments.population) if arguments.scenario == "llm" else main(arguments))
