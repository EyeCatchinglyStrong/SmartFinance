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

### Ledger and Accounts delivery

- The Windows Flutter tests exercised the 15-case balance projection, reported-balance timestamp precedence, M09 card edits, cash adjustments, archive and soft-delete actions, and the S07-to-S04 route with a real synthetic Drift database.
- The synthetic PAN scan checked stored rows, SQLite file bytes, captured logs, and the crash sink. It found zero full-card matches.
- M08 and M09 Calm v2 goldens cover normal and 1.3× text scale. The automated test fixtures use the approved local Calm v2 references.
- The three-person manual card-entry timing and full Accounts Patrol flow remain pending.
- Galaxy A53 profile Patrol on the isolated `ir.smartfinance.smartfinance.ledgerbench` package reached M09 but did not observe the synthetic card on S07 after Save. The add-card-to-picker-to-filtered-Ledger flow remains unverified.
- A further attempt after hiding the keyboard stalled in the device test and was stopped. No three-person timing was recorded.

### Prior Receipt kit verification

(SC-001, SC-003, SC-004 — runtime checks remain pending `009/T002`, `009/T004`, `009/T011`.)

- **Task**: `009/T012` on branch `sprint1/feat/aria-sprint1-receipt` (checkbox remains `[ ]` in `specs/009-accounts/tasks.md` until unavailable `S07`/`M08`/`M09` states land).
- **Toolchain**: `Flutter 3.50.2` / `Dart 3.14.2` (`E:\flutter\bin\flutter.bat`).
- **Verified Commands**:
  - `E:\flutter\bin\flutter.bat test --tags golden test/features/dashboard test/features/accounts` → **passed** (`+15: All tests passed!`, including all `5` `accounts_golden_test.dart` assertions).
  - `E:\flutter\bin\flutter.bat test test/features/dashboard test/features/accounts` → **passed** (`+102: All tests passed!`).
  - `E:\flutter\bin\flutter.bat analyze` → **passed** (`No issues found!`, `2.7s`).
  - `D:\Git\bin\bash.exe scripts/check-design-tokens.sh` → **passed** (exit `0`, `design token guard: no violations outside apps/mobile/lib/core/theme/`).
- **FR-040 Golden Matrix (`420` logical px)**:
  - `S07 two-card receipt (legacy 420×890, DPR 1.0)`: **captured & passing** (`apps/mobile/test/features/accounts/goldens/accounts_two_cards.png`, kept intact).
  - `S07 populated (420×844, DPR 2.0, 1.0× & 1.3×)`: **captured & passing** (`apps/mobile/test/features/accounts/goldens/ci/accounts_populated_scale_{1_0,1_3}.png`; isolated in an Alchemist `group` so `goldenTest`'s `FontLoader` setup does not alter the legacy non-Alchemist golden test).
  - `S07 empty (420×844, DPR 2.0, 1.0× & 1.3×)`: **captured & passing** (`apps/mobile/test/features/accounts/goldens/ci/accounts_empty_scale_{1_0,1_3}.png`; `S07AccountSnapshot(accounts: [])` rendering `_MessageSlip` `'هنوز کارتی ثبت نشده است'` and `—` subtotal without zeroing until `009/T005` upgrades to `c03 EmptySlip.cards`).
  - **Unavailable FR-040 states (mapped to producer tasks)**:
    - `S07 hidden balances` → `009/T003`, `009/T005`.
    - `S07 c03 EmptySlip.cards upgrade` → `009/T005`.
    - `S07 archived collapsed section` (plus cash wallets section and card edit/ledger actions) → `009/T001`, `009/T005`, `009/T010`.
    - `M08 account picker modal` → `008`.
    - `M09 add/edit card & cash adjust modal` → `009/T007`, `009/T009` (blocked on M09 re-approval).
  - **Visual inspection vs [`docs/design-system/screens/s07_accounts_cards.png`](../../docs/design-system/screens/s07_accounts_cards.png)**: Matches the RTL header, yellow bank-subtotal card, `BankCardSlip` cards with bank monograms (`ملت`/`بلو`), LTR-isolated masked PAN (`•••• ۴۵۶۷`/`•••• ۸۸۱۲`), primary `★ حساب اصلی` indicator, relative SMS timestamp, and bottom `ReceiptButton` (`افزودن کارت بانکی جدید`) above `ReceiptTapeNav` at both `1.0×` and `1.3×` with zero overflow.
- **`390×844` Interaction Check (`1.0×` & `1.3×`)**:
  - `apps/mobile/test/features/accounts/accounts_page_test.dart`: verified S02 → S07 → Back (`1.0×`), `1.3×` readability (`MediaQuery.textScalerOf == 1.3`, `accounts-add-card` height ≥ `48dp`), and `S07 interactions work at 390x844 for 1.0x and 1.3x scales` (S02 → `dashboard-accounts` → S07 → `accounts-add-card` → `ProUpgradeSheet` `c09` → dismiss via `'ادامه با نسخه رایگان'` → `accounts-back` → `/dashboard`) with zero exceptions.
- **Shared Receipt Kit Audit (`AccountsPage`)**:
  - **Shared kit widgets in use**: `BankCardSlip`, `AmountText` (`_BankSubtotal` `AmountSize.l` and `BankCardSlip` `AmountSize.m`), `ReceiptButton` (`ReceiptButtonSize.bar` bottom CTA), `ProUpgradeSheet` (`c09` sheet built on `ReceiptSheet`/`ReceiptButton`), and `toPersianDigits`.
  - **Pre-existing custom pieces (mapped to owning tasks)**:
    - `_AccountsHeader` (`Container`, `IconButton` arrow, bordered card-count box) → `ReceiptTopBar`, `ReceiptIconButton`, `CountBadge` (`009/T005`, `004/T018`).
    - `_BankSubtotal` custom `Container` missing the `پنهان‌سازی` hide-balances toggle → (`009/T003`, `009/T005`).
    - `_MessageSlip` custom bordered box for loading/unavailable/empty → `SkeletonSlip` (`c02`), `InlineErrorBanner`, `EmptySlip.cards` (`c03`) (`009/T005`).
    - `_showAddUnavailable` raw `ScaffoldMessenger.showSnackBar` (`SnackBar`) → `ReceiptSnackbar` (`c04`) (`009/T005`, `009/T007`).
