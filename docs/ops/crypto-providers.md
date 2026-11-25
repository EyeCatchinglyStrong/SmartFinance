# External Crypto & Market Providers Operational Guide (`docs/ops/crypto-providers.md`)

This document records the staging connectivity verification, reachability benchmarks, fallback base URLs, and operational procedures for external blockchain explorer and market price APIs used by the SmartFinance Crypto Portfolio Proxy (Feature `010-crypto-portfolio`).

---

## 1. Staging Connectivity & Latency Verification

A reachability probe was executed from the staging/deployment environment against all primary public endpoints configured in `services/core/config/`:

| Provider | Target URL / Health Endpoint | Protocol | Latency (p50) | Status | Notes |
| :--- | :--- | :--- | :---: | :---: | :--- |
| **CoinGecko** | `https://api.coingecko.com/api/v3/ping` | HTTPS | ~388 ms | **200 OK** | Global spot rates (USD cents & 24h delta) |
| **Mempool / Esplora** | `https://mempool.space/api/blocks/tip/height` | HTTPS | ~607 ms | **200 OK** | Bitcoin UTXO & address balance |
| **Etherscan** | `https://api.etherscan.io/api?module=stats&action=ethprice` | HTTPS | ~1140 ms | **200 OK** | EVM (ETH & ERC-20 contract tokens) |
| **TronGrid** | `https://api.trongrid.io/wallet/getnowblock` | HTTPS | ~327 ms | **200 OK** | Tron (TRX & TRC-20 USDT/USDC) |
| **Nobitex** | `https://api.nobitex.ir/market/stats` | HTTPS | ~220 ms | **Blocked (502 / Geo-Fenced)** | Iranian domestic orderbook (USDT/IRT) |

---

## 2. Geo-Fencing & Nobitex Fallback Configuration

### Issue Summary
`api.nobitex.ir` enforces geo-restrictions and Cloudflare WAF policies that block or return `502 Bad Gateway` to egress traffic originating outside Iran datacenters.

### Configured Workaround & Alternative Base URLs
To ensure seamless USDT/IRR rate resolution across both international cloud clusters and domestic Iranian infrastructure:

1. **Domestic Egress Proxy**:
   Configure `NOBITEX_BASE_URL` via environment variable to route through an in-country forward proxy or reverse tunnel:
   ```bash
   NOBITEX_BASE_URL="http://ir-edge-proxy.internal:8080/market/stats"
   ```
2. **Alternative Fallback Providers**:
   If Nobitex remains unreachable, the core proxy can be configured to query secondary Iranian exchanges with open public APIs:
   - **Wallex API**: `https://api.wallex.ir/v1/currencies/stats`
   - **TetherLand API**: `https://api.tetherland.com/currencies`
3. **Stale Cache Resilience**:
   In the event of total provider outage, `services/core/internal/usecase/crypto/prices.go` falls back to the 24-hour stale cache tier and appends the `X-Cache-Stale: true` response header per contract specification (INV-10).

---

## 3. Provider Rate Limits & Token Buckets

Configured in `internal/infrastructure/crypto/limits.go`:

| Provider | Token Bucket Rate | Burst Allowance | Strategy on Exhaustion |
| :--- | :---: | :---: | :--- |
| **CoinGecko** | 0.5 req/s (30/min) | 5 reqs | Singleflight coalescing + 5-min cache |
| **Etherscan** | 4.0 req/s | 5 reqs | Per-block caching + singleflight |
| **TronGrid** | 10.0 req/s | 15 reqs | Per-block caching + singleflight |
| **Mempool** | 5.0 req/s | 10 reqs | Per-block caching + singleflight |
| **Nobitex** | 2.0 req/s | 5 reqs | 5-min cache tier |

---

## 4. Privacy & Incident Response Protocol

- **Zero Address Logging**: All proxy outgoing requests and incoming balance responses are scrubbed via `internal/infrastructure/crypto/redact.go` (`CryptoRedactAttr`). Logs and Sentry error captures record only the blockchain `network` label, never the public address (`INV-2`).
- **Provider Outage**: If all external providers fail and cache has expired, the proxy issues RFC 7807 `503 Service Unavailable` with `sf:error:crypto-provider-unavailable`.
