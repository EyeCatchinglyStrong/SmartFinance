# Quickstart & Validation: Accounts (009)

```bash
make mobile-test        # balance matrix, BIN/Luhn, M09 storage scan, archive migration, goldens
make mobile-e2e TEST=accounts
```
1. Seed 3 cards + cash → S07 matches the mockup; «پنهان‌سازی» masks S07/M08/S02.
2. M09: synthetic Melli number → bank detected, «معتبر ✓», save → DB has only bin6/last4/mask (SC-002 scan).
3. Cash «تنظیم موجودی» → adjustment row; balance equals the new value.
4. Archive a card with history → hidden from S07/M08, still in S04.

## Measured
(SC-001, SC-003, SC-004)
