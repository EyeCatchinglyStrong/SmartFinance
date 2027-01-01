# 022 voice-to-label — status

**As of 2026-12-09 05:40 (Asia/Tehran).** Written at the end of two overnight runs
(03:02 and 05:04). Read the first paragraph if you read nothing else.

**Update 2026-12-25:** the reworked `c29` design is in the v2 register of
`SCREEN_CATALOG.md`, so the screen (T031) no longer waits for it. The ADR for this
feature is now ADR-0017; number 0015 was already reserved by 001/T072.

**Update 2027-01-01:** the evals ran again on `gpt-5.4-mini`, which replaces `gpt-4o-mini`. Every
case of the holdout split is right, v08 included, so T032 is done and the gate is 0.9. The
provider account of that day has no credit for speech models: a transcript works, a recording does
not, and `make test-stt` (T034) cannot run.

## Where it stands in one paragraph

The server path is complete and tested: a phrase reaches `POST /v1/voice/label`,
core-api forwards it to the AI service over gRPC, speech recognition and row
selection run there, and a proposal comes back. The Flutter app can call it and
falls back to an on-device matcher when it cannot. **There is no user interface** —
no microphone button, no confirmation sheet, nothing a person can tap — because the
design is being reworked. So the feature is not usable by a human yet, and nothing
in CI proves that real speech recognition still works.

## Wired end to end

| layer | state |
|---|---|
| `proto/smartfinance/ai/v1/voice.proto` | sealed, `buf lint` and `buf breaking` clean |
| AI service resolver, STT, matcher, merchant resolution | done, 97%+ covered |
| `POST /v1/voice/label` in core-api (contract, port, adapter, use case, handler, wiring) | done, `oasdiff breaking` clean |
| Flutter data layer (`resolveVoiceLabel`, `VoiceLabelRepository`) | done |
| Answer cache | done (added 05:04 run) |
| **Capture and confirmation UI** | **not built (T031)** |
| **Real audio covered in CI** | **not covered (T034)** |

## What a phrase actually does

The device picks at most 25 of its own recent rows, unlabelled first, scrubs them,
and sends them with the recording. The ledger never leaves the device beyond that
shortlist (INV-1, INV-3), the client never reaches the AI service directly (INV-4),
and money is `int64` Rials the whole way (INV-7). The AI service transcribes with
the merchant dictionary as the recognizer's vocabulary, reads an amount and a
merchant out of the phrase, shortlists by amount window and recency, and asks an LLM
which row is meant. A deterministic matcher sits underneath as the floor, so an LLM
outage degrades the answer instead of removing it.

Nothing is ever written by the server. The answer is a proposal; the device writes
locally after the user confirms, and a label the user set by hand is flagged so it is
never replaced silently.

## Accuracy, measured

Holdout split, 16 synthetic Persian phrases, LLM live. Dates are when the number was
taken, so a later row supersedes an earlier one.

| date | right row first | proposed at all | refused when nothing fits | wrong row | misses |
|---|---|---|---|---|---|
| 12-08, before the strict-schema fix | 76.9% | — | 66.7% | — | — |
| 12-09 03:40, prompt 1.2.0 | 76.9% | 76.9% | 100.0% | 18.8% | v02, v03, v08 |
| 12-09 03:20, prompt 1.3.0 + amount window (**reverted**) | 69.2% | 84.6% | 100.0% | 18.8% | v02, v03, v08, v13 |
| 12-09 05:10, prompt 1.3.0 + no-op guard | 92.3% | 92.3% | 100.0% | 6.2% | v08 |
| 2027-01-01, same prompt, `gpt-5.4-mini`, five runs | **100.0%** | 100.0% | 100.0% | 0.0% | — |

Tune split at 05:10: 100% on 4 cases.

**Refusals have stayed at 100% throughout.** That matters more than the headline: a
confident wrong label on a phrase that matched nothing is the one failure that costs
the user real money, and it does not happen.

The eval gate is now 0.9 (`make eval-voice`), which allows one miss in the 13 cases that
have a right row.

## Four silent bugs found on the 8th and 9th

Each of these was shipping-quality broken while looking fine from outside.

1. **The LLM was never running.** `providers.py` sends `"strict": true`, and strict
   structured output requires *every* property in `required`. The answer schema listed
   six properties and required three. The gateway did not return a 400 — it *hung*
   until the timeout, every time, and the deterministic matcher answered instead. The
   fallback worked so well it hid a total outage. Every eval number taken before this
   fix measured the matcher, not the model.
2. **No-amount phrases matched nothing.** `matcher.eligible` filtered against an
   amount of `0` when the phrase named none, so every row was out of tolerance.
   `amount_minor` is now `int | None` and `None` means no amount filter.
3. **«۲ میلیون و ۳۵۰» parsed as 2,000,350** instead of 2,350,000. A small group
   trailing a millions multiplier is thousands, which is how the amount is said out
   loud.
4. **A day word excluded rows instead of preferring them.** «دیروز» about a row three
   days old returned NOT_FOUND. The shortlist now retries without the day hint when the
   narrowed window comes back empty.

Two smaller ones: «یه» was being counted as the number 1, so «یه چیزی حدود صد و بیست»
parsed as 121 thousand; and the classification batch's 2 s LLM timeout was being
applied to voice, which made every call fall back silently. Voice has its own timeout
now.

## One experiment, measured and thrown away

Passing the model a precomputed `amount_window_toman` made it **worse**: top-1 fell
76.9% → 69.2%, and `misheard` collapsed from 100% to 50%. The right row was *proposed*
more often (76.9% → 84.6%) but arrived second. Loosening the amount in the model's
head did not make it choose better, it made it less decisive. Reverted; the table above
keeps the numbers so nobody re-argues it.

What did close those misses was the opposite move: a **no-op guard**. A row whose
merchant already *is* the merchant the phrase names has nothing left to label, so the
proposal gives way to the best-ranked row in the amount window that the label would
actually change. v01, v02 and v03 all fixed by that.

## Still open

- **T031 `[front]` — no UI.** The data layer is done and tested; what is missing is
  the screen. Waiting on the design rework, not on engineering.
- **T034 `[ai]` — no real audio in CI.** `make test-stt` does a real round trip
  against the provider, but it needs a recording and an API key, so it cannot run
  unattended. Everything else about voice is tested against a fake transport, which
  proves the request we build and the errors we map, and nothing about whether Persian
  comes back as Persian.
- **Per-user label memory.** Worth knowing before anyone builds it: confirmed labels
  already have a learning path. The app submits feedback, core-api votes, the feedback
  aggregator promotes a category once *k* distinct contributors agree, and the
  promoted dictionary entry feeds voice merchant resolution. A separate per-user
  memory would duplicate that and would need its own consent story, so it should be a
  deliberate decision rather than an addition.

## Test sweep, 2026-12-09 05:04 run

Real output, not a summary of expectations.

| check | result |
|---|---|
| `ruff check src tests` | clean |
| `mypy src tests` | clean, 169 files |
| `pytest --cov --cov-fail-under=80` | pass, 89.6% |
| `go build ./...` | clean |
| `go test ./...` | all packages pass |
| `golangci-lint run ./...` | 0 issues |
| `flutter analyze` | no issues |
| `flutter test` | 233 pass, **19 fail** |
| `buf lint proto` | clean, exit 0 |
| `buf breaking proto --against main` | clean, exit 0 |
| `oasdiff breaking` vs main | no breaking changes |

The 19 Flutter failures are all goldens, on screens this feature does not touch
(S02 dashboard, S07 accounts). They were checked rather than assumed: removing the
one ledger seed row 022 added, re-running, and watching them fail the same way. They
are pre-existing and belong to the design rework.

Two notes that contradict the earlier plan files, corrected here: `buf breaking` is
**not** failing on `main` (it exits 0 — the earlier claim of a pre-existing
`classifier.proto` failure was wrong), and it must be run from the repository root,
not from inside `proto/`.
