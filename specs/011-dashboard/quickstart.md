# Quickstart & Validation: Dashboard (011)

```bash
make mobile-test            # 20-case figures matrix, percentages, notifications rendering, goldens
make mobile-e2e TEST=dashboard
```
1. Seed (accounts, crypto fake prices, 3 months of txns, 3 reviews) → S02 numbers match `test/fixtures/dashboard_expected.json` (SC-001).
2. Toggle ریال/تومان and hide balances → all amounts update.
3. Inject an SMS via adb with S02 open → recent list and totals update within 1 s (SC-002).
4. Bell → M05 lists review/income/template items → badge clears → «پاک کردن همه».
5. Lock button with the lock on → M04; off → PIN setup.
