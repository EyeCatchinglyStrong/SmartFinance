# Feature Specification: Accounts & Cards Manager

**Feature Branch**: `009-accounts` (implementation on `sprint1/feat/app-accounts`)

**Created**: 2026-11-06

**Status**: Draft

**Input**: "Implement S07 and its dependencies." In scope: S07 Accounts & Cards, M09 Add & Edit Card. Decisions (2026-11-06): cards store only bank, BIN-6, last-4, alias, color — no holder name and no full card number (M09 edited, re-approval pending).

## Design Readiness *(required for user-facing work)*

- **Design mockup / assets**: S07 `docs/design-system/screens/s07_accounts_cards.{html,png}`; M09 `m09_add_card_modal.{html,png}`.
- **Receipt design-system elements used**: `BankCardSlip`, `SectionHeader`, `AmountText`, `LeaderRow`, `ReceiptStamp` («حساب اصلی», «فعال»), `ReceiptSheet`, `ReceiptTextField`, `AmountField`, `ReceiptButton`, `EmptySlip` (c03 cards variant).
- **Design-system additions required**: None (cash «تنظیم موجودی» reuses the M09 sheet layout with only the balance field; confirmed against S07 copy). If the designer prefers a dedicated layout, a `[design]` task is added.
- **Human designer approval**: S07 Approved (2026-10-31). **M09 PENDING RE-APPROVAL** (holder name removed).
- **Approver and date**: Mohammad Yavari.
- **Approval evidence**: `docs/design-system/SCREEN_CATALOG.md`.

## Context

Cards are discovered automatically from SMS (006) but arrive with only a bank and last-4. Users need to see all their cards and cash wallets with balances, give them names and colors, set a starting balance so computed balances make sense, add cards that haven't sent an SMS yet, and jump to a card's transactions. Everything is on the device.

## Clarifications

### Session 2026-11-06

- Q: Which balance does S07 show? → A: «آخرین مانده اعلامی» = the last balance printed by the bank SMS when available (with its time); otherwise the computed balance from 008 (initial + credits − debits). The total «مجموع مانده تخمینی بانک‌ها» sums those per-card figures for cards only (cash wallets are listed separately).
- Q: What does «تنظیم موجودی» on a cash wallet do? → A: It records a manual `other` transaction (credit or debit) for the difference with note «تنظیم موجودی», so the history stays explainable, instead of rewriting the initial balance.
- Q: How is the bank detected on M09? → A: From the first 6 digits (BIN) using the active template bundle's `banks[].bins`, validated with Luhn on the full 16 digits in memory only. Then only `bin6` + `last4` are kept.
- Q: Can an account with transactions be deleted? → A: No. It can be archived (hidden from pickers and S07's main list, still shown in history). Accounts without transactions can be soft-deleted.
- Q: What if a manually added card later appears in SMS? → A: Discovery matches by (bank, kind, last4) and links to the existing account, keeping the user's alias and color.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - See all my cards and wallets (Priority: P1)

The user opens S07 and sees their discovered and manual bank cards as receipt-style card slips (bank monogram, alias, masked number, last reported balance and its time, primary stamp), the estimated total, and their cash wallets.

**Independent Test**: Seed 3 cards (one primary) + 1 cash wallet with SMS-reported balances and manual history; compare S07 against the mockup and the balance rules.

**Acceptance Scenarios**:

1. **Given** accounts, **Then** S07 shows the header count («۳ کارت • ۱ کیف پول»), total estimated bank balance, the «کارت‌های بانکی شناسایی‌شده» section with card slips, and the «کیف پول‌های نقدی و آفلاین» section, matching the approved layout.
2. **Given** a card with an SMS-reported balance, **Then** it shows «آخرین مانده اعلامی» and «آخرین پیامک: امروز ۱۰:۱۵». Without one, it shows the computed balance labeled as estimated.
3. **Given** «پنهان‌سازی», **Then** all amounts on S07, M08, and S02 are masked (`••••••`) until toggled back, and the setting persists.
4. **Given** «گردش کارت», **Then** S04 opens filtered to that account.
5. **Given** no accounts, **Then** the c03 cards empty state shows with «افزودن کارت بانکی یا کیف پول دستی جدید».

---

### User Story 2 - Add or edit a card (M09) (Priority: P1)

The user adds a card by typing its 16 digits. The bank is detected and shown live on a preview slip; they set a nickname, starting balance, and color, and save. Editing an existing card changes alias, color, starting balance, and primary flag.

**Independent Test**: Add a Melli card with a valid synthetic Luhn number; check DB columns (no full number anywhere, including logs and crash breadcrumbs). Try an invalid number and an unknown BIN.

**Acceptance Scenarios**:

1. **Given** 16 digits (Persian or Latin, any separators), **Then** the preview shows grouped digits, the bank detected from BIN (e.g. «بانک ملی (پیش‌شماره ۶۰۳۷)»), and «معتبر ✓» when Luhn passes.
2. **Given** a Luhn failure, **Then** an inline error shows and save is disabled. **Given** an unknown BIN, **Then** the user picks the bank from a list.
3. **Given** save, **Then** only `bank_id`, `bin6`, `last4`, `masked_number`, `alias`, `color_token`, `initial_balance_minor` are stored; the full number exists only in the text field's memory and is cleared on close.
4. **Given** an existing (bank, card, last4), **Then** save updates that account instead of creating a duplicate.
5. **Given** edit mode on a discovered card, **Then** the number field is read-only (masked), and alias, color, starting balance, and primary can change.
6. **Given** primary is set on another card, **Then** the previous primary is cleared (single primary).

---

### User Story 3 - Cash wallets (Priority: P2)

The user creates a cash wallet, sets its balance, and adjusts it later with «تنظیم موجودی».

**Acceptance Scenarios**:

1. **Given** «افزودن … کیف پول دستی», **Then** a cash wallet (kind `cash`) is created with alias and initial balance.
2. **Given** «تنظیم موجودی» with a new value, **Then** an adjustment transaction for the difference is created (US clarification), and the shown balance equals the new value.

---

### User Story 4 - Archive or delete (Priority: P3)

**Acceptance Scenarios**:

1. **Given** an account with transactions, **Then** only «بایگانی» is offered; archived accounts leave S07's main list (shown under a collapsed «بایگانی‌شده» section) and pickers, but history still shows them.
2. **Given** an account without transactions, **Then** delete soft-deletes it.

### Edge Cases

- Duplicate last-4 at the same bank: treated as one account (006 edge case); the user can rename it. Splitting it is out of Sprint 1.
- A pasted number with spaces, dashes, or Persian digits: normalized before Luhn.
- The clipboard is not read automatically; paste happens only on user action.
- Starting balance negative (overdraft/credit): allowed for `deposit`, not for `cash`.
- Text scale 1.3×: card slips grow vertically, and the masked number never wraps mid-group.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: S07 MUST implement the approved layout using `BankCardSlip`, with sections for cards and cash wallets, the total, the hide toggle, and actions (edit name → M09, گردش کارت → `ledger?account=`).
- **FR-002**: Balances MUST follow the clarification rule using 008 `computedBalanceProvider` and `accounts.reported_balance_*`, with integer math only.
- **FR-003**: `app_settings.hide_balances` MUST mask amounts in S07, M08, and S02 via one provider used by `AmountText`.
- **FR-010**: M09 MUST normalize digits, validate Luhn, detect the bank by BIN from the active bundle (`banks[].bins`), show the live preview, and store only the allowed columns (FR-026 of 003). The full number MUST NOT be persisted, logged, sent, or put in crash reports.
- **FR-011**: M09 MUST support create and edit, including the 5 color tokens shown in the mockup, starting balance via `AmountField`, primary toggle, and the bank picker fallback for unknown BINs.
- **FR-012**: Create MUST upsert by (bank, kind, last4) through 003 `AccountRepository`.
- **FR-020**: Cash wallets MUST support create and «تنظیم موجودی» (adjustment transaction).
- **FR-030**: Accounts with transactions MUST be archivable (`app_settings`-independent column: add `archived_at` to `accounts`, documented in the data model); accounts without transactions MUST be soft-deletable.
- **FR-040**: All screens MUST use 004 kit widgets with goldens at 420 px for every state.

### Key Entities

Device `accounts` (003) plus a new nullable `archived_at` column (data-model amendment), `transactions` for adjustments, `template_bundles` for BIN data.

## Success Criteria *(mandatory)*

- **SC-001**: Adding a card from S07 takes under 30 seconds (usability test, 3 teammates).
- **SC-002**: 0 occurrences of a full card number in the DB, logs, or crash reports after the M09 test suite (scan with the synthetic numbers used).
- **SC-003**: Balance figures on S07 match the reference computation in 100% of a 15-case test matrix.
- **SC-004**: BIN detection is correct for 100% of the BINs listed in the bundle for the 6 MVP banks.

## Assumptions

- 003 repositories, 004 kit, 006 bundle with `banks[].bins`, 008 balance provider and ledger route filter exist.
- M09 implementation waits for re-approval; S07 can ship first with edit disabled.
