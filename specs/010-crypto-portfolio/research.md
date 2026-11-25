# Research: Crypto Portfolio (010)

## R1. Providers (behind ports, base URLs in config)
| Network | Provider (default) | Calls |
|---|---|---|
| ethereum, arbitrum, polygon, bsc | Etherscan API V2 (`chainid` param: 1, 42161, 137, 56) | `module=account&action=balance`, `action=tokenbalance&contractaddress=` per configured token |
| bitcoin | Esplora (mempool.space) | `GET /api/address/{addr}` → `chain_stats.funded_txo_sum - spent_txo_sum` |
| tron | TronGrid | `GET /v1/accounts/{addr}` (TRX `balance` in sun + `trc20` map) |
| prices | CoinGecko | `/simple/price?ids=…&vs_currencies=usd&include_24hr_change=true` (decimal → cents via string parsing, no float) |
| IRR | Nobitex | `/v3/orderbook/USDTIRT` or market stats → the last trade price in Toman → ×10 Rials (string → int) |

Provider decimals are parsed from JSON **as strings** (`json.Number` / `decimal` text) and converted with integer scaling, so no float64 touches money (archtest float rule).

## R2. Caching & coalescing
- `golang.org/x/sync/singleflight` keyed by `sha256(network:address)`; Redis `crypto:bal:{hash}` → JSON assets + `fetched_at`; fresh 5 min; a stale copy `crypto:bal:stale:{hash}` 24 h. Prices: `crypto:price:{symbol}`, `crypto:usdtirr`.
- Token buckets per provider (`golang.org/x/time/rate`): defaults Etherscan 4 rps, TronGrid 10 rps, mempool 5 rps, CoinGecko 0.5 rps, Nobitex 2 rps. Waiting > 3 s → treat as unavailable.

## R3. Address validation (Go + Dart, shared vectors)
- EIP-55 (Keccak-256 of lowercase hex; Go `golang.org/x/crypto/sha3`, Dart `pointycastle` Keccak). Bech32/bech32m per BIP-173/350 (HRP `bc`), base58check for `1…` (0x00) / `3…` (0x05), Tron base58check 0x41. Vectors from the BIPs/EIP test vectors (public) in `testdata/crypto-address-vectors.json`.
- Mnemonic detection: tokens all in the BIP-39 English word list (bundled) and count ∈ {12,15,18,21,24}; private key: `^(0x)?[0-9a-fA-F]{64}$`.

## R4. QR
- `mobile_scanner` (CameraX/ML Kit on Android; works offline with the bundled model) with `analyzeImage` for gallery images; the camera permission is requested on S09 open with the rationale.

## R5. Integer valuation
- `irr_per_unit = usd_cents × usdt_irr_minor / 100` (BigInt). `value_irr = balance_raw × irr_per_unit / 10^decimals`. `value_usd_cents = balance_raw × usd_cents / 10^decimals`. Truncation toward zero. Weighted 24h change = Σ(value × bp) / Σ value (BigInt) → int bp.
