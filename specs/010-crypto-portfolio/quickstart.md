# Quickstart & Validation: Crypto (010)

```bash
make core-test-integration      # coalescing, cache, stale, partial failure, rate limits, redaction scan
make mobile-test                # address vectors, mnemonic refusal, integer valuation, S08/S09/M10 goldens
CRYPTO_PROVIDERS=fake make stack-up
```
1. S09: add one address per network from the vectors (paste + QR image from gallery); paste a 12-word phrase → refused.
2. S08 with fake providers → totals equal `testdata/crypto-valuation-expected.json` (SC-003).
3. Stop fake providers → stale banner; clear cache → «نامشخص» for affected assets.
4. `hey -n 20 -c 20` same address → provider call count 1 (SC-004).
5. Staging: real providers reachable from the host; record latency (FR assumptions).
