# SmartFinance Design Screen Catalog & Approval Register

This document tracks the official design status and human designer approvals for all 16 mobile screens, 10 interactive modals/sheets, and the web admin portal, following the **Receipt Design System** (`Ink Receipt System`) in Google Stitch (`projects/5923017220977550729`).

## Core Invariants Enforced in All Designs:
1. **No "شماره برگ" and No print dates ("تاریخ")** in headers.
2. **Conversational, human-friendly Persian copy**; zero robotic jargon (`AUTH_MODE`, ASCII dividers, fake SHA hashes).
3. **Receipt Metaphor**: Dark desk background (`#2A2926`), thermal paper slip (`#F3F1EA`), sharp 0px corners, dotted leader lines, and semantic ink stamp seals.
4. **INV-1 & INV-2 Privacy Guarantees**: Scrubbed synthetic data only; no real balances or PII.

---

## Screen Approval Status

| Screen ID | Title | Description | Stitch Screen ID | Local Assets | Approval Status | Approved By | Approval Date |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **S01** | Splash & Permissions | Onboarding & Privacy guarantees (SMS + Notifications) | `0a7bf21cb5f24984a7b94489b6523349` | [`s01_splash_permissions.png`](screens/s01_splash_permissions.png)<br>[`s01_splash_permissions.html`](screens/s01_splash_permissions.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-10-31 |
| **S02** | Master Dashboard | Net Worth, Category Spend, Review Banner, Recent Ledger | `3d1f36c612654df5b6c30cdfa6eb6af4` | [`s02_dashboard.png`](screens/s02_dashboard.png)<br>[`s02_dashboard.html`](screens/s02_dashboard.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-10-31 |
| **S03** | Review Queue | Rapid triage of low-confidence AI predictions | `63dc0366c6aa442085bcc15190123c0a` | [`s03_review_queue.png`](screens/s03_review_queue.png)<br>[`s03_review_queue.html`](screens/s03_review_queue.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-10-31 |
| **S04** | Ledger History | Chronological transaction stream with filters & search | Pending | [`s04_ledger_history.png`](screens/s04_ledger_history.png)<br>[`s04_ledger_history.html`](screens/s04_ledger_history.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-10-31 |
| **S05** | Transaction Detail & Split | Metadata editor, split itemizer, and category picker | Pending | [`s05_transaction_detail_split.png`](screens/s05_transaction_detail_split.png)<br>[`s05_transaction_detail_split.html`](screens/s05_transaction_detail_split.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-10-31 |
| **S06** | Manual Entry Form | Cash/offline expense and transfer keypad | Pending | [`s06_manual_entry.png`](screens/s06_manual_entry.png)<br>[`s06_manual_entry.html`](screens/s06_manual_entry.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-10-31 |
| **S07** | Accounts & Cards Manager | Bank cards carousel & discovered accounts list | Pending | [`s07_accounts_cards.png`](screens/s07_accounts_cards.png)<br>[`s07_accounts_cards.html`](screens/s07_accounts_cards.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-10-31 |
| **S08** | Crypto Portfolio | Read-only EVM, Bitcoin & Tron address balances | Pending | [`s08_crypto_portfolio.png`](screens/s08_crypto_portfolio.png)<br>[`s08_crypto_portfolio.html`](screens/s08_crypto_portfolio.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-10-31 |
| **S09** | Add Crypto Address | QR scanner and public address validator | Pending | [`s09_add_crypto_address.png`](screens/s09_add_crypto_address.png)<br>[`s09_add_crypto_address.html`](screens/s09_add_crypto_address.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-10-31 |
| **S10** | Budget & Spending Limits | Monthly budget limits, 80%/100% threshold alerts | Pending | [`s10_budget_limits.png`](screens/s10_budget_limits.png)<br>[`s10_budget_limits.html`](screens/s10_budget_limits.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-10-31 |
| **S11** | Shared Spaces Overview | Multi-member spaces list and balance overview | Pending | [`s11_shared_spaces.png`](screens/s11_shared_spaces.png)<br>[`s11_shared_spaces.html`](screens/s11_shared_spaces.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-10-31 |
| **S12** | Space Detail & Splitter | Shared expense ledger and settlement calculator | Pending | [`s12_space_detail_splitter.png`](screens/s12_space_detail_splitter.png)<br>[`s12_space_detail_splitter.html`](screens/s12_space_detail_splitter.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-10-31 |
| **S13** | Analytics & Reports | Category donut chart, monthly trends, and export | Pending | [`s13_analytics_reports.png`](screens/s13_analytics_reports.png)<br>[`s13_analytics_reports.html`](screens/s13_analytics_reports.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-10-31 |
| **S14** | Settings & Security | App lock, biometric, currency toggle, and cloud sync | Pending | [`s14_settings_security.png`](screens/s14_settings_security.png)<br>[`s14_settings_security.html`](screens/s14_settings_security.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-10-31 |
| **S15** | Privacy Audit & Shredding | Live PII scrubber inspector & crypto-shredding | Pending | [`s15_privacy_audit_shredding.png`](screens/s15_privacy_audit_shredding.png)<br>[`s15_privacy_audit_shredding.html`](screens/s15_privacy_audit_shredding.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-10-31 |
| **S16** | Auth Login & Signup | Phone number entry, SMS/Bale OTP verification, and guest onboarding | Pending | [`s16_auth_login_signup.png`](screens/s16_auth_login_signup.png)<br>[`s16_auth_login_signup.html`](screens/s16_auth_login_signup.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-06 |

---

## Interactive Modals & Bottom Sheets

| Modal ID | Title | Description | Local Assets | Approval Status | Approved By | Approval Date |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **M01** | Universal Category Selector | Bottom sheet for category picking (S03, S05, S06, S10) | [`m01_category_picker_modal.png`](screens/m01_category_picker_modal.png)<br>[`m01_category_picker_modal.html`](screens/m01_category_picker_modal.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-10-31 |
| **M02** | Crypto-Shredding Confirmation | High-security destructive right-to-be-forgotten dialog (S15) | [`m02_crypto_shred_dialog.png`](screens/m02_crypto_shred_dialog.png)<br>[`m02_crypto_shred_dialog.html`](screens/m02_crypto_shred_dialog.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-10-31 |
| **M03** | SMS Permission Rationale | Transparent rationale for READ_SMS & RECEIVE_SMS permissions (S01) | [`m03_sms_permission_modal.png`](screens/m03_sms_permission_modal.png)<br>[`m03_sms_permission_modal.html`](screens/m03_sms_permission_modal.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-06 |
| **M04** | App Lock & Quick PIN Pad | Numeric PIN pad & biometric quick unlock overlay (S02, S14) | [`m04_app_lock_modal.png`](screens/m04_app_lock_modal.png)<br>[`m04_app_lock_modal.html`](screens/m04_app_lock_modal.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-06 |
| **M05** | Notifications & Threshold Alerts | In-app alerts, budget warning notifications, and sync status (S02) | [`m05_notifications_modal.png`](screens/m05_notifications_modal.png)<br>[`m05_notifications_modal.html`](screens/m05_notifications_modal.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-06 |
| **M06** | Advanced Ledger Filter | Date range (Jalali), bank card, category, and amount range filters (S04) | [`m06_ledger_filter_modal.png`](screens/m06_ledger_filter_modal.png)<br>[`m06_ledger_filter_modal.html`](screens/m06_ledger_filter_modal.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-06 |
| **M07** | Delete Transaction Confirm | Destruction verification with soft-delete & undo notice (S05) | [`m07_delete_confirm_modal.png`](screens/m07_delete_confirm_modal.png)<br>[`m07_delete_confirm_modal.html`](screens/m07_delete_confirm_modal.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-10 |
| **M08** | Account & Wallet Selector | Bank card and cash wallet bottom sheet picker (S05, S06) | [`m08_account_picker_modal.png`](screens/m08_account_picker_modal.png)<br>[`m08_account_picker_modal.html`](screens/m08_account_picker_modal.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-06 |
| **M09** | Add & Edit Bank Card | Card number, masked preview, bank logo, and title modal (S07) | [`m09_add_card_modal.png`](screens/m09_add_card_modal.png)<br>[`m09_add_card_modal.html`](screens/m09_add_card_modal.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-10 |
| **M10** | Crypto Asset Detail Sheet | Token holdings, read-only public address, and explorer link (S08) | [`m10_crypto_asset_detail_modal.png`](screens/m10_crypto_asset_detail_modal.png)<br>[`m10_crypto_asset_detail_modal.html`](screens/m10_crypto_asset_detail_modal.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-06 |

---

## Web Admin Portal Screens

| Screen ID | Title | Description | Local Assets | Approval Status | Approved By | Approval Date |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **A01** | Admin Login & MFA | Operator authentication with TOTP and data isolation | [`a01_admin_login.png`](screens/a01_admin_login.png)<br>[`a01_admin_login.html`](screens/a01_admin_login.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-10-31 |
| **A02** | Parser Template Studio | Iranian bank SMS regex diff inspector & release signing | [`a02_parser_studio.png`](screens/a02_parser_studio.png)<br>[`a02_parser_studio.html`](screens/a02_parser_studio.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-10-31 |
| **A03** | Quality & Metrics Dashboard | Real-time classification cascade distribution & p95 latency | [`a03_metrics_dashboard.png`](screens/a03_metrics_dashboard.png)<br>[`a03_metrics_dashboard.html`](screens/a03_metrics_dashboard.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-10-31 |

---

## Components & States (004 Receipt UI Kit & Feature States)

| Component ID | Title | Description | Local Assets | Approval Status | Approved By | Approval Date |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **c01** | Jalali Date Picker | Bottom sheet with month header, Persian days grid, time selector, and range presets | [`c01_jalali_date_picker.png`](screens/c01_jalali_date_picker.png)<br>[`c01_jalali_date_picker.html`](screens/c01_jalali_date_picker.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-10 |
| **c02** | Loading Skeleton | Skeleton ledger rows with shimmering placeholder blocks and receipt slip | [`c02_loading_skeleton.png`](screens/c02_loading_skeleton.png)<br>[`c02_loading_skeleton.html`](screens/c02_loading_skeleton.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-10 |
| **c03** | Empty States | Empty slips for dashboard, ledger, review queue, accounts, and crypto portfolio | [`c03_empty_states.png`](screens/c03_empty_states.png)<br>[`c03_empty_states.html`](screens/c03_empty_states.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-10 |
| **c04** | Error & Snackbar | Inline error banner (red ink with retry) and sticky notification/undo snackbars on desk | [`c04_error_snackbar.png`](screens/c04_error_snackbar.png)<br>[`c04_error_snackbar.html`](screens/c04_error_snackbar.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-10 |
| **c05** | Budget Placeholder | Budget tab body placeholder with receipt slip, purple stamp, and threshold teaser | [`c05_budget_placeholder.png`](screens/c05_budget_placeholder.png)<br>[`c05_budget_placeholder.html`](screens/c05_budget_placeholder.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-10 |
| **c06** | Onboarding & Auth States | PIN setup/confirm & mismatch (005), permission denied on S01, and S16 OTP error variants | [`c06_onboarding_auth_states.png`](screens/c06_onboarding_auth_states.png)<br>[`c06_onboarding_auth_states.html`](screens/c06_onboarding_auth_states.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-10 |
| **c07** | Feedback Consent Row | M01 footer variant with one-time anonymous training consent toggle & privacy link (007) | [`c07_feedback_consent.png`](screens/c07_feedback_consent.png)<br>[`c07_feedback_consent.html`](screens/c07_feedback_consent.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-10 |
| **c08** | Ledger NL Search & Trash | S04 smart search with interpreted chips & fallback, plus 30-day soft-delete trash list (008) | [`c08_ledger_search_and_trash.png`](screens/c08_ledger_search_and_trash.png)<br>[`c08_ledger_search_and_trash.html`](screens/c08_ledger_search_and_trash.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-10 |
| **c09** | Pro Plan Upgrade Modal | Monetization hook modal (Free vs Pro table, 14-day trial CTA, Sprint 4 payment note) | [`c09_pro_plan_modal.png`](screens/c09_pro_plan_modal.png)<br>[`c09_pro_plan_modal.html`](screens/c09_pro_plan_modal.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-21 |

