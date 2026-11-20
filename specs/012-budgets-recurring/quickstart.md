# Quickstart & Validation: Budgets & Recurring (012)

```bash
make mobile-test        # spend matrix, bp rounding, alert idempotency property test, detector, migration, goldens
make mobile-e2e TEST=budget
```
1. Seed 4 budgets + a synthetic month → S10 matches `s10_budget_limits.png`; figures match the 20-case matrix.
2. Ingest a synthetic SMS that crosses 80% → one M05 card + one Android notification; replay → no duplicate.
3. «مشاهده بودجه» → S10 scrolled to the category.
4. Seed 4 monthly charges of one merchant → c10 suggests it; confirm → «ثابت ماهیانه».

## Measured
(SC-003, SC-004, SC-005)
