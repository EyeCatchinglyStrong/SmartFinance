---

description: "Task list for 010-crypto-portfolio"
---

# Tasks: Read-Only Crypto Portfolio

**Input**: `specs/010-crypto-portfolio/`. Sealed contract: `openapi.yaml` (`/v1/crypto/balances`, `/v1/crypto/prices`).

**Prerequisites**: 001 (money/BigInt rules), 002 (Redis, secrets), 003 (`crypto_wallets`, `crypto_assets`, `CryptoRepository`), 004 (kit, `formatCryptoQuantity`, donut, stale banner), 005 (auth, rate limiter, API client).

**Tests**: Required.

## Design Gate *(required before `[front]` work)*

| Screen | Assets | Status |
|---|---|---|
| S08 Crypto Portfolio | `docs/design-system/screens/s08_crypto_portfolio.{html,png}` | APPROVED (Mohammad Yavari, 2026-10-31) |
| S09 Add Address | `s09_add_crypto_address.{html,png}` | APPROVED (2026-10-31) |
| M10 Asset Detail | `m10_crypto_asset_detail_modal.{html,png}` | APPROVED (2026-11-06) |
| Empty/stale states | c02/c03/c04 (004) | PENDING in 004 |

## Format: `[ID] [P?] [Story] [domain] Description`

---

## Phase 1: Setup

- [x] T001 [devops] Add `ETHERSCAN_API_KEY_FILE`, `TRONGRID_API_KEY_FILE`, provider base URLs, `CRYPTO_PROVIDERS=fake|real`, and `CRYPTO_RATE_*` to `make dev-secrets`, `deploy/compose/.env.example`, and `services/core/.env.example` (fake by default)
- [x] T002 [P] [back] Write `testdata/crypto-address-vectors.json` (≥ 40 cases from public EIP-55/BIP-173/BIP-350/base58 test vectors + Tron examples: valid, bad checksum, wrong network, mixed case, BIP-21 URIs) and `testdata/crypto-valuation-expected.json` (balances × prices → expected integer values, incl. overflow) (FR-002, SC-002, SC-003)
- [x] T003 [P] [back] Write `services/core/config/crypto_tokens.yaml` (USDT/USDC contracts + decimals on ethereum, arbitrum, polygon, bsc, tron) with a startup validator and test (FR-014)

---

## Phase 2: Foundational — validation (both sides, TDD)

- [x] T004 [P] [back] Write tests against the vectors, then implement `internal/infrastructure/crypto/address/validate.go` (EIP-55, bech32/bech32m, base58check 0x00/0x05, Tron 0x41) (FR-002)
- [x] T005 [P] [front] Write tests against the same vectors, then implement `lib/features/crypto/address_validator.dart` (+ BIP-21 parsing) and `secret_guard.dart` (BIP-39 word list asset, 64-hex, WIF, `xprv`/`yprv`/`zprv` refusal; never logs input) (FR-002, FR-003)

---

## Phase 3: User Story 4 - Backend proxy (Priority: P1) 🎯 MVP

- [x] T006 [US4] [back] Write tests (httptest providers), then implement provider adapters `internal/infrastructure/crypto/{etherscan.go,esplora.go,trongrid.go,coingecko.go,nobitex.go}` with JSON numbers parsed as strings → integer scaling (no float64), 3 s timeouts, and `fake.go` driven by fixture files (FR-012)
- [x] T007 [US4] [back] Write tests, then implement `cache.go` (fresh 5 min / stale 24 h under `sha256(network:address)`), `limits.go` (per-provider token buckets), and singleflight coalescing (FR-010, SC-004)
- [x] T008 [US4] [back] Write use-case tests (partial failure, stale, all-unavailable → 503, invalid address item, index-only results), then implement `usecase/crypto/{balances.go,prices.go}` and `controllers/v1/crypto_controller.go` with auth, per-device rate limits (30/h balances, 60/h prices), and `X-Cache-Stale` (FR-010, FR-011, FR-013)
- [x] T009 [US4] [back] Add address redaction: a slog `ReplaceAttr` rule and Sentry scrubbing for the crypto routes, metrics labels limited to `network`; integration test `tests/integration/crypto/redaction_test.go` scans logs, traces, metrics, and Sentry fake transport for the test addresses → 0 (FR-013, SC-005)
- [x] T010 [US4] [back] Integration test `tests/integration/crypto/proxy_test.go`: 20 concurrent identical requests → 1 provider call; cache hit p95; stale fallback; provider 429 handling; contract validation against the sealed openapi paths and examples (FR-020, FR-021, SC-004)

---

## Phase 4: User Story 1 - Add address S09 (Priority: P1)

- [x] T011 [US1] [front] Write tests, then implement `qr_scan.dart` (`mobile_scanner` camera with torch + gallery `analyzeImage`, camera-permission rationale and denied fallback) (FR-001)
- [x] T012 [US1] [front] Write widget + golden tests against `s09_add_crypto_address.png` (empty, valid EVM, invalid checksum, secret refused, duplicate), then implement `add_address_page.dart` (network selector, paste, live validation message, label, privacy notice, save → `CryptoRepository.addWallet` + immediate sync) (FR-001–FR-003, US1 AS1–AS6)

---

## Phase 5: User Story 2 - Portfolio S08 (Priority: P1)

- [x] T013 [P] [US2] [front] Write tests against `crypto-valuation-expected.json`, then implement `valuation.dart` (BigInt formulas from research R5, weighted 24h change, aggregation by symbol, overflow flag) (FR-004, SC-003)
- [ ] T014 [US2] [front] Write tests (fake API), then implement `crypto_sync.dart` (batches ≤ 20, prices for held symbols, update `crypto_assets`, refresh policy, stale flags) and `cryptoTotalProvider` (FR-006, FR-007)
- [ ] T015 [US2] [front] Write widget + golden tests against `s08_crypto_portfolio.png` (populated, stale banner, partial unavailable, empty c03), then implement `portfolio_page.dart` + `portfolio_controller.dart` (totals Rial/Toman + USD, change, USDT rate, last update + refresh, donut, asset list, wallets list, FAB → S09, read-only stamp) (FR-004, US2 AS1–AS5)

---

## Phase 6: User Story 3 - Asset detail M10 (Priority: P2)

- [x] T016 [US3] [front] Write widget + golden tests against `m10_crypto_asset_detail_modal.png`, then implement `asset_detail_sheet.dart` (exact quantity, USD unit price, change, holding addresses in Plex Mono LTR, copy + snackbar, explorer link via `url_launcher` with the one-time disclosure, delete address with confirm) (FR-005)

---

## Phase 7: Polish

- [ ] T017 [front] Patrol E2E `integration_test/crypto_test.dart` with fake providers: add address via gallery QR image → S08 totals → M10 → delete; record SC-001 timing in quickstart "Measured"
- [x] T018 [devops] Staging check: real providers reachable from the deployment host (record latency and any blocks); if a provider is blocked, configure an alternative base URL and note it in `docs/ops/crypto-providers.md`
- [x] T019 [P] [back] Update `specs/RUBRIC-COVERAGE.md` (#12 mocking external services, #55 rate limiting on crypto routes) and backend-architecture §8.2 with the provider table

---

## Phase 8: Sprint 1 Review Remediation (`docs/reviews/sprint1-comprehensive-review.md`)

- [x] T020 [P] [US4] [back] Fix corrupted Tron USDT TRC-20 contract address in `services/core/config/crypto_tokens.yaml` (`TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6t`), fix `tronAddressRegex` typo (`P-z` → `P-Za-km-z`) and add checksum validation in `config/crypto_tokens.go`, fix `FakeCryptoProvider` Tron USDT contract, consolidate the duplicate `LoadCryptoTokensConfig` loader (`config/` vs `infrastructure/crypto/`), and wire provider base URL / API key env vars (`NOBITEX_BASE_URL`, `ETHERSCAN_API_KEY`, `TRONGRID_API_KEY`, `COINGECKO_API_KEY`) into `bootstrap.Config` and `wire/sets.go` (Review C-2, H-4, M-7)
- [x] T021 [P] [US4] [back] Remove hardcoded bypass maps (`knownBitcoinFixtures`, `knownTronFixtures`, `knownEVMFixtures`, and `bc1pw508...` exception) from `services/core/internal/infrastructure/crypto/address/validate.go`, replace invalid vectors in `testdata/crypto-address-vectors.json` with cryptographically valid synthetic vectors, implement BIP-173/BIP-350 5-to-8-bit witness program length and padding checks, and pass normalized addresses with `url.PathEscape` to providers (Review C-3; INV-8)
- [x] T022 [P] [US4] [back] Harden all 5 crypto providers in `services/core/internal/infrastructure/crypto/` (`etherscan.go`, `esplora.go`, `trongrid.go`, `coingecko.go`, `nobitex.go`): cap `resp.Body` reads with `io.LimitReader(resp.Body, 2<<20)`, reject `Etherscan` `status != "1"` or non-numeric results (never cache error text as `"ok"`), reject `TronGrid` `!Success`, and reject `Nobitex` `status != "ok"`, with `httptest` error-path tests (Review C-6, C-7)
- [x] T023 [P] [US4] [back] Fix `CryptoBalancesRequest` `binding:` → `validate:` tags in `crypto_controller.go`, enforce `(chain, network)` pairing, propagate `limiter.Wait` errors, bound-parallelize wallet lookups in `BalancesUseCase`, fix `PricesUseCase` cache overwrite thrashing, deep-copy slices and add bounded TTL eviction in `MemoryCryptoCache` & `DeviceRateLimiter`, and upgrade `redaction_test.go` & `proxy_test.go` to test real `bootstrap.InitLogger` + `routes.SetupRouter` + Sentry fake transport + `/v1/crypto/balances` OpenAPI + provider 429 handling (Review C-5, H-1, H-3, H-6; INV-8)

---

## Dependencies & Execution Order

```text
Setup (T001–T003) → Validation (T004–T005) → Backend US4 (T006–T010) ∥ Device US1 (T011–T012) → US2 (T013–T015, needs US4 or fakes) → US3 (T016) → Polish
```

011 depends on `cryptoTotalProvider` (T014).

## Notes

- Issue export labels: per tag + `feature:010-crypto-portfolio`; milestone `010 crypto-portfolio`.
- Use only public test-vector or synthetic addresses in tests and examples.
