# Feature Specification: Ledger, Transaction Detail & Split, Manual Entry

**Feature Branch**: `008-ledger` (implementation on `sprint1/feat/app-ledger`)

**Created**: 2026-11-06

**Status**: Draft

**Input**: "Implement S04–S06 and their dependencies." In scope: S04 Ledger, M06 Advanced Filter, S05 Detail & Split, M07 Delete Confirm, M08 Account Picker, S06 Manual Entry. Decisions (2026-11-06): soft delete with 30-day recovery (M07 re-approval pending); natural-language search on S04 uses the 007 backend.

## Design Readiness *(required for user-facing work)*

- **Design mockup / assets**: S04 `s04_ledger_history.{html,png}`, M06 `m06_ledger_filter_modal`, S05 `s05_transaction_detail_split`, M07 `m07_delete_confirm_modal`, M08 `m08_account_picker_modal`, S06 `s06_manual_entry` (all in `docs/design-system/screens/`).
- **Receipt design-system elements used**: `LedgerRow`, `SectionHeader`, `JalaliDateText` day headers, `ReceiptChip`, `SearchField`, `ReceiptSheet`, `SegmentedToggle`, `AmountField`, `NumericKeypad` (amount), `LeaderRow`, `ReceiptProgressBar`, `ConfirmDialog`, `BankCardSlip` (compact), `ReceiptSnackbar`, `SkeletonRow`, `EmptySlip`, `JalaliDateTimeField` (004).
- **Design-system additions required**: (1) **S04 natural-language search** state: hint text, the interpreted-filter chip row with the Persian explanation, «جستجوی هوشمند» indicator, and the offline/plain-text fallback; (2) **Trash list** («سطل زباله») reachable from the S04 overflow, with restore and the days-left label. Mockup `c08_ledger_search_and_trash.{html,png}` needs approval.
- **Human designer approval**: S04, S05, S06, M06, M08 Approved (2026-10-31 / 2026-11-06). **M07 PENDING RE-APPROVAL** (copy changed in spec 003). c08 Pending.
- **Approver and date**: Mohammad Yavari; M07 and c08 pending.
- **Approval evidence**: `docs/design-system/SCREEN_CATALOG.md`.

## Context

The ledger is where users see and correct their money. All data is on the device (INV-3), written by ingestion (006), classified by 007, and edited here. This feature builds the transaction list with Jalali day groups, filters, and search (plain text locally, plus natural-language search that sends only the scrubbed query). It also builds the detail editor with personal/business tag, note, category, and account, the split editor whose rows must add up exactly to the total (INV-7 integer math), soft delete with undo and trash, the account picker, and manual entry for cash, offline purchases, and transfers between the user's own accounts.

## Clarifications

### Session 2026-11-06

- Q: How does search work? → A: Typing filters locally and instantly over merchant, note, category label, and amount digits. When the text looks like a sentence (≥ 3 words, or contains time/amount words), a «جستجوی هوشمند» action sends the scrubbed query to `POST /v1/search/interpret` (007) and applies the returned filter locally, showing the explanation as removable chips. Offline or on failure, plain local search is used. No ledger data is sent.
- Q: What does S06 «انتقال بین حساب» create? → A: Two transactions (debit on the source, credit on the destination) sharing a `transfer_group_id`, with `is_internal_transfer = 1`, so totals are unaffected.
- Q: Default period of the ledger? → A: All time, grouped by Jalali day, newest first, with «این ماه» as a one-tap chip (S04 shows «همه» selected).
- Q: Which totals does the S04 strip show («مجموع هزینه‌های منتخب»)? → A: The sum of debits in the current filtered set, excluding internal transfers and excluded rows, in the user's currency mode.
- Q: Can SMS-captured amounts be edited? → A: No. Amount, direction, and occurred time are read-only for `sms`/`notification` sources (the bank is the source of truth). Account, category, tag, note, and splits are editable. Manual entries are fully editable.
- Q: How is the trash reached and what does restore do? → A: From the S04 overflow menu («سطل زباله»). It lists soft-deleted rows with «X روز تا حذف دائمی». Restore returns the row and its splits. Rows are purged after 30 days (003 maintenance job).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Browse and filter the ledger (Priority: P1)

The user opens the Transactions tab and scrolls a fast list grouped by Jalali day («امروز - ۲۴ مهر», «دیروز»). Each row shows merchant, category badge, card last-4, time, amount with sign and color, and AI or transfer stamps. Quick chips switch period and type. M06 adds date ranges, direction, accounts, categories, and amount range. The strip shows the filtered spend total.

**Why this priority**: The core read path for all captured data; S04 is an approved Sprint 1 screen.

**Independent Test**: Seed 2,000 synthetic transactions across 3 months, 4 accounts, and all statuses. Scroll, apply each chip and M06 filter, and check counts and totals against SQL expectations.

**Acceptance Scenarios**:

1. **Given** transactions, **Then** S04 shows them newest first, grouped by Tehran-local Jalali day with group headers and per-day counts, matching the approved layout.
2. **Given** 2,000 rows, **Then** scrolling stays at 60 fps (no frame > 16 ms from list building) and the first page renders in < 300 ms.
3. **Given** chips «همه، این ماه، هزینه‌ها، واریزها، انتقال‌ها», **Then** the list and the total strip update immediately. Internal transfers appear under «انتقال‌ها» and never count in spend totals.
4. **Given** M06 with a Jalali preset or custom range (picker c01), direction, one or more accounts, categories (multi-select via M01 roots), and amount min/max in the current currency mode, **When** applied, **Then** the list filters accordingly, the button shows the matching count («اعمال فیلترها (۴۲ تراکنش)»), and «بازنشانی» clears all.
5. **Given** no matches, **Then** the approved empty-search state shows with a clear-filters action.
6. **Given** first load, **Then** skeleton rows show until data arrives.
7. **Given** the FAB «ثبت دستی هزینه یا واریز جدید», **Then** S06 opens.

---

### User Story 2 - Search with plain text or natural language (Priority: P2)

The user types «اسنپ» and sees matching rows instantly. They type «قهوه‌های ماه پیش بالای ۲۰۰ هزار تومان», tap «جستجوی هوشمند», and the list filters to café purchases last month above 2,000,000 Rials, with the interpretation shown as removable chips.

**Why this priority**: Rubric #59/#60 product surface; plain search alone is also useful.

**Independent Test**: Run the 007 search golden queries through the UI against seeded data and compare result sets. Repeat offline to see the fallback.

**Acceptance Scenarios**:

1. **Given** a typed term, **Then** local search matches merchant text, note, category labels (fa/en + synonyms), reference code, and amount digits, debounced 250 ms, normalized (ی/ي, ک/ك, ZWNJ, Persian/Latin digits).
2. **Given** a sentence-like query, **Then** a «جستجوی هوشمند» action appears. Tapping it sends only the scrubbed query, `locale`, `today_jalali`, and `taxonomy_version`.
3. **Given** the interpreted filter, **Then** it is applied locally (categories, merchant keys, direction, Jalali range, amount range, leftover text terms), and chips show `explanation_fa` pieces. Removing a chip relaxes that part.
4. **Given** offline, rate-limited, or a 503, **Then** the app falls back to local text search and shows a short notice, never an error dialog.
5. **Given** a query containing a card number or phone, **Then** it is scrubbed before sending (002/006 scrubber) and the match runs locally on the unscrubbed text.

---

### User Story 3 - View and edit a transaction, including splits (Priority: P1)

From a row, the user opens S05: merchant, amount, Jalali date and time, reference code, source badge, account (M08), category (M01), personal/business, and a note. They split the receipt into rows (category, personal/business, note, amount) and see the live «مانده تخصیص نیافته» until it is exactly zero, then save.

**Why this priority**: The main editing surface; splits are a scope requirement (§3.4) and the reason for `transaction_splits` in 003.

**Independent Test**: Open a seeded 480,000-Rial transaction, split it into 320,000 + 160,000 with different categories and tags, save, reopen, and check DB rows; try invalid splits.

**Acceptance Scenarios**:

1. **Given** S05 for an SMS transaction, **Then** amount, direction, and time are read-only; account, category, tag, note, and splits are editable; the source badge shows «پیامک محلی بانکی» (or notification/manual); provenance shows level + model/prompt + confidence.
2. **Given** «تفکیک اقلام» (or arriving from S03 split), **Then** split mode starts with two rows prefilled (the full amount in row 1). «افزودن ردیف تفکیک جدید» adds rows. Each row has category (M01), personal/business, note (≤ 128), and an amount field.
3. **Given** split rows, **Then** the remainder (parent − Σ rows) and the progress bar update on every keystroke using integer math. Save is enabled only when the remainder is exactly 0, every row > 0, and there are ≥ 2 rows. «۰ ریال (تطبیق کامل)» shows when balanced.
4. **Given** save, **Then** changes are written in one DB transaction (003 `SplitRepository.replaceSplits` + `TransactionRepository.update`), the category change follows the 007 correction rules (L0 rule, relabel), and the list updates.
5. **Given** «حذف همه ردیف‌ها», **Then** the transaction returns to single-category mode.
6. **Given** an internal-transfer row, **Then** S05 shows the paired transaction and offers «این انتقال داخلی نیست» (unlink via 006 `unlinkTransfer`).
7. **Given** unsaved changes and back, **Then** a discard confirmation appears.

---

### User Story 4 - Delete with undo and trash (Priority: P2)

The user deletes a transaction from S05 via M07, sees a snackbar with «بازگردانی», and can later restore it from the trash within 30 days.

**Why this priority**: Prevents data loss. Blocked on M07 re-approval and c08.

**Independent Test**: Delete, undo; delete, open trash, restore; advance the clock 31 days, then check the purge.

**Acceptance Scenarios**:

1. **Given** M07 (re-approved copy), **When** confirmed, **Then** the transaction and its splits are soft-deleted, excluded from all lists and totals, and a 5 s undo snackbar shows.
2. **Given** the trash list, **Then** deleted rows show with days left; restore returns them unchanged.
3. **Given** 30 days, **Then** the 003 maintenance job hard-deletes them.
4. **Given** a deleted half of an internal transfer, **Then** the pair is unlinked and the other half becomes a normal transfer.

---

### User Story 5 - Manual entry (Priority: P1)

The user records a cash purchase on S06: types the amount on the receipt keypad (with «۰۰۰»), picks direction (expense, income, transfer between accounts), account (M08, cash wallet included), category grid or M01, Jalali date/time (default now), and an optional note, then saves.

**Why this priority**: The only data path in manual mode (no permissions) and for cash; S06 is approved.

**Independent Test**: Create an expense, an income, and an inter-account transfer offline; verify rows, totals, and the transfer pair.

**Acceptance Scenarios**:

1. **Given** S06, **Then** the amount shows in Rials with the Toman equivalent line («معادل: ۲۵,۰۰۰ تومان»), built from integer input only.
2. **Given** amount 0 or empty, no account, or no category (expense/income), **Then** save is disabled with the approved validation messages.
3. **Given** expense or income, **Then** one `manual` transaction is created (`status = confirmed`, `class_level = manual`, fingerprint from 003), and the account's computed balance changes accordingly.
4. **Given** transfer, **Then** source and destination accounts are required and must differ; two linked rows are created (US clarification).
5. **Given** the category grid (6 quick categories as in S06 + «سایر موارد» opening M01), **Then** the selection highlights as approved.
6. **Given** a date in the future, **Then** it is rejected; dates up to 1 year back are allowed.

---

### User Story 6 - Pick an account (M08) (Priority: P1)

From S05 or S06, the user opens M08, sees their cards (bank, masked number, alias, current balance) and cash wallets, selects one, or jumps to add a card (M09, feature 009).

**Acceptance Scenarios**:

1. **Given** M08, **Then** accounts show as approved, grouped cards then cash wallets, with the current selection marked; balances follow the currency mode and the «پنهان‌سازی» setting.
2. **Given** «افزودن کارت بانکی یا حساب جدید», **Then** route `accountEdit` (`new`) opens (009), and on return the new account is selectable.
3. **Given** confirm, **Then** the picker returns the account ID; cancel returns null.

### Edge Cases

- A split where the parent amount is odd and the user wants equal halves: an «تقسیم مساوی» action uses 001 `Money.Allocate` (largest remainder, ties to earlier rows).
- Very large amounts (≥ 10^12 Rials) in the keypad: input stops at 15 digits; no overflow.
- Editing the category of a split parent: disabled while splits exist (the category lives on rows).
- A transaction updated in the background by 007 while open in S05: the editor shows a non-blocking "updated" notice and keeps the user's unsaved edits.
- Deleting an account (009) with transactions: blocked there; not this feature's concern beyond showing «حساب حذف‌شده» if encountered.
- Search for amounts typed with separators or in Toman: «۲۸۴ هزار» matches 2,840,000 Rials when Toman mode is on.
- Day groups across Nowruz / year boundaries use the 004 Jalali formatter.

## Requirements *(mandatory)*

### Functional Requirements

**S04 ledger**

- **FR-001**: S04 MUST implement the approved layout: header with total count, quick chips, filtered-spend strip, day-grouped `LedgerRow` list, FAB, bottom nav (tab 1).
- **FR-002**: The ledger query MUST be a single reactive drift query with paging (keyset on `occurred_at, id`, page 100), using the 003 indexes; filtering, grouping, and totals run in SQL, not in Dart loops over all rows.
- **FR-003**: Totals MUST exclude `deleted_at`, `is_internal_transfer`, and `is_excluded` rows and expand splits by category when a category filter is active (a split row counts only its own amount).
- **FR-004**: M06 MUST support presets (امروز، ۷ روز گذشته، این ماه، ماه قبل، ۳ ماه اخیر، انتخاب بازه with c01 picker), direction, accounts (multi), categories (multi, by root or leaf), and amount range (in current currency mode, converted to Rials), with a live match count.
- **FR-005**: Filter state MUST persist while the app runs (not across restarts) and be shareable by route query parameters for deep links.

**Search**

- **FR-010**: Local search MUST cover merchant text, note, category labels and synonyms, reference code, and amount digits, normalized, debounced 250 ms.
- **FR-011**: NL search MUST call `POST /v1/search/interpret` through the 005 API client with the scrubbed query (006 scrubber) only, apply the returned `LedgerFilter` locally, and show explanation chips. Failure falls back silently to local search with a notice.
- **FR-012**: The app MUST NOT send any ledger field (amounts, merchants, accounts) with a search request.

**S05 detail & split**

- **FR-020**: S05 MUST implement the approved layout with read-only bank fields for captured transactions and editable account, category, personal/business, note.
- **FR-021**: The split editor MUST enforce Σ rows = parent, each row > 0, ≥ 2 rows, using `int` arithmetic only; the remainder and progress update per keystroke; save only when balanced; «تقسیم مساوی» uses largest-remainder allocation.
- **FR-022**: Saves MUST go through 003 repositories in one transaction and apply 007 correction rules for category changes.
- **FR-023**: S05 MUST show transfer pairs and allow unlinking via 006 `unlinkTransfer`.

**M07 delete & trash**

- **FR-030**: Delete MUST soft-delete the transaction and its splits, unlink a transfer pair, show undo for 5 s, and list deleted rows in a trash view with days left and restore (after M07 re-approval and c08 approval).

**S06 manual entry**

- **FR-040**: S06 MUST implement the approved keypad entry with `AmountField` (int Rials), Toman equivalent, direction toggle, account (M08), category grid + M01, Jalali date-time (default now, no future, ≤ 1 year back), note.
- **FR-041**: Expense/income create one `manual` transaction; transfer creates a linked pair. Both use 003 `TransactionRepository.insertManual` with fingerprints.

**M08 account picker**

- **FR-050**: M08 MUST list accounts per the approved layout, respect currency mode and hide-balances, return the selected ID, and link to M09 (009) for adding.

**Shared**

- **FR-060**: A `computedBalance(accountId)` provider MUST compute `initial_balance_minor + Σ credits − Σ debits` since creation (excluding deleted), and expose `reported_balance_minor` separately, for M08, S07 (009), and S02 (011).
- **FR-061**: All screens MUST be built only from 004 kit widgets (token guard clean), with goldens per state at 420 px.

### Key Entities

Device tables from 003: `transactions`, `transaction_splits`, `accounts`, `taxonomy_categories`, `user_categories`. No new tables. In-memory: `LedgerFilter` (same shape as the 007 proto filter), undo action, editor draft.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: With 2,000 transactions, S04 first page < 300 ms and scrolling 60 fps on a mid-range device profile.
- **SC-002**: Filter and total results match reference SQL in 100% of a 40-case filter test matrix.
- **SC-003**: Split saves are rejected 100% of the time when unbalanced; 0 floating-point operations on money in this feature (static check).
- **SC-004**: A user records a cash expense on S06 in under 15 seconds (usability test, 3 teammates).
- **SC-005**: NL search returns the expected rows for ≥ 85% of the 007 golden queries on seeded data; offline fallback works in 100% of cases.
- **SC-006**: 0 ledger fields appear in any network request during the search test (traffic capture).

## Assumptions

- 003 repositories, 004 kit/routes, 005 API client, 006 scrubber/unlink, and 007 picker/corrections/search API exist.
- Trash is device-only; sync is out of Sprint 1.
- Export (CSV/PDF) belongs to S13, out of Sprint 1.
