# Performance of the AI service

020 T016: where a Classify request spends its time under load, what we changed, and what it brought.
It is about `ai-api` alone. core-api, which sits in front of it, has its own [report](report.md).

## Result

Once the cache has filled for a while, the LLM is asked a third as often as before, and a request takes
less than half the processor time. Nothing got slower, and the answers are as good as before.

One transaction per request, as the phone sends it after a bank message (before → now):

| Users | Requests/s | p50 (ms) | p95 (ms) | CPU time per request (ms) | LLM calls per 100 requests |
|---|---|---|---|---|---|
| 10 | 24 → 27 | 324 → 7 | 451 → 436 | 11.0 → 6.9 | 48 → 39 |
| 50 | 126 → 143 | 158 → 4 | 445 → 426 | 6.7 → 3.6 | 41 → 36 |
| 100 | 252 → 310 | 90 → 4 | 479 → 432 | 6.7 → 2.7 | 37 → 28 |
| 200 | 375 → 481 | 247 → 117 | 698 → 649 | 7.1 → 2.7 | 36 → 27 |

The p95 hardly moves, because more than one request in twenty still waits for the LLM.

Fifty transactions per request, as the phone sends them after the first sync:

| Users | Requests/s | p50 (ms) | p95 (ms) | CPU time per request (ms) | LLM calls per 100 requests |
|---|---|---|---|---|---|
| 5 | 6 → 8 | 625 → 496 | 703 → 547 | 168 → 65 | 237 → 200 |
| 10 | 12 → 14 | 705 → 494 | 810 → 562 | 180 → 49 | 243 → 176 |
| 20 | 17 → 29 | 1027 → 467 | 1143 → 771 | 178 → 31 | 242 → 154 |

Each of these steps starts with an empty cache and lasts five seconds, which is the worst case. The cache
fills up while people use the app, and what it now keeps makes the difference over time. Answers from the
LLM, 50 users with one transaction per request:

| Seconds since the cache was empty | 0 to 10 | 10 to 20 | 20 to 30 | 30 to 40 |
|---|---|---|---|---|
| Before | 47% | 44% | 44% | 44% |
| Now | 29% | 18% | 16% | 12% |

Against the targets, in the same 40 seconds:

| Target | Before | Now |
|---|---|---|
| 300 ms at p95 when another level answers (007 SC-003) | 422 to 426 ms. Many of these had waited for the LLM, which was then less sure than the level before it | 14 ms at first, 6 ms at the end |
| 3 s at p95 with the LLM (007 SC-003), 1.5 s for a single transaction (QA-7) | 435 to 446 ms | 422 to 426 ms |
| At most 10% reach the LLM (QA-4) | 44% | 12% at the end, and falling |

The LLM here is a fake one that always needs 400 ms, as on the [reference
machine](../../perf/env/reference-machine.md). The real one needs 1 to 3 s, so a question that gets that
far can still miss the 1.5 s. What helps is that fewer of them do.

## What was slow

| Found in the profile | Now |
|---|---|
| **Three out of four LLM answers were thrown away.** The cache kept only those of 0.90 or more, and most are between 0.80 and 0.90. The next user with the same merchant paid again, in time and in money | Whatever came out once the LLM was asked stays in the cache for 7 days, with its own confidence. An answer that came without the LLM (switched off, failed, or not allowed for this request) is not final and is not kept, unless it has 0.90 or more |
| **Every search counted all rows first**, to see whether the index was empty. That took as long as the search | No count. A search in an empty index finds nothing by itself |
| **Every search was a transaction**: BEGIN, one SELECT per merchant, COMMIT. An unknown merchant cost 12 trips to the database | One SELECT for all merchants of the request and no transaction around it, so 2 trips |
| **The model ran twice on the same name**: once to find the nearest merchants, and again to show them to the LLM | The vectors of the last 4,096 names stay in memory, 6 MB at most |
| **The connection to the LLM provider was closed after 5 s** without a question, and bank messages are further apart than that. A new one costs 273 ms for the TCP and TLS handshakes (median of 15) | It stays open for 55 s. The provider closes it after about a minute itself |

What the threads were busy with, in ms per request (before → now):

| | One transaction, 100 users | Fifty transactions, 10 users |
|---|---|---|
| Embedding model | 2.9 → 0.7 | 116 → 27 |
| Vector search | 1.3 → 0.2 | 11 → 2.5 |
| Counting rows | 1.2 → 0 | 1.9 → 0 |
| Redis | 0.7 → 1.0 | 3.4 → 4.2 |
| LLM client | 0.6 → 0.6 | 8.3 → 5.9 |
| gRPC and asyncio | 0.4 → 0.1 | 0.8 → 0.8 |

This comes from 200 samples a second, so it does not add up exactly to the CPU time above. Waiting for
Redis or Postgres counts as busy, because the thread can do nothing else meanwhile. Redis is the only one
that costs more, because the cache now keeps more answers.

## What we left alone

- **Embedding in batches.** The model is quantized, so in a batch the vector of a name would depend on
  the other names in it. One name takes 2.6 ms by itself.
- **`hnsw.ef_search`.** With the 673 rows of today Postgres reads the whole table, which is exact. With
  5,000 merchants it uses the index, and the default of 40 finds 98.9% of the 20 nearest ones in 1.8 ms.
  A value of 100 finds 99.9% in 2.3 ms, and is worth setting when the dictionary has grown that far.

## Is it still as right as before?

The golden set with `gpt-5.4-mini`, twice: 97.0% right both times. Ten runs before the change gave 96.7%
to 98.2%. How the answers are spread over the levels did not change either
([cascade.md](../ai/cascade.md)).

## Run it

```bash
docker run -d --rm --name perf-pg -e POSTGRES_PASSWORD=perf -p 127.0.0.1:55461:5432 pgvector/pgvector:pg16
docker run -d --rm --name perf-redis -p 127.0.0.1:56461:6379 redis:7-alpine
cd services/ai
make model                                                            # once
uv run python ../../perf/ai/load.py message --vus 10 50 100 200 --seconds 5
uv run python ../../perf/ai/load.py backlog --vus 5 10 20 --seconds 5
uv run python ../../perf/ai/load.py message --vus 50 50 50 50 --keep-cache
uv run python ../../perf/ai/load.py message --vus 100 --profile stacks.folded
```

[`load.py`](../../perf/ai/load.py) starts the service and the fake LLM, plays the users, and reads the
time of each level from the service's own metrics. `stacks.folded` holds collapsed stacks, which
[speedscope](https://www.speedscope.app) and every flame graph tool open.

## How far to trust the numbers

- Measured on 2027-01-02 on a laptop (Apple M1 Pro, 10 cores), not on the reference machine. Users,
  service, fake LLM, Postgres and Redis all ran on it. Compare before with now, and do not take the
  requests per second as what a server can do.
- The first two tables are medians of three runs, old and new code in turns. The runs differ by up to
  17%. Only the p50 before the change jumps at 10 users (167 to 331 ms) and 50 users (136 to 192 ms):
  about half of the requests waited for the LLM, and the middle one was either just among them or just
  not. The tables by seconds and by thread are from one run each.
- The merchants are synthetic: 3,000 names, and the popular ones come up far more often than the rest
  (Zipf). How often real users share a merchant decides what the cache is worth.
  `GetQualityStats` shows the real share of each level.
- k6 has no scenario for Classify, and it would only see core-api. That is why this has its own tool.
  The profiler is built into it as well, because `py-spy` needs root on a Mac.
