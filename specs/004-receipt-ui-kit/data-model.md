# Data Model: Receipt UI Kit (004)

No persistent data of its own. It reads:

| Entity | Source | Use |
|---|---|---|
| `CurrencyMode` (`rial`, `toman`) | `app_settings.currency_display` via 003 `SettingsRepository` → Riverpod `currencyModeProvider` | every `AmountText` / `AmountField` |
| Taxonomy category (id, label, icon, color token) | 003 `CategoryRepository.taxonomy()` → `taxonomyProvider` (cached) | `CategoryBadge`, M01 |
| Account summary | 003 `AccountRepository` (passed in by feature screens) | `BankCardSlip` |

Value types introduced (pure Dart, `lib/core/format/`): `CurrencyMode`, `MoneySign`, `JalaliDate {year, month, day, weekday}`, `Fraction {int num, int den}` for progress bars (no double ratios in widget APIs).
