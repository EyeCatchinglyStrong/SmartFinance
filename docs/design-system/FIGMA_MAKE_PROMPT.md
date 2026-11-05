# Master Figma AI & "Make Designs" Prompts: SmartFinance

> **File:** `docs/design-system/FIGMA_MAKE_PROMPT.md`  
> **Character Constraint Notice:** The Figma AI "Make Designs" text box enforces an input limit of **~1,200 to 1,300 characters** (~180 words).  
> **Architecture:** 7 Modular 1-Shot Prompts (each strictly **< 1,200 characters**) covering the full UI Kit, 16 Mobile Screens (`S01`–`S16`), 10 Modals (`M01`–`M10`), 3 Admin Dashboards (`A01`–`A03`), and the Prototyping Graph.

---

## 🚀 How to Use in Figma
Figma AI generates 2–4 cohesive screens per prompt. Copy and paste each prompt below into Figma's **"Make Designs"** input field one by one:

1. **Prompt 1**: Generates the complete **Component Library & UI Primitives** (Buttons, Inputs, Stamps, Ledger Rows, Nav Tape).
2. **Prompt 2**: Generates **Core App Flow** (`S01` Splash, `S02` Dashboard, `S03` Review Queue, `S16` Login/OTP).
3. **Prompt 3**: Generates **Ledger & Accounts** (`S04` Ledger, `S05` Split Detail, `S06` Manual Entry, `S07` Bank Cards).
4. **Prompt 4**: Generates **Crypto & Social Spaces** (`S08` Crypto Portfolio, `S09` QR Scanner, `S11` Spaces, `S12` Bill Splitter).
5. **Prompt 5**: Generates **Budget, Analytics & Security** (`S10` Budget Limits, `S13` Reports, `S14` Settings, `S15` Privacy Audit).
6. **Prompt 6**: Generates **Interactive Modals & Sheets** (`M01` Category Sheet, `M02` Shred Dialog, `M04` PIN Pad, `M06` Filter Sheet, `M09` Add Card).
7. **Prompt 7**: Generates **Desktop Web Admin Portal** (`A01` Operator Login, `A02` Template Studio, `A03` Metrics Dashboard).

---

### Prompt 1: Component Library & Design System UI Kit
*(1,189 characters · Fits Figma text box)*

```text
Design system UI Kit for Iranian personal finance app 'SmartFinance'. Persian RTL (IBM Plex Sans Arabic + Persian numerals).
Style: Thermal POS receipt slips on dark desk #2A2926, paper slip #F3F1EA, carbon ink #1E1E1A, sharp 0px corners, 1px dotted leader lines, 8px zig-zag tear edge (#zb), rotated stamps (-3°).
Colors: Income #1F7A4D, Transfer #0E7C86, Crypto #A8480A, Recurring #6A3FA0, AI Blue #2A3F9E, Red #B3261E, Caution #F6EBB4.

Components (auto-layout & variants):
1. Button: Primary (solid #1E1E1A, white text), Secondary (outline 2px), Ghost (dotted underline), Danger (red #B3261E), Stamp Action (paper tint, 3px double border). Sizes: L 56px, M 44px, S 32px. States: Default, Hover, Pressed, Disabled.
2. InputField: Text, Search, Currency (Persian digits + تومان), OTP 48x48 mono box, Masked Card 4x4.
3. StampSeal: Rotated badges (-3°): [فقط‌خواندنی], [پیشنهاد هوشمند], [۱۰۰٪ محلی], [طلبکارید].
4. LedgerRow: Icon + merchant + 1px dotted leader line + tabular amount (-۳۴۰,۰۰۰ت / +۶۵,۰۰۰,۰۰۰ت).
5. ReviewCard: Caution yellow #F6EBB4, dashed blue border, AI suggestion stamp, 4 buttons.
6. BottomNavTape: 64px docked paper tape ([داشبورد], [تراکنش‌ها], [بودجه], [رمزارز]).
```

---

### Prompt 2: Core Onboarding, Dashboard & Auth Flows (`S01`, `S02`, `S03`, `S16`)
*(1,158 characters · Fits Figma text box)*

```text
Mobile personal finance screens for 'SmartFinance'. Persian RTL (IBM Plex Sans Arabic). POS receipt slip #F3F1EA on dark desk #2A2926, sharp 0px corners, 1px dotted leader lines, bottom barcode, 8px zig-zag tear.

Generate 4 linked 420px screens:
1. S01_Splash_Permissions: Header 'اسکناس' [نسخه ۱.۰ - ۱۰۰٪ آفلاین], vault illustration 'اطلاعات بانکی هرگز از دستگاه خارج نمی‌شود', 3 value points, primary button 'شروع و اعطای مجوز پیامک', link 'ورود یا بازیابی ابری' -> S16, button 'حالت دستی' -> S02.
2. S02_Dashboard: Top bar ([تومان/ریال], bell, lock), Net worth #F4DE6B ('۲۸۴,۵۵۰,۰۰۰ تومان'), AI Review banner #F6EBB4 ('۳ تراکنش جدید' -> S03), bank card ('۲۱۰,۳۰۰,۰۰۰ت'), crypto card ('۷۴,۲۵۰,۰۰۰ت'), 5 ledger rows with dotted leader lines, docked bottom nav.
3. S03_Review_Queue: Header '← داشبورد' -> S02, 3 triage cards (کافه فردوسی -۲۱۵,۰۰۰ت [پیشنهاد: کافه ۷۴%]), buttons: تأیید, تغییر دسته, تفکیک, نادیده گرفتن. Full-width button 'تأیید همه موارد' -> S02.
4. S16_Auth_OTP: Header 'ورود به حساب', phone ۰۹۱۲۳۴۵۶۷۸۹, channel toggle [SMS]/[بله], 5 OTP boxes [۴][۲][۹][۰][۱], timer '۰۰:۵۴', primary 'تأیید و ورود' -> S02, link 'ورود مهمان آفلاین' -> S02.
```

---

### Prompt 3: Ledger History, Splitter & Card Manager (`S04`, `S05`, `S06`, `S07`)
*(1,196 characters · Fits Figma text box)*

```text
Mobile finance screens for 'SmartFinance'. Persian RTL (IBM Plex Sans Arabic). POS receipt slip #F3F1EA on dark desk #2A2926, 0px radius, 1px dotted leader lines.

Generate 4 linked 420px screens:
1. S04_Ledger_History: Search input, button 'فیلتر پیشرفته', chips [این ماه], [همه کارت‌ها]. Date groups: ۱۴ آبان (هایپراستار -۱,۴۵۰,۰۰۰ت, بنزین -۱۵۰,۰۰۰ت), ۱۳ آبان (داروخانه -۲۸۰,۰۰۰ت). Rows click to S05. FAB '+' 'ثبت دستی' -> S06. Docked bottom nav.
2. S05_Transaction_Detail_Split: Back '← دفتر کل' -> S04. Amount '-۱,۴۵۰,۰۰۰ تومان' (هایپراستار ارم, ملت ۴۵۶۷). Account row 'ملت حقوق' [تغییر], category 'خواربار' [ویرایش]. Split items: ۱. مواد غذایی ۹۵۰,۰۰۰ت, ۲. شوینده ۵۰۰,۰۰۰ت. Tags [شخصی]/[کاری]. Note area. Button 'ذخیره' -> S04, red link 'حذف تراکنش'.
3. S06_Manual_Entry: Back '← بستن' -> S02. Toggle [هزینه]/[درآمد]/[انتقال]. Big tabular display '۴۵۰,۰۰۰ تومان'. Account row 'کیف پول نقد', category chip 'کافه', Jalali date, note. Button 'ثبت در دفتر کل' -> S04.
4. S07_Accounts_Cards: Back '← داشبورد' -> S02. Bank slips: Mellat [کارت حقوق] ۶۰۳۷-۹۹**-****-۴۵۶۷ (۸۴,۲۰۰,۰۰۰ت), Saman [روزمره] (۱۲۶,۱۰۰,۰۰۰ت), Cash wallet (۲,۵۰۰,۰۰۰ت). Links 'ویرایش نام', 'گردش حساب'. Button '+ افزودن کارت'.
```

---

### Prompt 4: Crypto Portfolio & Shared Spaces (`S08`, `S09`, `S11`, `S12`)
*(1,187 characters · Fits Figma text box)*

```text
Mobile finance screens for 'SmartFinance'. Persian RTL (IBM Plex Sans Arabic). POS receipt slip #F3F1EA on dark desk #2A2926, 0px radius, 1px dotted leader lines.

Generate 4 linked 420px screens:
1. S08_Crypto_Portfolio: Header 'پرتفوی دارایی‌های دیجیتال' [نظارت فقط‌خواندنی INV-8]. Total '۷۴,۲۵۰,۰۰۰ تومان' ($1,060, +۳.۸٪). Holdings: Bitcoin ۰.۰۱۴ BTC (۵۲,۸۰۰,۰۰۰ت), Ethereum ۰.۱۲ ETH (۱۸,۲۰۰,۰۰۰ت), Tether ۴۵.۰۰ USDT. Wallets: EVM 0x71C..., Tron TJv9... Button '+ افزودن آدرس ولت (QR)' -> S09. Docked nav.
2. S09_Add_Crypto_Address: Back '← بازگشت' -> S08. Network pills [EVM]/[Bitcoin]/[Tron]. 240x240 dark camera viewfinder with corner ticks and scanning laser line. Address input with 'Paste'. Guarantee seal INV-8. Buttons: 'تأیید و افزودن' -> S08, 'انصراف' -> S08.
3. S11_Shared_Spaces: Back '← داشبورد' -> S02. Spaces: 'سفر شمال' ۱۴,۸۰۰,۰۰۰ت [+۲,۳۵۰,۰۰۰ت طلبکارید green], 'خانه' [-۸۲۰,۰۰۰ت بدهکارید red]. Button 'ورود و تسویه' -> S12. Buttons '+ فضای جدید', 'کد دعوت'.
4. S12_Space_Detail_Splitter: Back '← فضاهای اشتراکی' -> S11, 'سفر شمال'. Settlement plan: 'علی ۸۵۰,۰۰۰ت به شما پرداخت کند', 'رضا ۱,۵۰۰,۰۰۰ت'. Expenses: ویلا ۸,۰۰۰,۰۰۰ت, رستوران ۲,۴۰۰,۰۰۰ت. Button '+ ثبت هزینه'.
```

---

### Prompt 5: Budget Limits, Analytics & Security (`S10`, `S13`, `S14`, `S15`)
*(1,191 characters · Fits Figma text box)*

```text
Mobile finance screens for 'SmartFinance'. Persian RTL (IBM Plex Sans Arabic). POS receipt slip #F3F1EA on dark desk #2A2926, 0px radius, 1px dotted leader lines.

Generate 4 linked 420px screens:
1. S10_Budget_Limits: Month 'آبان ۱۴۰۳'. Total budget ۱۸,۰۰۰,۰۰۰ت, spent ۱۱,۴۰۰,۰۰۰ت (۶۳%) with 80% mark. Category cards: خواربار (۸۰% زرد), کافه (۱۲۰% قرمز هشدار), بنزین (۴۲% سبز). Subscriptions: اینترنت آسیاتک ۲۸۰,۰۰۰ت, فیلیمو ۱۵۰,۰۰۰ت. Button '+ بودجه جدید'. Docked nav.
2. S13_Analytics_Reports: Back '← داشبورد' -> S02. Tabs [هفتگی]/[ماهانه]/[سالانه]. Donut chart: ۴۲٪ خوراک, ۲۴٪ کافه, ۱۸٪ سفر, ۱۶٪ سایر. Month bar trend (مهر vs آبان). Export buttons: Excel (.xlsx), Backup JSON, Print PDF.
3. S14_Settings_Security: Back '← داشبورد' -> S02. Rows: قفل ورود (PIN/بیومتریک) Toggle ON, تغییر پین, قفل خودکار 'بلافاصله', واحد پول [تومان/ریال], تقویم [جلالی]. Cloud sync 'فعال (۰۹۱۲۳۴۵۶۷۸۹)' [همگام‌سازی فوری], link 'شفافیت و امحای کامل' -> S15.
4. S15_Privacy_Audit_Shredding: Back '← تنظیمات' -> S14. Badges [INV-1 بدون خروج SMS], [INV-2 پالایشگر PII], [INV-3 پایگاه داده AES-256]. Live scrubber inspector (raw masked SMS vs scrubbed JSON). DB stats 4.2MB. Button 'امحای رمزی Crypto-Shredding' (red).
```

---

### Prompt 6: Interactive Bottom Sheets & Modals (`M01`, `M02`, `M04`, `M06`, `M09`)
*(1,035 characters · Fits Figma text box)*

```text
Interactive modals/bottom sheets for 'SmartFinance'. Persian RTL (IBM Plex Sans Arabic). POS receipt slip #F3F1EA on dark scrim rgba(42,41,38,0.75), 0px radius, 36x4px drag handle.

Generate 5 overlays (420px width):
1. M01_Category_Picker_Modal: Drag handle, search, icon grid: روزمره (خواربار, کافه, اسنپ), منزل (قبوض, اجاره), درمان (داروخانه), درآمد (حقوق, سود). Button 'تأیید دسته‌بندی'.
2. M02_Crypto_Shred_Dialog: 3px red border, stamp [امحای دائمی]. Checklist: wipe AES-256 key, purge cloud replica. Confirmation input 'حذف کامل'. Buttons: 'بله، نابود کن', 'انصراف'.
3. M04_App_Lock_Modal: Padlock icon, 4-dot indicators [●][●][●][○], 3x4 receipt numeric keypad (۱-۹, ۰, پاک کردن, اثر انگشت).
4. M06_Ledger_Filter_Modal: Jalali date presets, type [همه]/[هزینه]/[درآمد], bank cards multi-select, amount range slider. Button 'اعمال فیلترها'.
5. M09_Add_Card_Modal: Live card preview with auto bank logo upon BIN, 16-digit card input ۶۰۳۷ ۹۹۱۸ ۴۵۶۷ ۱۲۳۴, nickname 'کارت حقوق', initial balance. Buttons: 'ذخیره کارت', 'انصراف'.
```

---

### Prompt 7: Web Admin Portal (`A01`, `A02`, `A03`)
*(968 characters · Fits Figma text box)*

```text
Web Admin Portal for 'SmartFinance' (Iranian Personal Finance). Persian RTL (IBM Plex Sans Arabic). 1440x900px desktop on dark desk #2A2926, 0px radius, 2px borders, thermal receipt styling.

Generate 3 linked desktop screens:
1. A01_Admin_Login: Centered 480px paper slip. Operator email operator@smartfinance.ir, password, 6-digit TOTP [8][4][2][1][0][9], INV-9 data isolation banner (no access to user financial data). Primary button 'ورود به پنل' -> A02.
2. A02_Parser_Studio: Sidebar bank templates (Mellat v2.4 99.4%, Saman v3.1 98.9%, Sepah v1.3). Split view: Regex diff inspector vs Masked skeletons cluster. Actions: 'اجرای ۴۲۰ تست CI' (420 passed), 'امضای دیجیتال و انتشار Ed25519' -> A03.
3. A03_Metrics_Dashboard: Top bar 'شاخص‌های هوش مصنوعی'. 4 KPI tiles: ۹۴.۲٪ calibrated confidence, ۲۴ms p95 latency, ۸۶.۵٪ local offline rate, $0.42 token cost. Cascade bar (L0 42%, L1 28%, L2 19%, L3 11%). Reliability calibration curve. INV-9 privacy footer -> A02.
```

---

## 🔗 Prototyping Connections Quick Checklist
In Figma's **Prototype** tab, connect the frames with one click per arrow:
- **`S01`**: 'شروع' & 'حالت دستی' ➔ `S02`; 'ورود ابری' ➔ `S16`.
- **`S16`**: 'تأیید و ورود' & 'ورود مهمان' ➔ `S02`; 'بازگشت' ➔ `S01`.
- **`S02` (Dashboard)**: Banner ➔ `S03`; Cards ➔ `S07` & `S08`; Ledger rows ➔ `S05`; 'مشاهده همه' ➔ `S04`.
  - Bottom Nav: `[تراکنش‌ها]` ➔ `S04`, `[بودجه]` ➔ `S10`, `[رمزارز]` ➔ `S08`.
- **`S03`**: 'تأیید همه' & 'بازگشت' ➔ `S02`; 'تفکیک' ➔ `S05`.
- **`S04` (Ledger)**: Rows ➔ `S05`; FAB `+` ➔ `S06`.
- **`S05` (Detail)**: 'ذخیره' ➔ `S04`; 'حذف' ➔ Open `M07` or `S04`.
- **`S06` (Manual)**: 'ثبت' ➔ `S04`; 'بستن' ➔ `S02`.
- **`S07` (Cards)**: 'گردش' ➔ `S04`; 'بازگشت' ➔ `S02`.
- **`S08` (Crypto)**: `+ آدرس QR` ➔ `S09`; 'بازگشت' ➔ `S02`.
- **`S09`**: 'تأیید' & 'انصراف' ➔ `S08`.
- **`S11` (Spaces)**: 'ورود و تسویه' ➔ `S12`.
- **`S14` (Settings)**: 'تغییر شماره' ➔ `S16`; 'ممیزی' ➔ `S15`.
- **`S15` (Privacy)**: 'Crypto-Shredding' ➔ Open `M02` ➔ 'بله نابود کن' ➔ `S01`.
- **Admin**: `A01` ➔ `A02` ➔ `A03` ➔ `A02`.
