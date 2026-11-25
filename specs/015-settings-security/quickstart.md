# Quickstart & Validation: Settings & Security (015)

```bash
make mobile-test        # settings controller matrix, goldens, persistence round-trips
make mobile-e2e TEST=settings
```
1. Open S14 via c15 → matches the re-approved `s14_settings_security.png`.
2. Set timeout 30 s → background 31 s → M04 lock.
3. Change PIN → old PIN rejected afterwards.
4. Toman ↔ Rial → S02 amounts change; auto-hide on → cold start masked.
5. Signed-in → logout → guest, ledger intact.
