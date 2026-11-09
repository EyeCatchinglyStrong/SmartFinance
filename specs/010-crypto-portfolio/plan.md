# Implementation Plan: Read-Only Crypto Portfolio

**Branch**: `010-crypto-portfolio` (`sprint1/feat/core-crypto` [back], `sprint1/feat/app-crypto` [front]) | **Date**: 2026-11-06 | **Spec**: [spec.md](spec.md)

## Summary

- **Backend**: balance and price proxy, with provider ports (Etherscan V2, Esplora, TronGrid, CoinGecko, Nobitex), Redis fresh and stale cache under hashed keys, singleflight, per-provider token buckets, integer-only parsing, and address redaction.
- **Device**: S09 add-address with QR, shared validation vectors, and mnemonic/private-key refusal; S08 portfolio with BigInt valuation and stale handling; M10 asset detail; a sync service; and `cryptoTotalProvider` for 011.

Contracts are sealed in `openapi.yaml`. Decisions are in [research.md](research.md).

## Technical Context

Go 1.24 (singleflight, x/time/rate, x/crypto/sha3), Dart/Flutter (`mobile_scanner`, `pointycastle`, `url_launcher`), Redis · Testing: Go unit + integration with fake providers (httptest), Dart unit/widget/golden, patrol · Performance: p95 < 150 ms cached / < 3 s miss · Constraints: INV-7, INV-8, address privacy (§9.1).

## Constitution Check

| Rule | Status | Evidence |
|---|---|---|
| Art. I | PASS | `[back]` proxy; `[front]` screens; `[devops]` secrets/config + staging check |
| Art. II §2 | PASS | openapi sealed |
| Art. VII | PASS | S08/S09/M10 approved |
| INV-7/8 | PASS | integer parsing/valuation; public addresses only; refusal of secrets |

## Project Structure

```text
services/core/internal/usecase/crypto/{balances.go,prices.go}
services/core/internal/infrastructure/crypto/{etherscan.go,esplora.go,trongrid.go,coingecko.go,nobitex.go,fake.go,cache.go,limits.go,address/validate.go}
services/core/internal/presentation/controllers/v1/crypto_controller.go
services/core/config/crypto_tokens.yaml
apps/mobile/lib/features/crypto/{portfolio_page.dart,portfolio_controller.dart,add_address_page.dart,qr_scan.dart,asset_detail_sheet.dart,crypto_sync.dart,valuation.dart,address_validator.dart,secret_guard.dart}
testdata/{crypto-address-vectors.json,crypto-valuation-expected.json}
```

## Complexity Tracking

None.
