# Quickstart & Validation: Shared Spaces (013)

```bash
make core-test core-test-integration   # allocation + greedy property tests, authz matrix, idempotency, encryption scan
make mobile-test                        # split allocator vectors, S11/S12 goldens, cache
make mobile-e2e TEST=spaces             # two emulators against `make dev-up`
```
1. User A creates «سفر شمال», user B joins by code, A adds a placeholder «رضا».
2. Add the 4 mockup expenses → S12 balances and plan match `s12_space_detail_splitter.png`.
3. Reza's debt: A records «پرداخت کردم» on his behalf → A confirms → balances update.
4. `psql` scan: no plaintext nicknames/descriptions (SC-004).

## Measured
(SC-001, SC-005)
