# Quickstart & Validation: Cloud Sync (016)

```bash
make core-test core-test-integration   # LWW vectors, upsert stale/applied, rollup deltas, encryption scan, authz
make mobile-test                        # change tracker, mapper allow-list, engine resume/backoff
make mobile-e2e TEST=sync               # two emulators against `make dev-up`
```
1. Emulator A: sign in → enable sync (c20) → 300 synthetic txns pushed; S14 shows last success.
2. `psql`: replica rows present; no synthetic merchant/note markers in plaintext (SC-002).
3. Emulator B: sign in → c21 restore → S04 matches A (SC-001).
4. Kill network mid-push of 20k → reconnect → completes, no duplicates (SC-004).
5. c22 «توقف و حذف نسخه ابری» → `GET /v1/sync/status` has_replica false.

## Measured
(SC-005 in 020)
