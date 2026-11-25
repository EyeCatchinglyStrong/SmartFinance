# Feature Specification: Read-Only Crypto Portfolio

**Feature Branch**: `010-crypto-portfolio` (implementation: `sprint1/feat/core-crypto` [back], `sprint1/feat/app-crypto` [front])

**Created**: 2026-11-06

**Status**: Draft

**Input**: "Implement S08 and its dependencies." Planning decision (2026-11-06): S09 (add address with QR) and M10 (asset detail) are in scope. Read-only, public addresses only (INV-8).

## Design Readiness *(required for user-facing work)*

- **Design mockup / assets**: S08 `docs/design-system/screens/s08_crypto_portfolio.{html,png}`; S09 `s09_add_crypto_address.{html,png}`; M10 `m10_crypto_asset_detail_modal.{html,png}`.
- **Receipt design-system elements used**: `ReceiptSlip`, `AmountText` (Rial/Toman + USD line), `DonutChart`, `LedgerRow`-style asset rows, `ReceiptStamp` («فقط خواندنی», chain badges), `StaleBanner`, `ReceiptButton`, `SegmentedToggle` (chain picker), `ReceiptTextField` (LTR address, Plex Mono), `ReceiptSheet` (M10), `EmptySlip` (c03 crypto variant).
- **Design-system additions required**: None beyond 004's c02/c03/c04 states.
- **Human designer approval**: S08 Approved (2026-10-31), S09 Approved (2026-10-31), M10 Approved (2026-11-06).
- **Approver and date**: Mohammad Yavari.
- **Approval evidence**: `docs/design-system/SCREEN_CATALOG.md`.

## Context

Users hold crypto alongside bank money (the "one view of all assets" promise). SmartFinance tracks it read-only: the user adds **public addresses** (never keys or seed phrases, INV-8), and the app shows token balances, prices in USD and Toman, 24-hour change, allocation, and the total that feeds net worth on S02 (011). Addresses live only on the phone (architecture §9.1). Balance and price lookups go through `core-api` as a proxy with caching, request coalescing, rate limiting, and a stale fallback (backend-architecture §8.2), so the device never calls explorers directly and providers can change without an app update.

## Clarifications

### Session 2026-11-06

- Q: Which data providers? → A: Balances: an Etherscan-V2-compatible multichain API for Ethereum, Arbitrum, Polygon, and BSC (one key); mempool.space-compatible Esplora API for Bitcoin (no key); TronGrid for Tron. Prices: CoinGecko (USD + 24h change); USDT→IRR rate from Nobitex's public market API. Every provider sits behind a port with a fake for tests, and base URLs are config, so a self-hosted or alternative provider can be swapped in.
- Q: Which assets are tracked per chain? → A: The native coin plus a configured token list per network (Sprint 1: USDT and USDC on EVM networks and Tron, as TRC-20/ERC-20/BEP-20). The list is server config, so adding tokens needs no app release.
- Q: How are Bitcoin xpubs handled? → A: Out of Sprint 1. Single addresses only (Native SegWit `bc1q…`, Taproot `bc1p…`, Nested SegWit `3…`, Legacy `1…`).
- Q: Does the server store addresses? → A: No. Addresses appear only in request bodies and in memory. Redis caches balances under `sha256(network:address)` for 5 minutes (stale copy kept 24 h for fallback). Logs and metrics never contain addresses (architecture §9.1, INV-8).
- Q: How are Toman values computed without floats? → A: Every value uses integer math: `value_irr_minor = balance_raw × irr_minor_per_unit / 10^decimals` with big-integer arithmetic. The IRR price per unit is `usd_cents × usdt_irr_minor / 100` (all integers). Overflow beyond int64 sets `value_overflow` (003).
- Q: When does the app refresh? → A: On S08 open if older than 5 minutes, on pull-to-refresh or «تازه‌سازی», and at most every 30 minutes in the background while S02/S08 is visible. No background refresh when the app is closed.
- Q: Can the user be warned if they paste a private key or seed phrase? → A: Yes. S09 detects 12/24-word mnemonics and 64-hex private keys, refuses them, and shows the approved privacy notice. The text is never stored or sent.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Add a public address (S09) (Priority: P1)

The user picks a network (EVM: Ethereum/Arbitrum/Polygon/BSC, Bitcoin, Tron), scans a QR code or pastes an address, sees a live validity check («قالب و ارقام کنترلی آدرس شبکه اتریوم صحیح است»), adds an optional label, and saves.

**Why this priority**: Without an address, the portfolio is empty.

**Independent Test**: Add one valid address per chain (synthetic or public test-vector addresses), try invalid checksums, the wrong network, and a pasted 12-word phrase.

**Acceptance Scenarios**:

1. **Given** S09, **When** the user scans a QR code (camera, or an image from the gallery), **Then** the address field fills (BIP-21 `bitcoin:`/`ethereum:` URIs are parsed, and amount parameters are ignored), and validation runs.
2. **Given** an EVM address, **Then** it must be 0x + 40 hex; a mixed-case address must pass EIP-55. **Given** Bitcoin, **Then** bech32/bech32m or base58check with the right version byte. **Given** Tron, **Then** base58check with the `T` prefix (0x41). Invalid → inline error, save disabled.
3. **Given** a 12/18/24-word phrase or a 64-hex string, **Then** it is rejected with the security warning, and the clipboard text is not kept.
4. **Given** a valid address already tracked on the same network, **Then** the user is told it already exists.
5. **Given** save, **Then** a `crypto_wallets` row is stored on the device, and a balance fetch starts immediately.
6. **Given** camera permission denied, **Then** paste and gallery options still work, with an explanation.

---

### User Story 2 - See the crypto portfolio (S08) (Priority: P1)

The user opens the Crypto tab and sees the total in Rials/Tomans and USD, the 24h change, the USDT rate, the time of the last price update, the allocation donut, the asset list (symbol, balance, Toman value, USD value, 24h change), and the tracked addresses with chain badges.

**Why this priority**: The approved Sprint 1 screen and the crypto part of net worth.

**Independent Test**: With fake providers returning fixed balances/prices, open S08 and compare the numbers against hand-computed integer expectations; then make providers fail and check the stale banner.

**Acceptance Scenarios**:

1. **Given** tracked wallets, **Then** S08 matches the approved layout: total (Rial or Toman per mode, plus «$ ۱,۸۵۲.۴۰»), 24h change (value-weighted), «تتر: ۶۷,۲۵۰ تومان», «بروزرسانی قیمت‌ها: ۱۵ دقیقه پیش» + «تازه‌سازی», donut, asset list aggregated across wallets by symbol, wallets list.
2. **Given** prices or balances older than 5 minutes or `is_stale`, **Then** the stale banner shows with relative time and retry; numbers still show.
3. **Given** a provider outage with no cache, **Then** affected assets show «نامشخص» and are excluded from the total, with a note; other assets still show.
4. **Given** no wallets, **Then** the c03 crypto empty state shows with «افزودن آدرس عمومی جدید».
5. **Given** the read-only stamp, **Then** «فقط خواندنی» is always visible, as approved.

---

### User Story 3 - Asset detail (M10) (Priority: P2)

Tapping an asset opens M10: total value in Toman, quantity with full precision, USD unit price, 24h change, and every tracked address holding it (label, network, read-only stamp), with copy and an explorer link, and delete for an address.

**Acceptance Scenarios**:

1. **Given** M10, **Then** it matches the approved layout, and the quantity shows exactly from `balance_raw`/`decimals` (e.g. `۰.۰۳۴۲۰۰۰۰ BTC`).
2. **Given** «کپی آدرس», **Then** the address is copied, with a confirmation snackbar.
3. **Given** «مشاهده در اکسپلورر», **Then** the external browser opens the network's explorer URL (Etherscan/Arbiscan/Polygonscan/BscScan, mempool.space, Tronscan). A one-time notice says the explorer will see the address.
4. **Given** «حذف آدرس», **Then** after confirmation the wallet and its assets are deleted locally.

---

### User Story 4 - Backend proxy with caching and protection (Priority: P1)

The backend answers balance and price requests quickly, coalesces identical lookups, respects provider rate limits, serves stale data when providers fail, and never records addresses.

**Independent Test**: Integration tests with fake providers (latency, 429, 5xx), concurrent identical requests, and a log/metrics scan for the test addresses.

**Acceptance Scenarios**:

1. **Given** 20 concurrent requests for the same address, **Then** exactly one provider call is made (singleflight), and all get the same result.
2. **Given** a cached balance younger than 5 minutes, **Then** no provider call is made.
3. **Given** a provider 429/5xx/timeout (3 s) with a stale cache entry, **Then** the response has `is_stale: true` and `X-Cache-Stale: true`. Without any cache, the item has `status: unavailable` (other items still succeed), and if every item is unavailable, 503.
4. **Given** per-provider token buckets, **Then** outgoing calls never exceed the configured rates.
5. **Given** an invalid address, **Then** that item gets `status: invalid_address` (server-side validation mirrors the device).
6. **Given** any request, **Then** logs, metrics labels, traces, and error reports contain no address (only `network` and a count).
7. **Given** price requests, **Then** USD and IRR prices are integers (cents, Rials), and the USDT/IRR rate comes from the configured exchange with the same stale rules.

### Edge Cases

- Tokens with 18 decimals and huge raw balances (dust or spam tokens): only configured tokens are fetched, so spam airdrops are ignored.
- An EVM address used on several networks: the user adds it once per network; the same address under different networks is allowed.
- A balance of 0: shown as `۰` and excluded from the donut.
- A price exists but the balance fetch failed: the asset shows the last known quantity (stale).
- Chain reorgs or pending transactions: balances are confirmed balances only (mempool excluded for Bitcoin).
- IRR rate jumps: values recompute on the next price fetch; no history kept in Sprint 1.
- Toman display of very large IRR values: 004 `AmountText` overflow rules apply.

## Requirements *(mandatory)*

### Functional Requirements

**Device**

- **FR-001**: S09 MUST implement the approved layout: network selector (EVM networks grouped), QR scanner (camera with torch, gallery image), paste, live validation message, label, privacy notice, save/cancel.
- **FR-002**: Address validation MUST implement EIP-55 (EVM), bech32/bech32m + base58check (Bitcoin), base58check with 0x41 version (Tron), and BIP-21 URI parsing, using shared vectors `testdata/crypto-address-vectors.json` with the server.
- **FR-003**: S09 MUST detect and refuse mnemonics (BIP-39 word list, 12/15/18/21/24 words), 64-hex private keys, Bitcoin WIF keys (base58check, version 0x80, starting `5`/`K`/`L`), and extended private keys (`xprv`/`yprv`/`zprv`), and MUST NOT store, log, or send them.
- **FR-004**: S08 MUST implement the approved layout and compute all values with integer/BigInt math as in the clarifications, aggregating per symbol across wallets.
- **FR-005**: M10 MUST implement the approved layout with exact quantity formatting (004 `formatCryptoQuantity`), copy, explorer link with a one-time disclosure, and delete.
- **FR-006**: A `CryptoRepository` sync service MUST fetch balances (batches ≤ 20 wallets) and prices for held symbols via the 005 API client, update `crypto_assets` (balance, prices, values, `change_24h_bp`, `is_stale`, `priced_at`), and follow the refresh policy in the clarifications.
- **FR-007**: A `cryptoTotalProvider` (IRR minor, USD cents, stale flag) MUST be exposed for S02 net worth (011).

**Backend**

- **FR-010**: `POST /v1/crypto/balances` MUST validate each wallet, look up the Redis cache (`crypto:bal:{sha256(network:address)}`, 5 min fresh, 24 h stale), coalesce misses with singleflight, call the network's provider through rate-limited ports, and return per-item results by index without echoing addresses.
- **FR-011**: `GET /v1/crypto/prices` MUST return USD cents, IRR Rials, and 24h change in basis points for requested symbols, using CoinGecko (USD) and Nobitex (USDT/IRR) behind ports, cached 5 min (stale 24 h), integers only.
- **FR-012**: Provider ports MUST exist for EVM (Etherscan-V2-compatible: native `balance`, `tokenbalance` per configured contract), Bitcoin (Esplora `/address/{addr}` funded − spent chain stats), Tron (TronGrid account + TRC-20 balances), prices, and the IRR rate, each with a fake for tests and per-provider token buckets (`CRYPTO_RATE_*` config).
- **FR-013**: All crypto code paths MUST redact addresses from logs, traces, metrics labels, and Sentry events. The per-device rate limit is 30 requests/hour for balances and 60/hour for prices.
- **FR-014**: The configured token list (`crypto_tokens.yaml`: network → symbol, contract, decimals) MUST be server config, validated at startup.

**Contracts & tests**

- **FR-020**: Endpoints are sealed in `openapi.yaml` (done in plan) with 200/4xx/503 examples.
- **FR-021**: Integration tests MUST cover coalescing, caching, stale fallback, partial failures, rate limits, invalid addresses, and the address-redaction scan (rubric #10, #12, #44 groundwork via singleflight + caching).

### Key Entities

Device: `crypto_wallets`, `crypto_assets` (003). Server: Redis cache entries (hashed keys), provider configs, token list. No server-side persistent storage of addresses.

## Success Criteria *(mandatory)*

- **SC-001**: Adding an address (paste or scan) takes under 20 seconds (usability test).
- **SC-002**: 100% of the shared address vectors validate identically on device and server; 100% of mnemonic/private-key inputs are refused.
- **SC-003**: S08 values match hand-computed integer expectations exactly on the fake-provider fixture set (0 rounding differences).
- **SC-004**: Balance requests p95 < 150 ms on cache hits and < 3 s on misses; 20 concurrent identical requests → 1 provider call.
- **SC-005**: 0 addresses found in server logs, traces, metrics, or Sentry during the integration suite.

## Assumptions

- API keys for the EVM explorer and TronGrid are provided by the team (free tiers). Bitcoin, CoinGecko, and Nobitex public endpoints need no key, subject to their terms and rate limits.
- Provider reachability from the hosting location is verified in a staging task; ports allow swapping providers if one is blocked.
- Redis comes from 002; the 005 auth middleware and rate limiter are reused.
