# SmartFinance: Master Feature & Scope Document

| | |
|---|---|
| **Document** | Master Feature & Scope Specification |
| **System** | SmartFinance (Local-First Personal Finance Manager) |
| **Status** | Approved & Ratified |
| **Inputs** | Feasibility Study `FS-final-v2-fa` (2026-10-12), Master Metrics & Track Rubric, `.specify/memory/constitution.md` |
| **Primary Audience** | Product Designers, Frontend (Mobile/Web) Engineers, Backend Engineers, AI/ML Engineers, DevOps |
| **Traceability** | Ground truth for all Spec-Kit `/speckit-specify` and `/speckit-plan` workflows |

---

## 1. Executive Summary & Vision

SmartFinance is a **Local-First Personal Finance Manager** tailored for the Iranian financial ecosystem. It automatically captures transactions from banking SMS and app notifications, classifies them using a hybrid intelligence cascade (deterministic rules $\to$ on-device dictionary $\to$ vector kNN $\to$ cloud LLM), and presents traditional banking money side-by-side with read-only crypto holdings.

### The Three Core Promises:
1. **"Zero Manual Entry"**: Bank SMS and push notifications are ingested in the background, parsed, deduplicated, and categorized automatically.
2. **"One View of All Assets"**: Bank balances, physical cash, and multi-chain crypto holdings (EVM, Bitcoin, Tron) combine into a single unified Net Worth dashboard.
3. **"Privacy by Construction"**: The mobile phone is the authoritative system of record. Raw SMS text never leaves the device; PII is scrubbed before any network call; server copies are strictly encrypted replicas for opt-in sync.

---

## 2. Core Non-Negotiable Invariants

All features and schemas must satisfy these 10 system invariants (ratified in the Constitution):

- **INV-1: Raw SMS Stays on Device**: Raw SMS and notification strings never traverse the network. Ingestion, regex parsing, and PII scrubbing execute locally on Android.
- **INV-2: Privacy by Construction**: Account numbers, full card numbers, IBANs, person names, and raw balances must be scrubbed before any network request. The AI service runs a second independent PII gate.
- **INV-3: Device as System of Record**: Local encrypted SQLite (`drift` + `SQLCipher`) is the authoritative source of truth. All core features work 100% offline. Server copies are encrypted replicas.
- **INV-4: Zero Direct AI Ingress**: Mobile clients communicate only with `core-api`. The AI service is user-agnostic with no public ingress.
- **INV-5: Strict Schema Isolation**: PostgreSQL maintains separate, isolated schemas (`core` and `ai`). No cross-schema joins.
- **INV-6: Prediction Provenance**: Every AI prediction returns `{level, model_id, prompt_version, calibrated_confidence}`.
- **INV-7: Monetary Values**: Money is strictly modeled as `int64` minor units (Rials) with ISO 4217 currency codes. Floating-point arithmetic for currency is forbidden.
- **INV-8: Read-Only Crypto**: Zero private keys, seed phrases, or transaction signing. Wallets are monitored strictly via public addresses and read-only APIs.
- **INV-9: Admin Data Isolation**: Administrative APIs and dashboards must never return per-user financial content.
- **INV-10: Contract First**: Integration boundaries are formally specified in `openapi.yaml` (REST) and `proto/` (gRPC) during the Plan phase before implementation.

---

## 3. System Bounded Contexts & Functional Requirements

```mermaid
flowchart TD
    subgraph IngestionContext ["1. Ingestion & Capture"]
        SMS["SMS Capture (Kotlin Native)"]
        Notif["Notification Capture"]
        Parser["Bank Template Parser (RE2)"]
        Scrubber["PII Scrubber"]
    end

    subgraph LedgerContext ["2. Ledger & Accounts"]
        CardDisc["Card/Account Auto-Discovery"]
        TxMgr["Transaction Manager"]
        SplitMgr["Split Item Manager"]
        Dedupe["Deduplicator & Transfer Matcher"]
    end

    subgraph AIContext ["3. Hybrid Categorization Cascade"]
        L0["L0: User Rules"]
        L1["L1: Deterministic Type Rules"]
        L2["L2: Local Dictionary"]
        L3["L3: Server Retriever (kNN pgvector)"]
        L4["L4: Cloud LLM Gateway"]
    end

    subgraph CryptoContext ["4. Crypto Watcher"]
        PublicAddr["EVM / BTC / Tron Address Tracker"]
        PriceOracle["Price Caching & Coalescing"]
    end

    subgraph SocialContext ["5. Shared Spaces"]
        Spaces["Shared Space Manager"]
        BillSplit["Bill Splitting & Settlement"]
    end

    subgraph SyncContext ["6. Encrypted Sync & Security"]
        SQLCipher["Local DB Encryption"]
        CloudSync["Opt-In UUIDv7 Sync"]
        Shredder["Crypto-Shredding & Delete"]
    end

    SMS --> Parser
    Notif --> Parser
    Parser --> Scrubber
    Scrubber --> TxMgr
    TxMgr --> Dedupe
    TxMgr --> CardDisc
    TxMgr --> AIContext
    TxMgr --> SplitMgr
    TxMgr --> SyncContext
    PublicAddr --> CryptoContext
    TxMgr --> SocialContext
```

### 3.1 Module 1: Ingestion & SMS Parsing Pipeline
- **Sources**: Android SMS inbox + Active Notification listener (via Kotlin Native Capture Adapter).
- **Template Engine**: Signed, versioned JSON template bundle containing compiled regex rules for Iranian banks (Mellat, Melli, Saman, Pasargad, BluBank, Keshavarzi, Tejarat, Parsian, etc.).
- **Field Extraction**: Amount, direction (`DEBIT` / `CREDIT`), card/account last-4, merchant name/code, timestamp (Jalali converted to UTC), remaining balance.
- **Fallback Engine**: Generic heuristic parser extracting amount and direction if no specific bank template matches, flagging transaction as `needs_review`.
- **PII Scrubber**: Strips 16-digit card numbers (Luhn-checked), IBANs (`IR...`), and full Persian personal names before any external transmission.

### 3.2 Module 2: Bank Accounts & Card Discovery
- **Auto-Discovery**: Automatically creates or links a bank account record upon encountering a new card/account last-4 in an SMS.
- **Metadata Management**: User can customize bank name, card nickname, bank brand color/icon, and set an initial balance for reconciliation.
- **Balance Tracking**: Updates latest reported bank balance from SMS text, calculating discrepancies against ledger totals.

### 3.3 Module 3: Hybrid Categorization Cascade
- **L0: User Personal Rules**: Exact merchant pattern match overrides all other levels (100% confidence).
- **L1: Deterministic Bank Types**: POS purchase, ATM cash withdrawal $\to$ `Cash`, P2P transfer, salary keywords $\to$ `Income`, bank service fee $\to$ `Bank Fees`.
- **L2: Local Dictionary Snapshot**: Top 500 Iranian national merchants (Digikala, Snapp, Tapsi, Ofogh Koorosh, Hyperstar, etc.) shipped with the app bundle.
- **L3: Server Retriever (kNN pgvector)**: Scrubbed merchant key embedded and queried against labeled Iranian merchants in PostgreSQL vector database.
- **L4: Cloud LLM Stage**: Few-shot prompt to LLM (structured enum output). Invoked only if calibrated confidence $< 0.80$ ($< 15\%$ of transactions).
- **Feedback & Learning**: Changing a transaction's category converts the merchant into a permanent local L0 rule, and optionally submits an anonymized vote to the global catalog.

### 3.4 Module 4: Transaction Ledger & Operations
- **Ledger Views**: Chronological transaction stream with Jalali (شمسی) date grouping, amount display (Tomans default with Rial toggle), search by merchant/note, and category filters.
- **Deduplication Engine**: Identifies identical debit/credit events arriving across both SMS and notification within a $\pm 3$-minute window, merging them into a single record.
- **Internal Transfer Matcher**: Pairs a debit from Card A and a credit to Card B of the same amount within 10 minutes as an `INTERNAL_TRANSFER`, automatically excluding both from expense totals.
- **Transaction Splitting**: Allows a single transaction (e.g. 500,000 Tomans at a hypermarket) to be divided into multiple `TransactionSplit` items (e.g. 350,000 Tomans `Groceries` + 150,000 Tomans `Home Cleaning`).

### 3.5 Module 5: Budgeting & Recurring Insights
- **Category Budgets**: Set monthly spending limits per category with progress bars.
- **Threshold Alerts**: Local notification dispatched when category spending hits $80\%$ and $100\%$ of allocated budget.
- **Recurring Payment Detection**: Flags recurring subscriptions and bills (e.g. Filimo, internet renewal, gym memberships) based on amount and interval cadence.

### 3.6 Module 6: Crypto Asset Watcher (Read-Only)
- **Supported Chains**:
  - EVM: Ethereum, Arbitrum, Polygon, BSC (via public `0x...` address).
  - Bitcoin: Native SegWit (`bc1...`), Nested SegWit (`3...`), Legacy (`1...`).
  - Tron: TRC-20 (USDT tracking via `T...` public address).
- **Zero Key Storage**: No private keys or seed phrases. Strictly public address monitoring.
- **Price & Balance Ingestion**:
  - `core-api` fetches balances from public blockchain explorer APIs with singleflight request deduplication and token-bucket rate limits.
  - Prices in IRR/USD cached in Redis (5-minute TTL) with graceful stale fallback (`is_stale: true`) if providers time out.
- **Net Worth Consolidation**: Mobile app sums bank balances, cash, and crypto assets into a single real-time Net Worth figure.

### 3.7 Module 7: Shared Spaces & Bill Splitting
- **Space Management**: Create a space (e.g., "Family Home", "Travel to North"), generate an invite code/link, and add members.
- **Shared Transactions**: Users selectively assign specific transactions to a space.
- **Splitting Engine**: Equal split among members or custom ratio/amount split.
- **Settlement Calculator**: Computes who owes whom the minimum number of debt settlements.

### 3.8 Module 8: Privacy, Security & Cloud Sync
- **Guest-First Architecture**: User enters the app immediately without phone/email login. Local database is protected with SQLCipher using a key stored in Android Keystore.
- **App Lock**: Biometric (Fingerprint/Face) and PIN lock with auto-lock timer.
- **Opt-In Encrypted Sync**:
  - User authenticates via Phone OTP.
  - Sync batches use device-generated UUIDv7 keys and last-writer-wins per record.
  - Server stores only encrypted replica rows.
- **Transparency Page**: Shows audit log of local parsers, scrubbed payloads, and one-tap **Crypto-Shredding** (destroys encryption keys, rendering all local and cloud data permanently unrecoverable).

### 3.9 Module 9: Web Admin Portal & Template Management
- **Role-Based Access Control (RBAC)**: Enforces Admin vs User permissions.
- **Template Bundle Manager**: Web UI to inspect unparsed SMS skeletons submitted by consenting users, review AI-induced regex proposals, test them against fixture sets, and sign new bundle releases (Ed25519).
- **Quality Metrics Dashboard**: Visualizes model categorization accuracy, LLM call rates, and latency without ever exposing user financial data (INV-9).

---

## 4. Complete Screen Inventory (16 Mobile Screens, 10 Interactive Modals + Admin Web)

To enable the UI/UX Product Designer to build the Figma prototype and the Frontend engineers to implement all user journeys, the system specifies exactly 16 mobile screens, 10 interactive modals/sheets, and the web admin portal.

### Mobile App Screens (Flutter)

```mermaid
flowchart TD
    S01["1. Splash & Permissions"] --> S02["2. Dashboard (Home)"]
    S01 --> S16["16. Login & Signup (Phone OTP)"]
    S01 -.-> M03["M03. SMS Permission Rationale"]
    S16 --> S02
    S02 -.-> M04["M04. App Lock & Quick PIN"]
    S02 -.-> M05["M05. Notifications & Alerts"]
    S02 --> S03["3. Review Queue (Sheet)"]
    S03 -.-> M01["M01. Category Picker Sheet"]
    S02 --> S04["4. Ledger (List/Filter)"]
    S04 -.-> M06["M06. Ledger Advanced Filter"]
    S04 --> S05["5. Transaction Detail / Split"]
    S05 -.-> M01
    S05 -.-> M07["M07. Delete Transaction Confirm"]
    S05 -.-> M08["M08. Account & Wallet Selector"]
    S04 --> S06["6. Manual Entry Form"]
    S06 -.-> M01
    S06 -.-> M08
    S02 --> S07["7. Account & Cards Manager"]
    S07 -.-> M09["M09. Add & Edit Bank Card"]
    S02 --> S08["8. Crypto Portfolio"]
    S08 -.-> M10["M10. Crypto Asset Detail Sheet"]
    S08 --> S09["9. Add Crypto Address (QR)"]
    S02 --> S10["10. Budget & Alerts Manager"]
    S10 -.-> M01
    S02 --> S11["11. Shared Spaces Overview"]
    S11 --> S12["12. Space Detail & Bill Splitter"]
    S02 --> S13["13. Analytics & Export"]
    S02 --> S14["14. Settings & Security"]
    S14 --> S16
    S14 -.-> M04
    S14 --> S15["15. Privacy & Transparency"]
    S15 -.-> M02["M02. Crypto-Shred Dialog"]
```

#### Screen S01: Splash & Permission Onboarding
- **Purpose**: Welcome screen, introduction of local-first privacy guarantee, and acquisition of Android SMS & Notification permissions.
- **Key UI Elements**: Privacy illustration badge ("Your SMS never leaves your device"), "Grant Permissions" primary button, "Skip / Manual Mode" link, explanation modal for why SMS permission is needed.
- **States**: First launch (permission requested), Permission denied fallback (explains notification-only mode), Returning user (fast route to Dashboard).

#### Screen S02: Master Dashboard (Home Tab 1)
- **Purpose**: High-level financial cockpit combining Net Worth, spend trends, quick actions, and alerts.
- **Key UI Elements**:
  - Top Bar: App lock button, currency toggle (Tomans/Rials), Notification Bell.
  - Net Worth Card: Total wealth (Bank + Cash + Crypto) in Tomans, monthly % change.
  - Review Queue Banner: Badge showing e.g. "3 transactions need your review" with "Review Now" button.
  - Category Spend Progress Bar: Visual bar chart of top 4 spend categories this month.
  - Recent Transactions List: Last 5 transactions with bank icon, merchant, category chip, and amount.
- **States**: Populated state, Empty state (illustration welcoming user to receive their first bank SMS or add manual entry).

#### Screen S03: Review Queue (Swipeable Bottom Sheet / Modal)
- **Purpose**: Rapid-fire triage of transactions with low categorization confidence or unparsed fields.
- **Key UI Elements**:
  - Transaction Card: Bank name, Jalali date/time, amount in bold Tomans.
  - AI Suggestion Chip: e.g. "Did you mean: Groceries? (Confidence: 68%)".
  - Quick Actions: One-tap "Confirm" button, "Change Category" dropdown/selector, "Split" button, "Ignore/Exclude" button.
  - Swipe gestures: Swipe right to confirm, swipe left to dismiss/edit.
- **States**: Active review queue, Empty queue celebration ("All caught up! Zero pending reviews").

#### Screen S04: Ledger & Transaction History (Tab 2)
- **Purpose**: Complete searchable, filterable stream of all personal financial transactions.
- **Key UI Elements**:
  - Search Header: Instant search by merchant name, notes, or amount.
  - Filter Chips: Date Range (This Month, Last Month, Jalali Date Picker), Category filter, Account/Card filter, Type (Expense, Income, Transfer).
  - Transaction List: Grouped by Jalali date (e.g. "امروز - ۲۴ مهر", "دیروز - ۲۳ مهر"). Each item shows bank logo, merchant name, category icon, card last-4, and debit (red) or credit (green) amount.
  - Floating Action Button (FAB): Quick add manual transaction.
- **States**: Filtered results, Empty search results, Loading skeleton.

#### Screen S05: Transaction Detail, Edit & Split
- **Purpose**: View full metadata of a single transaction and manage itemized category splits.
- **Key UI Elements**:
  - Header: Merchant name, total amount, Jalali timestamp, source badge (SMS / Notification / Manual).
  - Metadata Fields: Bank card selector, category selector, personal/business toggle tag, custom note input.
  - "Split Transaction" Section: List of split sub-items. "Add Split" button. Live counter showing remaining unallocated balance.
  - Action Buttons: "Save Changes", "Delete Transaction".
- **States**: Single category transaction vs Multi-split transaction (displays breakdown progress bar).

#### Screen S06: Manual Transaction Entry Form
- **Purpose**: Record cash expenses, non-SMS bank transfers, or offline purchases.
- **Key UI Elements**: Numeric keypad input for amount, Direction selector (Expense / Income / Transfer), Account/Wallet dropdown, Category grid selector with icons, Jalali Date & Time picker, Note field.
- **States**: Clean form, Validation error (e.g. zero amount entered).

#### Screen S07: Accounts & Cards Manager
- **Purpose**: View and manage all discovered and manually added bank accounts.
- **Key UI Elements**:
  - Card Carousel / List: Stylized Iranian bank cards (showing bank logo, masked card number e.g. `۶۰۳۷-****-****-۴۵۶۷`, user nickname e.g. "کارت حقوق").
  - Account Details: Current balance, last synced SMS date, "Edit Card Details" button (color, nickname, initial balance).
  - "Add Manual Card/Cash Wallet" button.
- **States**: Discovered cards list, Empty state.

#### Screen S08: Crypto Portfolio Overview (Tab 3)
- **Purpose**: Track total cryptocurrency holdings, asset allocation, and market valuations.
- **Key UI Elements**:
  - Portfolio Header: Total crypto valuation in Tomans and USD, 24h change %.
  - Asset Allocation Pie/Donut Chart: % BTC, ETH, USDT, etc.
  - Asset List: Coin icon, symbol, balance amount, unit price in USD & Tomans, total value.
  - Tracked Wallets List: List of tracked public addresses with chain badges (EVM, Bitcoin, Tron).
  - Floating Action Button: "Add Public Address".
- **States**: Active holdings, Stale cache banner ("Prices updated 15m ago - tap to retry"), Empty portfolio.

#### Screen S09: Add Crypto Address (with QR Scanner)
- **Purpose**: Connect a new read-only public wallet address.
- **Key UI Elements**:
  - Chain Selector: EVM (Ethereum / Polygon / Arbitrum / BSC), Bitcoin, Tron.
  - Input Field: Public address text input with paste button.
  - QR Code Scanner: Integrated camera viewfinder to scan wallet QR code directly.
  - Wallet Label: Optional friendly nickname (e.g. "Ledger Cold Storage", "Trust Wallet").
  - Privacy Notice: "Only public addresses are scanned. SmartFinance never asks for private keys or seed phrases."
- **States**: Valid address format check, Invalid address error state.

#### Screen S10: Budget & Spending Limits Manager
- **Purpose**: Plan monthly spending limits per category and configure anomaly/threshold alerts.
- **Key UI Elements**:
  - Monthly Budget Summary: Total budget vs Total spent with overall progress bar.
  - Category Budget List: Category name, spend progress bar (Green $< 80\%$, Yellow $80-100\%$, Red $> 100\%$), remaining amount.
  - "Create / Edit Budget" modal: Category picker, monthly limit amount in Tomans, 80% notification toggle.
  - Recurring Subscriptions Section: Detected recurring monthly bills.
- **States**: On-track state, Over-budget warning state.

#### Screen S11: Shared Spaces Overview (Tab 4)
- **Purpose**: Collaborate with family members, roommates, or travel groups for shared expense management.
- **Key UI Elements**:
  - Spaces List: Cards showing Space Name (e.g. "سفر شمال"), Member avatars, total shared expenses, user's net balance ("طلبکارید" in green / "بدهکارید" in red).
  - "Create New Space" button: Name, currency, description.
  - "Join with Invite Code" input modal.
- **States**: Active spaces list, Zero spaces empty state.

#### Screen S12: Shared Space Detail & Bill Splitter
- **Purpose**: View shared transaction feed inside a space, add shared expenses, and calculate settlements.
- **Key UI Elements**:
  - Balance Summary Bar: Who owes how much to whom with "Settle Debt" button.
  - Shared Expense Stream: List of expenses indicating who paid and who shares.
  - "Add Expense to Space": Select from personal ledger or enter custom amount, select split type (Equal / Custom amount / Percentage), select participants.
  - Settlement Plan: Optimal debt-settlement transactions (e.g. "Ali pays Reza 250,000 Tomans").
- **States**: Balanced state (All debts settled), Active debts outstanding.

#### Screen S13: Analytics, Reports & Export
- **Purpose**: Visual financial insights, category breakdown trends, and data export.
- **Key UI Elements**:
  - Period Selector: Weekly, Monthly, Annual (Jalali calendar).
  - Charts: Spend trend line chart, Category breakdown donut chart, Income vs Expense bar comparison.
  - Export Section: One-tap export buttons for CSV, Excel (.xlsx), and PDF reports.
  - Date range customizer for export.
- **States**: Generated chart view, Report generation progress indicator.

#### Screen S14: Settings & Security (Tab 5)
- **Purpose**: Configure app security, display preferences, and account sync.
- **Key UI Elements**:
  - Security Section: App Lock toggle (PIN / Biometric), Auto-lock timeout selector (Immediately, 1 min, 5 min).
  - Display Preferences: Currency display toggle (Tomans default vs Rials), Theme selector (Dark / Light / System).
  - Cloud Sync Section: "Backup & Sync" status. If guest: "Connect Phone Number to Backup". If logged in: Shows phone number, last sync timestamp, "Sync Now" button, "Logout".
  - Link to "Privacy & Transparency Page".
- **States**: Guest mode vs Authenticated sync mode.

#### Screen S15: Privacy & Transparency Audit Screen
- **Purpose**: User-facing cryptographic audit proving data privacy, PII scrubbing, and right-to-be-forgotten.
- **Key UI Elements**:
  - Live Scrubber Inspector: An interactive card showing how SmartFinance cleans SMS text before classification (showing raw masked sample vs scrubbed JSON).
  - Local Storage Stats: Local SQLite database size, number of cached templates.
  - Data Export: "Download Complete Data Vault (JSON)".
  - Dangerous Zone (Red): "Crypto-Shred & Delete All Data" button with confirmation modal (destroys SQLCipher key and purges server replica).
- **States**: Standard audit view, Shredding in progress dialog.

#### Screen S16: Auth Login & Signup (Phone OTP)
- **Purpose**: Phone number authentication and OTP verification for optional encrypted cloud backup, multi-device synchronization, and existing account recovery.
- **Key UI Elements**:
  - Mobile phone input formatted for Iranian numbers (`۰۹۱۲ ۳۴۵ ۶۷۸۹`).
  - OTP delivery channel toggle: Standard SMS vs Bale Messenger (`پیام‌رسان بله`).
  - 5-digit verification code input blocks with auto-focus.
  - 60-second countdown timer with resend button.
  - "Continue as Guest / Offline Only" bypass link (`ورود به عنوان مهمان (حالت کاملاً آفلاین)`).
  - Cryptographic end-to-end encryption privacy stamp.
- **States**: Initial phone number entry, OTP pending entry with active timer, Expired OTP resend state, Offline guest redirect.
- **Asset Reference**: [`s16_auth_login_signup.png`](design-system/screens/s16_auth_login_signup.png) / [`s16_auth_login_signup.html`](design-system/screens/s16_auth_login_signup.html).

---

### Key Interactive Modals & Bottom Sheets

#### Modal M01: Universal Category Selector Bottom Sheet
- **Purpose**: Universal bottom sheet invoked across S03 (Review Queue), S05 (Transaction Edit), S06 (Manual Entry), and S10 (Budget Manager) to pick or reclassify transactions.
- **Key UI Elements**: Search bar, categorized groups (مخارج روزمره، امور منزل و قبوض، سلامت و درمان، درآمدها), selection checkmark, and confirmation button.
- **Asset Reference**: [`m01_category_picker_modal.png`](design-system/screens/m01_category_picker_modal.png) / [`m01_category_picker_modal.html`](design-system/screens/m01_category_picker_modal.html).

#### Modal M02: Irreversible Crypto-Shredding Confirmation Dialog
- **Purpose**: High-security destructive confirmation prompt triggered from S15 (Privacy Audit) to guarantee user's right-to-be-forgotten.
- **Key UI Elements**: Red alert icon, warning checklist (destruction of local AES-256 SQLCipher keys, purge of cloud replica), safety phrase input (`حذف کامل`), and dual action buttons.
- **Asset Reference**: [`m02_crypto_shred_dialog.png`](design-system/screens/m02_crypto_shred_dialog.png) / [`m02_crypto_shred_dialog.html`](design-system/screens/m02_crypto_shred_dialog.html).

#### Modal M03: SMS Permission Rationale Sheet
- **Purpose**: Detailed technical and privacy breakdown explaining why `READ_SMS` and `RECEIVE_SMS` are requested during S01 onboarding.
- **Key UI Elements**: Direct side-by-side comparison between SmartFinance local regex sandbox (100% on-device) and typical third-party cloud apps, bank sender filter list (`بانک‌های مجاز`), and "I Understand & Grant" button.
- **Asset Reference**: [`m03_sms_permission_modal.png`](design-system/screens/m03_sms_permission_modal.png) / [`m03_sms_permission_modal.html`](design-system/screens/m03_sms_permission_modal.html).

#### Modal M04: App Lock & Quick PIN Numeric Pad Overlay
- **Purpose**: Fast numeric PIN unlock and biometric authentication overlay protecting sensitive financial views on S02 (Dashboard) and S14 (Settings).
- **Key UI Elements**: 4-dot PIN entry indicator, 3x4 receipt-styled numeric keypad (`۱` to `۹`, `۰`, `پاک کردن`), and biometric fingerprint trigger button.
- **Asset Reference**: [`m04_app_lock_modal.png`](design-system/screens/m04_app_lock_modal.png) / [`m04_app_lock_modal.html`](design-system/screens/m04_app_lock_modal.html).

#### Modal M05: In-App Notifications & Financial Alerts Sheet
- **Purpose**: Centralized alert center accessed via the top bar bell icon on S02 (Dashboard) for threshold warnings, sync events, and template updates.
- **Key UI Elements**: Unread badge count, categorised alert items (e.g. "80% of dining budget consumed", "Parser template bundle v1.4 applied"), and "Mark All as Read" action.
- **Asset Reference**: [`m05_notifications_modal.png`](design-system/screens/m05_notifications_modal.png) / [`m05_notifications_modal.html`](design-system/screens/m05_notifications_modal.html).

#### Modal M06: Advanced Ledger Filter & Sort Bottom Sheet
- **Purpose**: Multi-criteria filter sheet invoked from S04 (Ledger History) for precise financial queries.
- **Key UI Elements**: Jalali date presets (این ماه، ۳ ماه اخیر، انتخاب بازه), transaction type toggle (هزینه، درآمد، انتقال), bank card picker, category filter multi-select, and amount range sliders.
- **Asset Reference**: [`m06_ledger_filter_modal.png`](design-system/screens/m06_ledger_filter_modal.png) / [`m06_ledger_filter_modal.html`](design-system/screens/m06_ledger_filter_modal.html).

#### Modal M07: Delete Transaction Confirmation Dialog
- **Purpose**: Destructive confirmation modal triggered from S05 (Transaction Detail) to prevent accidental data loss.
- **Key UI Elements**: Transaction summary preview (amount, merchant, date), soft-delete explanation ("قابل بازیابی از بخش سطل زباله تا ۳۰ روز"), and dual action buttons.
- **Asset Reference**: [`m07_delete_confirm_modal.png`](design-system/screens/m07_delete_confirm_modal.png) / [`m07_delete_confirm_modal.html`](design-system/screens/m07_delete_confirm_modal.html).

#### Modal M08: Account & Cash Wallet Selector Bottom Sheet
- **Purpose**: Universal account picker sheet invoked from S05 (Transaction Detail) and S06 (Manual Entry) to reassign transaction source accounts.
- **Key UI Elements**: Categorised list of discovered bank cards (Mellat, Melli, Saman, Pasargad, etc.) with masked numbers and live balances, alongside offline Cash Wallets.
- **Asset Reference**: [`m08_account_picker_modal.png`](design-system/screens/m08_account_picker_modal.png) / [`m08_account_picker_modal.html`](design-system/screens/m08_account_picker_modal.html).

#### Modal M09: Add & Edit Bank Card Modal
- **Purpose**: Bank card registration and metadata customization sheet invoked from S07 (Accounts & Cards Manager).
- **Key UI Elements**: Real-time card preview slip, 16-digit card number input with automatic BIN detection (Iranian banks), custom card nickname (`کارت حقوق`), and starting balance entry.
- **Asset Reference**: [`m09_add_card_modal.png`](design-system/screens/m09_add_card_modal.png) / [`m09_add_card_modal.html`](design-system/screens/m09_add_card_modal.html).

#### Modal M10: Crypto Asset & Public Address Detail Sheet
- **Purpose**: Deep-dive holding sheet invoked from S08 (Crypto Portfolio) for any tracked cryptocurrency token or address.
- **Key UI Elements**: Token balance, live price in USD and Tomans, 24h market trend, list of tracked public addresses holding the asset, and external block explorer link (e.g. Etherscan, Tronscan).
- **Asset Reference**: [`m10_crypto_asset_detail_modal.png`](design-system/screens/m10_crypto_asset_detail_modal.png) / [`m10_crypto_asset_detail_modal.html`](design-system/screens/m10_crypto_asset_detail_modal.html).

---

### Web Admin Portal Screens (Module 9 & 10)

#### Screen A01: Admin Login & MFA Screen
- **Purpose**: Secure authentication for system operators and template engineers via credentials and TOTP.
- **Key UI Elements**: Operator email, password, 6-digit TOTP code input, and data isolation assurance banner (INV-9).
- **Asset Reference**: [`a01_admin_login.png`](design-system/screens/a01_admin_login.png) / [`a01_admin_login.html`](design-system/screens/a01_admin_login.html).

#### Screen A02: Parser Template Studio Screen
- **Purpose**: Central development board for Iranian bank SMS regex patterns, test validation, and bundle releases.
- **Key UI Elements**:
  - Sidebar: Active bank templates with regex versions and match accuracy.
  - Regex Diff Inspector: Side-by-side diff showing proposed regex changes against current patterns.
  - Skeletons Cluster View: Masked SMS templates submitted by consenting users (INV-1 & INV-2).
  - Test runner status: CI regression test results and Ed25519 signature release button.
- **Asset Reference**: [`a02_parser_studio.png`](design-system/screens/a02_parser_studio.png) / [`a02_parser_studio.html`](design-system/screens/a02_parser_studio.html).

#### Screen A03: Quality & Metrics Dashboard
- **Purpose**: Real-time system monitoring of AI cascade layers, latency, and costs without exposing user data.
- **Key UI Elements**:
  - KPI Tiles: Mean calibrated confidence (94.2%), p95 gRPC latency (24ms), local offline resolution rate (86.5%), daily LLM token cost.
  - Cascade Routing Bar: Visual breakdown across Layer 0 (Rules), Layer 1 (User Cache), Layer 2 (pgvector kNN), and Layer 3 (LLM Fallback).
  - Confidence Calibration curve and data isolation guarantee (INV-9).
- **Asset Reference**: [`a03_metrics_dashboard.png`](design-system/screens/a03_metrics_dashboard.png) / [`a03_metrics_dashboard.html`](design-system/screens/a03_metrics_dashboard.html).

---

## 5. Complete Database Schema Specification

The database model is synchronized between **Local Mobile SQLite (`drift`)** and **Backend PostgreSQL (`core` schema)**. All IDs use time-ordered **UUIDv7**. All monetary values use **`int64` minor units in Rials** (INV-7).

```mermaid
erDiagram
    ACCOUNTS ||--o{ TRANSACTIONS : holds
    TRANSACTIONS ||--o{ TRANSACTION_SPLITS : divides
    CATEGORIES ||--o{ TRANSACTIONS : categorizes
    CATEGORIES ||--o{ TRANSACTION_SPLITS : categorizes
    CATEGORIES ||--o{ RULES : targets
    CATEGORIES ||--o{ BUDGETS : limits
    CRYPTO_WALLETS ||--o{ CRYPTO_ASSETS : tracks
    SPACES ||--o{ SPACE_MEMBERS : contains
    SPACES ||--o{ SPACE_EXPENSES : records
    SPACE_EXPENSES ||--o{ SETTLEMENTS : resolves

    ACCOUNTS {
        uuid id PK
        string bank_name
        string account_number_masked
        string card_last4
        string nickname
        string color_hex
        int64 initial_balance_minor
        int64 current_balance_minor
        timestamptz created_at
        timestamptz updated_at
    }

    TRANSACTIONS {
        uuid id PK
        uuid account_id FK
        uuid category_id FK
        string direction
        int64 amount_minor
        string currency
        string merchant_name
        string merchant_raw
        timestamptz transaction_time
        string source
        string status
        string transfer_group_id
        float calibrated_confidence
        string prediction_provenance
        string notes
        boolean is_business
        timestamptz created_at
        timestamptz updated_at
    }

    TRANSACTION_SPLITS {
        uuid id PK
        uuid transaction_id FK
        uuid category_id FK
        int64 amount_minor
        string note
        timestamptz created_at
    }

    CATEGORIES {
        uuid id PK
        uuid parent_id FK
        string name_fa
        string name_en
        string icon_name
        string color_hex
        boolean is_system
        int sort_order
    }

    RULES {
        uuid id PK
        string merchant_pattern
        uuid category_id FK
        int priority
        boolean is_active
        timestamptz created_at
    }

    BUDGETS {
        uuid id PK
        uuid category_id FK
        int64 limit_amount_minor
        int month_jalali
        int year_jalali
        boolean alert_80_sent
        boolean alert_100_sent
    }

    CRYPTO_WALLETS {
        uuid id PK
        string chain_type
        string public_address
        string label
        timestamptz last_synced_at
    }

    CRYPTO_ASSETS {
        uuid id PK
        uuid wallet_id FK
        string symbol
        string balance_raw
        int64 price_irr_minor
        int64 value_irr_minor
        boolean is_stale
        timestamptz updated_at
    }

    SPACES {
        uuid id PK
        string name
        string description
        string invite_code
        timestamptz created_at
    }

    SPACE_MEMBERS {
        uuid id PK
        uuid space_id FK
        string member_name
        string phone_number
        string role
    }

    SPACE_EXPENSES {
        uuid id PK
        uuid space_id FK
        uuid paid_by_member_id FK
        int64 total_amount_minor
        string description
        string split_type
        jsonb split_details
        timestamptz expense_time
    }

    SETTLEMENTS {
        uuid id PK
        uuid space_id FK
        uuid from_member_id FK
        uuid to_member_id FK
        int64 amount_minor
        boolean is_settled
        timestamptz settled_at
    }
```

### Table Definitions

#### 1. `accounts`
Stores discovered and manually created financial accounts (cards, bank accounts, cash wallets).
- `id` (UUIDv7, PK)
- `bank_name` (VARCHAR(64), e.g. "MELLAT", "BLUBANK", "CASH")
- `account_number_masked` (VARCHAR(32), e.g. "6037-****-****-1234")
- `card_last4` (VARCHAR(4), indexable, nullable)
- `nickname` (VARCHAR(64), nullable)
- `color_hex` (VARCHAR(7), e.g. "#FF5722")
- `initial_balance_minor` (INT64, default 0, Rials)
- `current_balance_minor` (INT64, default 0, Rials)
- `created_at` (TIMESTAMPTZ, default NOW())
- `updated_at` (TIMESTAMPTZ, default NOW())

#### 2. `transactions`
The core financial ledger record.
- `id` (UUIDv7, PK)
- `account_id` (UUIDv7, FK `accounts.id`, nullable for unlinked entries)
- `category_id` (UUIDv7, FK `categories.id`, nullable if needs_review)
- `direction` (VARCHAR(16), Enum: `DEBIT`, `CREDIT`)
- `amount_minor` (INT64, strictly positive minor units in Rials)
- `currency` (VARCHAR(3), default `IRR`)
- `merchant_name` (VARCHAR(128), normalized merchant name)
- `merchant_raw` (VARCHAR(256), scrubbed text snippet)
- `transaction_time` (TIMESTAMPTZ, transaction occurrence time)
- `source` (VARCHAR(32), Enum: `SMS`, `NOTIFICATION`, `MANUAL`)
- `status` (VARCHAR(32), Enum: `CONFIRMED`, `NEEDS_REVIEW`, `INTERNAL_TRANSFER`, `SPLIT`)
- `transfer_group_id` (UUIDv7, nullable, links matching debit and credit transfers)
- `calibrated_confidence` (FLOAT4, range 0.0 to 1.0)
- `prediction_provenance` (JSONB, e.g. `{"level": "L3_KNN", "model_id": "multilingual-e5-small", "score": 0.88}`)
- `notes` (TEXT, user custom notes, nullable)
- `is_business` (BOOLEAN, default FALSE)
- `created_at` (TIMESTAMPTZ, default NOW())
- `updated_at` (TIMESTAMPTZ, default NOW())

#### 3. `transaction_splits`
Stores itemized category divisions of a single parent transaction.
- `id` (UUIDv7, PK)
- `transaction_id` (UUIDv7, FK `transactions.id` ON DELETE CASCADE)
- `category_id` (UUIDv7, FK `categories.id`)
- `amount_minor` (INT64, strictly positive minor units in Rials)
- `note` (VARCHAR(128), nullable)
- `created_at` (TIMESTAMPTZ, default NOW())
- **Constraint**: `SUM(transaction_splits.amount_minor) == parent.amount_minor`.

#### 4. `categories`
Two-level hierarchical spending and income taxonomy.
- `id` (UUIDv7, PK)
- `parent_id` (UUIDv7, FK `categories.id`, nullable for top-level root categories)
- `name_fa` (VARCHAR(64), Persian display name e.g. "خوراک و رستوران")
- `name_en` (VARCHAR(64), English key e.g. "Food & Dining")
- `icon_name` (VARCHAR(32), Material icon identifier)
- `color_hex` (VARCHAR(7), e.g. "#4CAF50")
- `is_system` (BOOLEAN, default TRUE, system default categories cannot be deleted)
- `sort_order` (INT, default 0)

#### 5. `rules`
User-defined or auto-learned merchant category mapping rules (L0).
- `id` (UUIDv7, PK)
- `merchant_pattern` (VARCHAR(128), normalized merchant match string)
- `category_id` (UUIDv7, FK `categories.id`)
- `priority` (INT, default 100)
- `is_active` (BOOLEAN, default TRUE)
- `created_at` (TIMESTAMPTZ, default NOW())

#### 6. `budgets`
Monthly category limit tracking.
- `id` (UUIDv7, PK)
- `category_id` (UUIDv7, FK `categories.id`)
- `limit_amount_minor` (INT64, minor units in Rials)
- `month_jalali` (INT, 1 to 12)
- `year_jalali` (INT, e.g. 1405)
- `alert_80_sent` (BOOLEAN, default FALSE)
- `alert_100_sent` (BOOLEAN, default FALSE)

#### 7. `crypto_wallets`
Tracked read-only public addresses.
- `id` (UUIDv7, PK)
- `chain_type` (VARCHAR(32), Enum: `EVM`, `BITCOIN`, `TRON`)
- `public_address` (VARCHAR(128), indexable)
- `label` (VARCHAR(64), e.g. "My ColdCard", "Binance Deposit")
- `last_synced_at` (TIMESTAMPTZ, nullable)

#### 8. `crypto_assets`
Real-time token and coin balances discovered on tracked wallets.
- `id` (UUIDv7, PK)
- `wallet_id` (UUIDv7, FK `crypto_wallets.id` ON DELETE CASCADE)
- `symbol` (VARCHAR(16), e.g. "BTC", "ETH", "USDT")
- `balance_raw` (VARCHAR(64), exact string balance from blockchain explorer)
- `price_irr_minor` (INT64, current token price in Rials minor units)
- `value_irr_minor` (INT64, balance * price in Rials minor units)
- `is_stale` (BOOLEAN, default FALSE)
- `updated_at` (TIMESTAMPTZ, default NOW())

#### 9. `spaces` & `space_members`
Collaborative shared financial spaces.
- `spaces.id` (UUIDv7, PK)
- `spaces.name` (VARCHAR(64))
- `spaces.description` (VARCHAR(256), nullable)
- `spaces.invite_code` (VARCHAR(16), unique)
- `space_members.id` (UUIDv7, PK)
- `space_members.space_id` (UUIDv7, FK `spaces.id`)
- `space_members.member_name` (VARCHAR(64))
- `space_members.phone_number` (VARCHAR(16), nullable)
- `space_members.role` (VARCHAR(16), Enum: `OWNER`, `MEMBER`)

#### 10. `space_expenses` & `settlements`
Shared bills, split allocations, and debt clearing.
- `space_expenses.id` (UUIDv7, PK)
- `space_expenses.space_id` (UUIDv7, FK `spaces.id`)
- `space_expenses.paid_by_member_id` (UUIDv7, FK `space_members.id`)
- `space_expenses.total_amount_minor` (INT64)
- `space_expenses.description` (VARCHAR(128))
- `space_expenses.split_type` (VARCHAR(16), Enum: `EQUAL`, `EXACT`, `PERCENTAGE`)
- `space_expenses.split_details` (JSONB, array of `{member_id, amount_minor}`)
- `settlements.id` (UUIDv7, PK)
- `settlements.space_id` (UUIDv7, FK `spaces.id`)
- `settlements.from_member_id` (UUIDv7, FK `space_members.id`)
- `settlements.to_member_id` (UUIDv7, FK `space_members.id`)
- `settlements.amount_minor` (INT64)
- `settlements.is_settled` (BOOLEAN, default FALSE)
- `settlements.settled_at` (TIMESTAMPTZ, nullable)

#### 11. Backend Server-Only Tables (`core` Schema)
- `users`: User identity (`id UUIDv7`, `phone_number_hash`, `role Enum: USER/ADMIN`, `dek_encrypted`, `created_at`).
- `outbox_events`: Transactional outbox buffer (`event_id`, `topic`, `routing_key`, `payload JSONB`, `status Enum: PENDING/PUBLISHED/FAILED`).
- `processed_events`: Consumer idempotency record (`event_id`, `consumer_name`, `processed_at`).
- `template_bundles`: Versioned parser rules (`version INT`, `bundle_json JSONB`, `signature_ed25519 TEXT`, `published_at`).
- `unparsed_samples`: Consented masked skeletons for AI induction (`id`, `sender_id`, `skeleton_masked`, `created_at`).

---

## 6. Course Grading Rubric Alignment Matrix

This specification formally binds the development scope to the **Master Metrics & Track Rubric**, committing to **Mandatory Core + Bonus Tracks 1, 2, and 3**.

For the comprehensive, item-by-item scorecard tracking all 78 metrics, points, definitions of done, and verification artifacts, see the dedicated living document: [`docs/grading-rubric.md`](grading-rubric.md).

### Executive Summary of Target Metrics:
|---|---|:---:|:---:|---|
| **Mandatory Core** | Figma Prototype for All 15 Major Screens | 10 | `[design]` | Figma project link in `README.md` with interactive prototype |
| **Mandatory Core** | Role-Based Access Control (RBAC) | 8 | `[back]` | Admin vs User JWT claims, 403 enforcement tests in `core-api` |
| **Mandatory Core** | Software Architecture & C4 Models | 13 | `[back]` | Diagrams in `docs/architecture/architecture.md` |
| **Mandatory Core** | Live OpenAPI 3.1 & Swagger Documentation | 7 | `[back]` | `services/core/api/openapi.yaml` with Swagger UI endpoint |
| **Mandatory Core** | VPS Provisioning & Linux Security | 6 | `[devops]` | Server setup script, non-root sudo user, SSH key-only access |
| **Mandatory Core** | CI/CD Pipeline Automation | 6 | `[devops]` | GitHub Actions running linting, tests, and build on PR |
| **Mandatory Core** | Unit & Integration Testing (Backend + Mobile) | 20 | `[back]`/`[front]` | `go test` and `flutter test` coverage reports ($\ge 75\%$) |
| **Mandatory Core** | Dockerization & Docker Compose | 8 | `[devops]` | `docker-compose.yml` orchestrating Postgres, Redis, RMQ, Core, AI |
| **Mandatory Core** | Structured Logging & Error Tracking | 9 | `[devops]`/`[back]` | `log/slog` JSON logs with Sentry integration and correlation IDs |
| **Track 1: Cloud Infra** | Kubernetes Container Orchestration | 15 | `[devops]` | Helm charts in `deploy/helm/` running $\ge 2$ replicas on K8s |
| **Track 1: Cloud Infra** | Resource Monitoring with Prometheus & Grafana | 8 | `[devops]` | Grafana dashboards for API RPS, latencies, and worker queues |
| **Track 1: Cloud Infra** | Centralized Logging with Loki / Promtail | 4 | `[devops]` | Log aggregation stream accessible via Grafana |
| **Track 1: Cloud Infra** | Automated PostgreSQL Scheduled Backup | 4 | `[devops]` | Daily cron script dumping encrypted Postgres backups to S3 |
| **Track 2: High-Performance** | Asynchronous RabbitMQ Messaging & Outbox | 8 | `[back]` | Transactional outbox relay in `core-worker` with retry queues |
| **Track 2: High-Performance** | Backend Performance Baseline & Optimization | 23 | `[back]` | Load testing report (k6 / vegeta), singleflight caching |
| **Track 2: High-Performance** | Contingent Design Patterns | 10 | `[back]` | Clean Architecture, UnitOfWork, RepositoryFactory, Strategy |
| **Track 3: Applied AI** | RAG (Retrieval Augmented Generation) | 10 | `[ai]` | Merchant retrieval via `pgvector` HNSW into LLM prompt |
| **Track 3: Applied AI** | Semantic Search & Embeddings | 8 | `[ai]` | multilingual-e5-small multilingual sentence embeddings for Iranian merchants |
| **Track 3: Applied AI** | Core AI Feature (Hybrid Cascade) | 8 | `[ai]` | 4-tier categorization cascade with calibrated confidence |

---

## 7. Delivery Roadmap & Milestones

- **Sprint 1 (Foundations & Specs)**: Ratify Constitution, Backend Architecture, and Master Scope (This Document); complete Figma Prototype for all 15 screens; Docker Compose baseline.
- **Sprint 2 (Core Pipeline & Local-First Ingestion)**: Native Android SMS/Notification capture; local template parser with committed bank fixtures; SQLite/Drift schema; Core Go API auth & outbox.
- **Sprint 3 (AI Cascade & Crypto Integration)**: Python AI gRPC service with `pgvector` kNN and LLM gateway; Mobile Review Queue bottom-sheet; read-only crypto balance fetchers.
- **Sprint 4 (Shared Spaces & Cloud Sync)**: Shared spaces bill splitting; opt-in encrypted replica sync with UUIDv7; Web Admin Portal for template management.
- **Sprint 5 (Hardening, Verification & Evaluation)**: Load testing, k6 benchmarks; Prometheus/Grafana and Loki deployment on Kubernetes; final rubric compliance audit.
