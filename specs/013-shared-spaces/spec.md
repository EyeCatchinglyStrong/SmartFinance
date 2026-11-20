# Feature Specification: Shared Spaces & Bill Splitting

**Feature Branch**: `013-shared-spaces` (implementation: `sprint4/feat/core-spaces` [back], `sprint4/feat/app-spaces` [front])

**Created**: 2026-11-15

**Status**: Draft

**Input**: Scope `docs/features-and-scope.md` §3.7 Module 7 and §5.3 (`spaces`, `space_members`, `space_expenses`, `settlements`); screens S11, S12. Architecture §20: shared transactions are explicit server-side aggregates, opt-in per transaction. Roadmap §7: Sprint 4.

## Design Readiness *(required for user-facing work)*

- **Design mockup / assets**: S11 `docs/design-system/screens/s11_shared_spaces.{html,png}`; S12 `s12_space_detail_splitter.{html,png}`.
- **Receipt design-system elements used**: `ReceiptSlip`, `SectionHeader`, `AmountText` (signed, credit/debit ink), `LeaderRow`, `ReceiptStamp` («آماده تسویه», «طلبکارید», «بدهکارید»), `ReceiptButton`, `ReceiptSheet`, `ReceiptTextField`, `AmountField`, `EmptySlip`, c04 error/snackbar.
- **Design-system additions required**: (1) **c12 Create / join space sheet** («ایجاد فضای دانگ جدید», «ورود با کد دعوت»). (2) **c13 Add shared expense sheet** (payer, amount, description, split mode equal / exact / percent, per-member rows) plus the «اشتراک در فضا» entry on S05. (3) **c14 Space settings sheet** («تنظیمات گروه»: rename, invite code + share/rotate, members, add placeholder member, leave/delete). (4) **c15 App menu sheet** opened from the S02 top bar, giving access to S11, S13, S14 (no approved mockup links these screens). (5) S11 empty state. Each needs an HTML+PNG mockup and human approval.
- **Human designer approval**: S11, S12 Approved (2026-10-31). c12–c15, S11-empty: **PENDING**.
- **Approver and date**: Mohammad Yavari.
- **Approval evidence**: `docs/design-system/SCREEN_CATALOG.md`.

## Context

Friends on a trip or flatmates share costs. Each person records what they paid; the app keeps a running balance per member and proposes the fewest transfers to settle up. Unlike the rest of the app, this is collaborative and needs the server: a shared expense lives in `core`, not on one phone. Only what the user explicitly shares goes to the server.

## Clarifications

### Session 2026-11-15

- Q: Who can use spaces? → A: Signed-in users only (005 phone OTP). Guests see S11 with a sign-in prompt.
- Q: Must every member have the app? → A: No. The owner can add **placeholder members** by nickname (e.g. «رضا»). A placeholder can later be claimed by a real user joining with the invite code and choosing «من رضا هستم». No phone numbers are stored for members (the §5.3 `phone_number` column is dropped).
- Q: Are member names and descriptions "person names" under INV-2? → A: INV-2 covers names extracted from bank SMS. Member nicknames and expense descriptions are typed by users on purpose to be shown to the group. They are still treated as identifying text: envelope-encrypted with a per-space DEK (ADR-0008 pattern) and never logged. The «اشتراک در فضا» flow pre-fills the description from the scrubbed merchant name, never from raw SMS, and the user can edit it before sending.
- Q: How does a ledger transaction get into a space? → A: From S05 «اشتراک در فضا»: the user picks a space; amount, date, and the editable description are sent. The local transaction keeps a `space_expense_id` link. Nothing else from the ledger is sent.
- Q: Which split modes? → A: Equal, exact amounts, and percentages (basis points). All allocations are integer Rials using largest remainder (the 001 `money:allocate` rule), so parts always sum to the total.
- Q: How is "minimum number of settlements" computed? → A: Greedy: repeatedly match the largest creditor with the largest debtor. It needs at most n−1 transfers and is optimal for the common case; exact minimum is NP-hard and not worth it for ≤ 20 members. The plan is recomputed from balances; it is not stored.
- Q: How is a settlement recorded? → A: Either side records «پرداخت کردم» / the creditor taps «تأیید وصول». A settlement is `pending` until the receiver confirms; only confirmed settlements change balances.
- Q: Does it work offline? → A: Reads come from a local cache of the last fetched state (marked with its time). Writes need the network; offline writes show the c04 error with retry. No offline write queue in MVP.
- Q: Limits? → A: ≤ 20 members per space, ≤ 20 spaces per user, ≤ 2,000 expenses per space. Invite codes are 8 Crockford-base32 characters, valid 7 days, rotatable; join attempts are rate-limited.
- Q: What does "send summary" do? → A: Builds a plain-text summary and a PNG of the settlement slip on the device and opens the Android share sheet. Nothing extra is uploaded.
- Q: Leaving and deleting? → A: A member can leave only with a zero balance. The owner can delete a space when all balances are zero; the owner can transfer ownership. Deleting an expense is allowed for its creator or the owner and is soft (audited).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Create a space and invite people (Priority: P1)

**Independent Test**: Two signed-in test users on two emulators against a local stack: A creates «سفر شمال», shares the code, B joins; both see the member list.

**Acceptance Scenarios**:

1. **Given** a signed-in user, **When** they create a space with a name, **Then** they become `owner`, an invite code is generated, and S11 lists the space.
2. **Given** a valid code, **When** another user joins with a nickname (or claims a placeholder), **Then** they appear as `member` for everyone on next refresh.
3. **Given** an expired, rotated, or wrong code, **Then** join fails with a clear message; > 10 failed attempts per hour per device returns 429.
4. **Given** a guest, **Then** S11 shows a sign-in prompt leading to S16.

---

### User Story 2 - Record shared expenses (Priority: P1)

**Acceptance Scenarios**:

1. **Given** S12, **When** a member adds «ویلا و اقامتگاه رامسر (۲ شب)» 6,000,000 Rials paid by themselves, split equally among 4, **Then** each share is 1,500,000 and the row shows «پرداخت‌شده توسط: شما (تقسیم مساوی بین ۴ نفر)».
2. **Given** an exact split whose parts don't sum to the total, **Then** save is disabled with the difference shown.
3. **Given** a percent split, **Then** parts use largest remainder and sum exactly to the total.
4. **Given** S05 «اشتراک در فضا» on a ledger transaction, **Then** the expense is created with the edited description and the local transaction shows a link to the space.
5. **Given** a retry after a network timeout, **Then** the expense is not duplicated (`Idempotency-Key`).

---

### User Story 3 - See balances and settle up (Priority: P1)

**Acceptance Scenarios**:

1. **Given** expenses, **Then** S12 shows «وضعیت شما در این گروه» (signed balance), «مجموع مخارج گروه», «سهم هر نفر» (equal-split view), and «طرح تسویه پیشنهادی (بهینه‌شده با N تراکنش)» rows like «رضا ➔ شما ۱,۲۰۰,۰۰۰ ریال».
2. **Given** the debtor taps «پرداخت کردم», **Then** a `pending` settlement appears; **When** the creditor taps «تأیید وصول», **Then** it becomes `confirmed` and balances update.
3. **Given** S11, **Then** «مجموع وضعیت بستانکاری شما» sums the user's balances across spaces, and each space card shows its own signed balance.
4. **Given** «ارسال رسید و خلاصه تسویه…», **Then** the share sheet opens with text + PNG.

---

### User Story 4 - Manage the space (Priority: P2)

**Acceptance Scenarios**:

1. **Given** the owner, **Then** c14 allows rename, rotate code, add/remove placeholder members (zero balance only), transfer ownership, delete space (all zero).
2. **Given** a non-owner, **Then** only «خروج از گروه» (zero balance only) is offered.
3. **Given** a member who is not in the space calling its API, **Then** 404 (no existence leak); a member calling an owner-only action gets 403.

### Edge Cases

- A member deletes their account (017): their member row becomes «عضو حذف‌شده», nickname ciphertext is destroyed with the user's data, balances stay so others can settle.
- Two members confirm the same settlement concurrently: idempotent; one row.
- An expense paid by a placeholder member: allowed (recorded by someone else on their behalf).
- 1 Rial total split among 3: largest remainder gives (1, 0, 0) deterministically by member order.
- Currency: IRR only in MVP; the API rejects other codes with 422.
- S12 with 2,000 expenses: list is cursor-paginated (50 per page).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: `core-api` MUST expose the spaces endpoints sealed in `openapi.yaml` (tag `spaces`), all requiring a `user` token.
- **FR-002**: Authorization MUST check membership on every space route (non-member → 404) and role for owner actions (→ 403), with integration tests for 200/400/401/403/404/409/422/429.
- **FR-003**: Member nicknames, space names, and expense descriptions MUST be envelope-encrypted with a per-space DEK wrapped by the KEK (ADR-0008) and MUST NOT appear in logs, Sentry, or audit `meta`.
- **FR-010**: Expense creation MUST write the expense and its shares in one transaction (UoW), validate that shares sum to the total, and honour `Idempotency-Key` (24 h).
- **FR-011**: Allocation for equal and percent splits MUST use the largest-remainder rule shared with `kernel/money`, with Go and Dart implementations tested against the same vectors (`testdata/split-allocation-vectors.json`).
- **FR-020**: Balances MUST be computed server-side from expenses, shares, and confirmed settlements; the settlement plan MUST use the greedy algorithm and be returned by `GET /v1/spaces/{id}/settlement-plan`.
- **FR-021**: Settlements MUST follow `pending → confirmed | cancelled`; only the receiver confirms.
- **FR-030**: Invite codes MUST be 8 Crockford-base32 chars from a CSPRNG, stored as HMAC, valid 7 days, rotatable; join MUST be rate-limited (10 failures/h/device).
- **FR-040**: The app MUST implement S11 and S12 per the approved mockups and c12–c14 after approval, caching the last fetched state per space in drift (`space_cache`) for offline reading with a «آخرین بروزرسانی» time.
- **FR-041**: S05 MUST offer «اشتراک در فضا» (after c13 approval) and store `transactions.space_expense_id`.
- **FR-042**: Share summary MUST be generated on the device (text + PNG) and passed to the Android share sheet.
- **FR-050**: Audit entries MUST be written for space created/deleted, member joined/left/removed, ownership transferred, expense deleted, settlement confirmed (IDs only).
- **FR-051**: A user-deletion handler MUST be registered with the 017 deletion registry to tombstone the user's memberships.

### Key Entities

- **spaces**, **space_members**, **space_expenses**, **space_expense_shares**, **space_settlements** (server `core`); **space_cache** (device). See [data-model.md](data-model.md).

## Success Criteria *(mandatory)*

- **SC-001**: Two users can create, join, add 4 expenses, and settle in under 3 minutes (usability run on two emulators).
- **SC-002**: Shares sum exactly to totals in 100% of 1,000 property-test cases (Go and Dart agree on every vector).
- **SC-003**: The greedy plan has ≤ n−1 transfers and zeroes all balances in 100% of 1,000 random cases.
- **SC-004**: 0 plaintext nicknames/descriptions in Postgres columns, logs, or Sentry events after the integration suite (scan).
- **SC-005**: `GET /v1/spaces/{id}` p95 < 150 ms with 2,000 expenses at 50 VUs (measured in 020).

## Assumptions

- 005 auth, roles, rate limiter, and Idempotency middleware exist; 008 S05 detail exists; 017 provides the deletion registry (if 017 is late, FR-051 lands with it).
- Shared spaces don't require sync (016); they are independent server aggregates.
