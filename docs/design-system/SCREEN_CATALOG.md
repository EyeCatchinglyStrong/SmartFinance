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
| **c09b** | Budget Editor Sheet | Category budget rows with AmountField, M01 add, subtree-conflict error (012) | [`c09_budget_editor.png`](screens/c09_budget_editor.png)<br>[`c09_budget_editor.html`](screens/c09_budget_editor.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-21 |
| **c10** | Recurring Payments Slip | S10 recurring series section with confirm/dismiss and «انجام نشده» state (012) | [`c10_recurring_slip.png`](screens/c10_recurring_slip.png)<br>[`c10_recurring_slip.html`](screens/c10_recurring_slip.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-21 |
| **c11** | Budget Empty State | Empty budget slip and first-budget CTA (012) | [`c11_budget_empty.png`](screens/c11_budget_empty.png)<br>[`c11_budget_empty.html`](screens/c11_budget_empty.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-21 |
| **c12** | Space Create & Join Sheet | Create space / join by invite code tabs with 429 warning (013) | [`c12_space_create_join.png`](screens/c12_space_create_join.png)<br>[`c12_space_create_join.html`](screens/c12_space_create_join.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-21 |
| **c13** | Space Add Expense Sheet | Payer picker, equal/exact/percent split tabs, live remainder (013) | [`c13_space_add_expense.png`](screens/c13_space_add_expense.png)<br>[`c13_space_add_expense.html`](screens/c13_space_add_expense.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-21 |
| **c14** | Space Settings Sheet | Invite code rotate, placeholder members, zero-balance delete guard (013) | [`c14_space_settings.png`](screens/c14_space_settings.png)<br>[`c14_space_settings.html`](screens/c14_space_settings.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-21 |
| **c15** | App Menu Sheet | S02 top-bar menu linking Spaces, Reports, Settings, and Privacy Audit (013–017) | [`c15_app_menu.png`](screens/c15_app_menu.png)<br>[`c15_app_menu.html`](screens/c15_app_menu.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-21 |
| **c16** | Spaces Empty & Guest State | Empty spaces slip and guest sign-in prompt (013) | [`c16_spaces_empty.png`](screens/c16_spaces_empty.png)<br>[`c16_spaces_empty.html`](screens/c16_spaces_empty.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-21 |
| **c17** | Export States Slip | Generating progress, save/share done slip, and failure retry (014) | [`c17_export_states.png`](screens/c17_export_states.png)<br>[`c17_export_states.html`](screens/c17_export_states.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-21 |
| **c18** | A4 PDF Financial Report | Receipt-styled printable A4 summary, category table, and trend (014) | [`c18_pdf_report.png`](screens/c18_pdf_report.png)<br>[`c18_pdf_report.html`](screens/c18_pdf_report.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-21 |
| **c20** | Cloud Sync Consent | ADR-0008 encrypted vs plaintext disclosure and opt-in CTA (016) | [`c20_sync_consent.png`](screens/c20_sync_consent.png)<br>[`c20_sync_consent.html`](screens/c20_sync_consent.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-21 |
| **c21** | Cloud Sync Restore Prompt | New-device cloud backup restore summary and CTA (016) | [`c21_sync_restore.png`](screens/c21_sync_restore.png)<br>[`c21_sync_restore.html`](screens/c21_sync_restore.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-21 |
| **c22** | Turn Off Sync Sheet | Pause sync vs stop and purge server rows choice (016) | [`c22_sync_turn_off.png`](screens/c22_sync_turn_off.png)<br>[`c22_sync_turn_off.html`](screens/c22_sync_turn_off.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-21 |
| **c25** | Admin Template Editor | Desktop A02 YAML editor, RE2 test results, and cluster match count (018) | [`c25_template_editor.png`](screens/c25_template_editor.png)<br>[`c25_template_editor.html`](screens/c25_template_editor.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-21 |
| **c26** | Admin Publish Confirmation | Bundle version diff and TOTP confirmation modal (018) | [`c26_publish_confirm.png`](screens/c26_publish_confirm.png)<br>[`c26_publish_confirm.html`](screens/c26_publish_confirm.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-21 |
| **c27** | Skeleton Upload Consent | Mobile opt-in toggle under c07 for anonymous format skeletons (018) | [`c27_skeleton_consent.png`](screens/c27_skeleton_consent.png)<br>[`c27_skeleton_consent.html`](screens/c27_skeleton_consent.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-21 |
| **c28** | Admin Login Error States | Desktop A01 401, 423 lockout, 429 rate-limit, and password-change states (018) | [`c28_admin_login_states.png`](screens/c28_admin_login_states.png)<br>[`c28_admin_login_states.html`](screens/c28_admin_login_states.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-11-21 |

---

## Calm money v2 Approval Register (ADR-0016)

All 57 Calm money v2 screens (`*_v2.html` + `*_v2.png`) under `docs/design-system/screens/` using [`_v2.css`](screens/_v2.css) and [`_v2.js`](screens/_v2.js):

| Group | Screen IDs | Local Assets | Approval Status | Approved By | Approval Date |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Main Mobile (16)** | **S01–S16** | `screens/s01_*_v2.{html,png}` … `screens/s16_*_v2.{html,png}` | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-12-10 |
| **Modals & Sheets (10)** | **M01–M10** | `screens/m01_*_v2.{html,png}` … `screens/m10_*_v2.{html,png}` | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-12-10 |
| **Desktop Admin (3)** | **A01–A03** | `screens/a01_*_v2.{html,png}` … `screens/a03_*_v2.{html,png}` | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-12-10 |
| **States & Components (26)** | **c01–c28** | `screens/c01_*_v2.{html,png}` … `screens/c28_*_v2.{html,png}` | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-12-10 |
| **c29 (022 Voice-to-Label)** | **c29** | [`c29_voice_to_label_v2.png`](screens/c29_voice_to_label_v2.png)<br>[`c29_voice_to_label_v2.html`](screens/c29_voice_to_label_v2.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-12-10 |
| **c30 (023 Voice Quick Entry)** | **c30** | [`c30_voice_quick_entry_v2.png`](screens/c30_voice_quick_entry_v2.png)<br>[`c30_voice_quick_entry_v2.html`](screens/c30_voice_quick_entry_v2.html) | **APPROVED** | Mohammad Yavari (Human Designer) | 2026-12-10 |
| **Watch (024 Watch App)** | **W01–W03** | [`w01_watch_month_v2.png`](screens/w01_watch_month_v2.png), [`.html`](screens/w01_watch_month_v2.html)<br>[`w02_watch_sign_in_v2.png`](screens/w02_watch_sign_in_v2.png), [`.html`](screens/w02_watch_sign_in_v2.html)<br>[`w03_watch_settings_v2.png`](screens/w03_watch_settings_v2.png), [`.html`](screens/w03_watch_settings_v2.html) | Pending | — | — |

