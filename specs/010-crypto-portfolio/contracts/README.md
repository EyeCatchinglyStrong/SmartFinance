# Contracts: Crypto (010)

| Contract | Authority | Status |
|---|---|---|
| `POST /v1/crypto/balances`, `GET /v1/crypto/prices` | `services/core/api/openapi.yaml` | sealed, validated 2026-11-06 |
| Address validation vectors | `testdata/crypto-address-vectors.json` (T002) | shared Go ↔ Dart |
| Token list | `services/core/config/crypto_tokens.yaml` (T003) | server config |

Ports (Go): `BalanceProvider.Fetch(ctx, network, address) ([]Asset, error)`, `PriceProvider.USD(ctx, symbols) (map[string]PriceUSD, error)`, `RateProvider.USDTIRR(ctx) (int64, error)`.

Device providers: `cryptoPortfolioProvider`, `cryptoTotalProvider` (for 011), routes `crypto`, `cryptoAdd`, `cryptoAsset`.
