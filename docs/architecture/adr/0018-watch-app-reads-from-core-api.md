# ADR-0018: The Apple Watch app is a client of its own that reads the month from core-api

- **Status:** Proposed
- **Date:** 2027-01-02
- **Deciders:** Product owner (Roham); open: mobile and back-end lanes
- **Supersedes / Superseded by:** —

## Context

Feature 024 puts the month's spending on an Apple Watch. SmartFinance keeps the ledger on the phone (ADR-0001, INV-3), and the phone app exists for Android only. An Apple Watch pairs with an iPhone and never with an Android phone, so there is no local channel between our app and the watch.

The server holds a copy of the ledger for people who turned on cloud sync (016), and the contract has a call that returns a month's totals without any single transaction: `GET /v1/dashboard/summary`.

## Decision

The watch app is a standalone watchOS client. It registers as a device, signs in with the user's number, and reads the month's totals from `core-api`. It writes nothing and keeps only the last month it received.

- All rules (money, calendar, categories, session, sign-in) live in a Swift package without third-party code, which is tested on a Mac. The watch target holds views only.
- It uses the calls of the sealed contract. One value is missing (`platform: watchos`), proposed in `specs/024-watch-app/contracts/`.

## Alternatives considered

| Option | Pros | Cons |
|--------|------|------|
| A: standalone client of `core-api` (chosen) | Works without an iPhone app; no single transaction reaches the watch; no new server call | Only for people with cloud sync on; a sign-in of its own; a second code base to keep in step with the phone |
| B: companion of an iPhone app | The usual way; data could come from the phone | There is no iPhone app, and iOS does not let an app read SMS, so it would have no ledger of its own either |
| C: pull the ledger with `/v1/sync/pull` and add it up on the watch | Budgets would be possible today | The whole ledger with merchants and notes on the wrist, for one number |
| D: Wear OS tile fed by the Android app | Reaches more of our users; no server needed; data stays on paired devices | Not what was asked for; native Kotlin with the Wearable Data Layer. It stays possible next to this one |

## Consequences

**Positive**
- The phone stays the only writer, and losing the watch loses nothing.
- The least private screen gets the least data.

**Negative / accepted trade-offs**
- A third client to maintain, in Swift, which the project uses nowhere else.
- It is useless without cloud sync, which the running server does not offer yet (TD-009).
- Few people have both an Android phone and an Apple Watch.

## Revisit when

There is an iPhone app (then B), or more than a handful of users ask for Wear OS (then D).
