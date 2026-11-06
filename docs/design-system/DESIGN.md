# Receipt Design System (سیستم طراحی رسید)
SmartFinance Design System Specification · Version 1.0

## Core Metaphor & Design Principles
- **Metaphor**: Ink on paper ("جوهر روی کاغذ؛ هر ردیف یک قلم، هر رنگ یک مُهر").
- **Physical Feel**: Cash register / POS paper slip with a zig-zag serrated edge (8px tear). Sharp borders (0px radius).
- **Three Golden Rules**:
  1. Everything is a row / ledger item (همه‌چیز یک ردیف است).
  2. Color is applied like a stamp or ink seal, never heavy background washes (رنگ مثل مُهر استفاده می‌شود).
  3. Print the truth: exact amount, data source, and AI confidence level (حقیقت را چاپ کن: مبلغ، منبع، اطمینان).
- **Strict Invariant**: Never include "شماره برگ" (sheet/page numbers) or current print dates ("تاریخ") on top of pages/receipts. Keep headers focused cleanly on the application identity and financial state.

## Typography (فونت و نوشتار)
- **Primary Font**: `IBM Plex Sans Arabic` for all UI text, Persian labels, and headings.
  - Display: 48px / 56px line-height, Weight 700 (نمایشی)
  - Title 1: 32px / 40px line-height, Weight 700 (عنوان ۱)
  - Title 2: 24px / 32px line-height, Weight 600 (عنوان ۲)
  - Title 3: 18px / 28px line-height, Weight 600 (عنوان ۳)
  - Body Large: 16px / 26px line-height, Weight 400 (متن بزرگ)
  - Body: 14px / 22px line-height, Weight 400 (متن اصلی)
  - Caption: 12px / 18px line-height, Weight 500 (توضیح)
  - Label: 12px, Weight 600 (برچسب)
  - Currency / Numbers: Tabular numbers (`font-variant-numeric: tabular-nums`), Persian numerals, Weight 700.
- **Monospace Font**: `IBM Plex Mono` (LTR) for wallet addresses, hashes, OTP codes, and scrubbed data tokens.
- **Rule**: Never adjust letter-spacing on Arabic/Persian text as it breaks cursive script ligatures.

## Color Palette (رنگ‌ها)
### Paper & Ink (کاغذ و جوهر)
- **Paper (Background)**: `#F3F1EA` (Warm thermal paper texture)
- **Ink (Text & Primary)**: `#1E1E1A` (Deep carbon ink)
- **Faded Ink (Secondary Text & Borders)**: `#5E5D53` (Muted stamp/ink)
- **Desk / Surface (Container Background)**: `#2A2926` (Dark walnut desk)

### Stamp Inks (جوهر مُهر)
- **Green (Income / Safe)**: `#1F7A4D` (Light tint: `#E3EFDF`, Text: `#14543A`)
- **Teal (Transfers)**: `#0E7C86` (Light tint: `#DDEFF0`, Text: `#0A5A62`)
- **Amber (Crypto / Warning)**: `#A8480A` (Light tint: `#F7E7D6`, Text: `#7A3406`)
- **Purple (Emphasis / Recurring)**: `#6A3FA0` (Light tint: `#ECE4F4`, Text: `#4D2A78`)
- **Blue (AI Intelligence)**: `#2A3F9E` (Light tint: `#E4E8F6`, Text: `#1F2F78`)
- **Red (Danger / Rejected)**: `#B3261E` (Light tint: `#F8E1DE`, Text: `#8A1F18`)

### Highlighter / Marker (ماژیک)
- **Yellow (Key Total / Highlight)**: `#F4DE6B`
- **Soft Yellow (Review Banner / Caution)**: `#F6EBB4`

## Spacing & Grid (شبکه و فاصله‌گذاری)
- Base unit: 4px scale (4, 8, 12, 16, 20, 24, 32, 48, 64px)
- Mobile layout: 4 columns, 16px margin, 12px gutter.
- Corners: Sharp 0px border-radius everywhere. Paper slips have an 8px zigzag bottom edge (`#zb` pattern).
- Dividers:
  - Section separator: 1px dashed `#1E1E1A`
  - Name-to-amount leader line: 1px dotted `#1E1E1A` (opacity 0.55)
  - Ledger total / button: 2px solid `#1E1E1A`
  - Stamp / Official seal: 3px double `#1E1E1A` (or status color)

## Key Components
1. **Buttons**: Sharp borders (2px solid), min-height 44px (medium) / 56px (large full-width bottom bar).
2. **Transaction Ledger Row**: Merchant name + category badge on right, dotted guide line in middle, amount in tabular digits on left (`-۲۸۴,۰۰۰`), subtitle with bank, time, and account tag.
3. **Review Card**: Dashed border (`2px dashed #2A3F9E`), `#F6EBB4` background, action button for low-confidence AI transactions.
4. **Stamps**: Rotated double-bordered badges (`3px double`, -6deg to +5deg) for "فقط‌خواندنی" (Read-only), "رد شد" (Rejected), "پیشنهاد هوشمند" (Smart Suggestion).
5. **Bottom Navigation**: Receipt tape style with inverse active print (`[ داشبورد ]`, `[ تراکنش‌ها ]`, `[ بودجه ]`, `[ رمزارز ]`).

## Interactive Mock Prototype & Navigation Architecture
All mock screens (`s01`–`s16`) and interactive bottom sheets / modals (`m01`–`m10`) are fully linked as a zero-dependency clickable prototype.
- **Docked Receipt Navigation Bar**: Links the 4 primary tabs: Dashboard (`s02`), Ledger (`s04`), Budget (`s10`), and Crypto (`s08`).
- **Secondary & Modal Triggers**:
  - Onboarding & Auth: `s01` (Splash) ↔ `s16` (Login/Signup OTP) ↔ `m03` (SMS Permission Rationale) ↔ `s02` (Dashboard).
  - Security & Notifications: `s02` ↔ `m04` (PIN App Lock) & `m05` (In-App Notifications).
  - Ledger & Triage: `s02` ↔ `s03` (Review Queue) & `s04` (Ledger) ↔ `m06` (Filters) ↔ `s05` (Transaction Detail) ↔ `m01` (Category Picker), `m07` (Delete Confirm), `m08` (Account Picker).
  - Accounts & Wallets: `s02` ↔ `s07` (Cards) ↔ `m09` (Add/Edit Card) & `s04` (Ledger Filter).
  - Crypto: `s02` ↔ `s08` (Portfolio) ↔ `s09` (Add Address QR) & `m10` (Asset Detail Sheet).
  - Shared Spaces: `s02` ↔ `s11` (Spaces Overview) ↔ `s12` (Splitter & Settlements).
  - Settings & Privacy: `s02` ↔ `s14` (Settings) ↔ `s15` (Privacy Audit) ↔ `m02` (Crypto-Shredding) & `s16` (Cloud Sync Account).
