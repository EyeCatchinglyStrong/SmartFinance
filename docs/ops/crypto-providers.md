# Crypto External Providers Staging & Reachability Report

This document records the connectivity status, latency benchmarks, rate-limiting policies, and alternative fallback endpoints for external blockchain and cryptocurrency market data providers used by the `core-api` crypto portfolio proxy service.

---

## 1. Staging Connectivity Matrix

Tests executed from deployment host against external provider endpoints:

| Provider | Purpose | Primary Base URL | Status | Latency (p50 / p95) | Notes / Reachability |
| :--- | :--- | :--- | :---: | :---: | :--- |
| **Etherscan** | EVM native & ERC-20 token balances | `https://api.etherscan.io` | **Reachable (200)** | ~850 ms / ~1250 ms | Rate limit: 5 req/s (free tier); requires API key for production throughput. |
| **Esplora (Blockstream)** | Bitcoin native balance (UTXO satoshis) | `https://blockstream.info/api` | **Reachable (200)** | ~620 ms / ~865 ms | Rate limit: 10 req/s. Open API, zero auth required. |
| **TronGrid** | Tron native TRX & TRC-20 balances | `https://api.trongrid.io` | **Reachable (200)** | ~450 ms / ~680 ms | `/v1/accounts/{address}` reachable. Production requires `TRON-PRO-API-KEY`. |
| **CoinGecko** | Crypto asset USD prices & 24h change | `https://api.coingecko.com/api/v3` | **Reachable (200)** | ~550 ms / ~760 ms | `/simple/price` reachable. Free tier: 30 req/min (0.5 rps token bucket enforced in `limits.go`). |
| **Nobitex** | USDT/IRT orderbook & Rial rate | `https://api.nobitex.ir` | **Restricted / Geo-blocked** | ~90 ms (502 / Geo-block) | Direct access from cloud VMs outside Iran may be rate-limited or Cloudflare/Arvan-filtered. Fallback required. |

---

## 2. Blocked Provider Alternatives & Fallbacks

### Nobitex USDT/IRT Rate Alternatives
When Nobitex returns HTTP 403/502/503 or fails DNS resolution outside Iran:
1. **Wallex Public Market API (Fallback 1)**:
   - Base URL: `https://api.wallex.ir/v1/currencies/stats`
   - Payload: Extracts `USDT` last trade price in Rials.
2. **Navasan Exchange API (Fallback 2)**:
   - Base URL: `https://api.navasan.tech/latest/?api_key={KEY}`
   - Provides canonical IRR rates for USDT and major FX.
3. **Internal Egress Proxy (Recommended for Staging/Production)**:
   - Host a forward proxy inside Tehran/Karaj cloud region (`egress-tehran.smartfinance.internal`) routing outbound requests to `https://api.nobitex.ir`.
   - Set in environment: `CRYPTO_NOBITEX_BASE_URL=https://nobitex-proxy.internal.smartfinance.ir`

### Bitcoin Mempool Alternative
If `blockstream.info` experiences throttling or degraded latency:
- Fallback Base URL: `https://mempool.space/api`
- Implements 100% compatible Esplora REST API format (`/address/{address}`).

---

## 3. Resilience & Protection Architecture

To ensure high availability and prevent cascading failures:
1. **In-Memory Cache & Request Coalescing (`cache.go`)**:
   - Fresh tier: 5 minutes.
   - Stale tier: 24 hours.
   - Singleflight request coalescing ensures 20 concurrent requests coalesce into 1 outbound call.
2. **Per-Provider Token Bucket Limiter (`limits.go`)**:
   - Hard upper bounds configured per provider prevent rate-limit bans (e.g., CoinGecko 0.5 rps).
3. **Per-Device Rate Limiter (`device_limiter.go`)**:
   - 30 requests/hour for balances, 60 requests/hour for market prices returning RFC 7807 429 Too Many Requests.
4. **Deterministic Offline Fakes (`fake.go`)**:
   - For continuous integration and local development, `FakeCryptoProvider` provides deterministic fixtures with zero external network dependencies.
