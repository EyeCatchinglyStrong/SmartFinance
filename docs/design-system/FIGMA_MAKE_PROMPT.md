# Master Figma Make Prompt: SmartFinance (Receipt Design System)

> **File:** `docs/design-system/FIGMA_MAKE_PROMPT.md`  
> **Target Tool:** Figma AI / Figma Make / AI Agent Design Importers  
> **System Architecture:** Component Library (UI Primitives & Variants), 16 Mobile Screens (`S01`–`S16`), 10 Interactive Overlays & Modals (`M01`–`M10`), and 3 Desktop Admin Dashboards (`A01`–`A03`)  
> **Interactive Prototyping Mode:** Enabled (Fully Wired Navigation Topology)

---

```text
You are an expert Principal Design Systems Architect and Senior Figma Specialist. 
Generate a comprehensive, production-grade Figma design file for "SmartFinance" (a Local-First Iranian Personal Finance Manager).

First, build the complete Design System UI Kit and Component Library on the canvas with auto-layout and property variants (Buttons, Inputs, Stamp Seals, Ledger Rows, Review Cards, Bank Slips, Bottom Nav, Progress Bars).
Next, build all 16 Mobile Screens, 10 Interactive Modals & Bottom Sheets, and 3 Desktop Web Admin Screens using these components.
Finally, wire all interactive prototyping connections between buttons, sheets, and pages into a fully functional prototype.

================================================================================
PART 1: GLOBAL DESIGN TOKENS & VISUAL FOUNDATIONS
================================================================================

1. METAPHOR & CORE AESTHETIC:
   - "جوهر روی کاغذ؛ هر ردیف یک قلم، هر رنگ یک مُهر" (Ink on paper; each row a line item, each color a stamp).
   - The UI mimics physical cash-register/POS thermal paper slips laid atop a dark desk surface.
   - Sharp 0px corners strictly enforced everywhere (`border-radius: 0px`). No rounded buttons, cards, or sheets.
   - Thermal slips have a 1px solid #1E1E1A border and an 8px zig-zag serrated tear edge at the bottom (`#zb` pattern).
   - Bottom thermal barcode stamp present on slips.
   - Respects Iranian localized privacy invariants: INV-1 (zero raw SMS egress), INV-2 (PII scrubbed), INV-3 (local-first SQLite/drift encrypted), INV-7 (minor unit Rial/Toman tabular arithmetic), INV-8 (crypto read-only).

2. COLOR PALETTE:
   - Canvas / Surface Background: #2A2926 (Dark walnut desk)
   - Thermal Paper Background: #F3F1EA (Warm paper slip texture)
   - Carbon Ink (Primary Text & Strong Borders): #1E1E1A
   - Muted Ink (Secondary Text, Guide Lines & Dividers): #5E5D53 (opacity 0.6–0.8)
   - Stamp Inks (Semantic Financial Seals):
     * Income / Positive: Stamp Ink #1F7A4D | Paper Tint #E3EFDF | Border #14543A (2px solid)
     * Transfer / Banking: Stamp Ink #0E7C86 | Paper Tint #DDEFF0 | Border #0A5A62
     * Crypto / Warning: Stamp Ink #A8480A | Paper Tint #F7E7D6 | Border #7A3406
     * Recurring / Subscriptions: Stamp Ink #6A3FA0 | Paper Tint #ECE4F4 | Border #4D2A78
     * AI Confidence / Intelligence: Stamp Ink #2A3F9E | Paper Tint #E4E8F6 | Border #1F2F78
     * Danger / Destructive / Shred: Stamp Ink #B3261E | Paper Tint #F8E1DE | Border #8A1F18
   - Highlighter Pens:
     * Bright Yellow Highlighter: #F4DE6B (Key net worth total & emphasize)
     * Soft Caution Yellow: #F6EBB4 (Review queue banner & pending items)

3. TYPOGRAPHY & TEXT SYSTEM:
   - Layout Direction: Right-to-Left (RTL `dir="rtl" lang="fa"`).
   - UI & Label Font: "IBM Plex Sans Arabic" (Weight 400 Regular, 500 Medium, 600 SemiBold, 700 Bold).
   - Numbers & Digits: Iranian Persian digits (`۰ ۱ ۲ ۳ ۴ ۵ ۶ ۷ ۸ ۹`) with `font-variant-numeric: tabular-nums` for perfect ledger alignment.
   - Monospace Font: "IBM Plex Mono" (LTR) for cryptocurrency public addresses, masked bank card numbers (`۶۰۳۷-****-****-۴۵۶۷`), OTP boxes, and scrubbed regex tokens.
   - Type Hierarchy:
     * Display: 36px / 44px Bold
     * Title 1: 24px / 32px Bold
     * Title 2: 20px / 28px SemiBold
     * Title 3: 16px / 24px SemiBold
     * Body Large: 15px / 24px Regular
     * Body: 13px / 20px Regular
     * Caption / Mono: 11px / 16px Medium
   - Invariant: Never adjust letter-spacing on Arabic/Persian text.

4. BORDERS, DIVIDERS & TEXTURE:
   - Section Separator: 1px dashed #1E1E1A.
   - Row Leader Line: Dotted leader line (1px dotted #1E1E1A, 50% opacity) bridging labels to amounts.
   - Stamp Badges: Rotated boxes (-4° to +4°) with 2px solid or 3px double borders.
   - Buttons: Sharp rectangular boxes with 2px solid #1E1E1A borders. Primary buttons use inverted black background with paper-white text.

================================================================================
PART 2: FIGMA COMPONENT LIBRARY & DESIGN SYSTEM SPECIFICATION (UI PRIMITIVES)
Before building the screens, generate this dedicated "Component Library" section
on the canvas with auto-layout, full property variants, and states.
================================================================================

1. COMPONENT SET: `Button`
   - Sharp 0px corners, 2px solid #1E1E1A border, IBM Plex Sans Arabic Bold.
   - Property `Variant`:
     * `Primary`: Background #1E1E1A (Solid carbon ink), Text #F3F1EA, Border 2px solid #1E1E1A.
     * `Secondary`: Background transparent, Text #1E1E1A, Border 2px solid #1E1E1A.
     * `Tertiary / Ghost`: Background transparent, Text #1E1E1A, Border none, 1px dotted underline.
     * `Danger`: Background #B3261E (Red ink), Text #F3F1EA, Border 2px solid #8A1F18.
     * `Danger Outline`: Background transparent, Text #B3261E, Border 2px solid #B3261E.
     * `Stamp Action`: Background #E4E8F6 (Paper tint), Text #1F2F78, Border 3px double #2A3F9E, Rotated -2°.
   - Property `Size`:
     * `Large`: Height 56px, Padding: 16px 24px, Font: 16px Bold (full-width mobile actions).
     * `Medium`: Height 44px, Padding: 10px 18px, Font: 14px SemiBold (standard in-card buttons).
     * `Small`: Height 32px, Padding: 6px 12px, Font: 12px Medium (triage & chip buttons).
     * `Icon-Only`: 44x44px or 32x32px square box with centered icon.
   - Property `State`:
     * `Default`: Standard sharp look.
     * `Hover`: Subtle 2px solid shadow offset (`2px 2px 0px #1E1E1A`).
     * `Pressed`: Inverted colors or 1px inset displacement.
     * `Disabled`: 40% opacity, 1px dashed border, cursor not-allowed.
   - Properties `LeadingIcon` & `TrailingIcon`: Boolean toggles for inline icons.

2. COMPONENT SET: `InputField`
   - Sharp 0px corners, 1px solid #1E1E1A border (2px on focus), Background #F3F1EA.
   - Property `Type`:
     * `Text`: Standard Persian text input with right-aligned placeholder.
     * `Search`: Leading search icon, placeholder "جستجو در نام فروشگاه، یادداشت یا مبلغ...".
     * `Currency / Tabular`: Tabular numeric input, LTR/RTL mixed with bold Persian digits and "تومان / ریال" fixed suffix.
     * `OTP Single Box`: 48px x 48px square box, centered 22px bold monospace digit (`IBM Plex Mono`).
     * `Masked Card Box`: 4 discrete 4-digit mono boxes with bank logo indicator.
     * `Textarea / Notes`: Multi-line 84px height box with 1px dashed border.
   - Property `State`:
     * `Empty / Default`: 1px solid #1E1E1A border, placeholder in #5E5D53.
     * `Filled`: Tabular dark ink text.
     * `Focused`: 2px solid #1E1E1A border with sharp focus outline.
     * `Error`: 2px solid #B3261E border, error caption beneath in red ink.
     * `Disabled`: Gray background tint, 1px dashed border.

3. COMPONENT SET: `StampSeal` (Physical Ink Stamp Badges)
   - Rotated double/solid bordered badge simulating physical ink stamps.
   - Property `Color`:
     * `Income / Green`: Tint #E3EFDF, Text #14543A, Border 2px solid #1F7A4D. Label: `[ درآمد ]`, `[ طلبکارید ]`.
     * `Transfer / Teal`: Tint #DDEFF0, Text #0A5A62, Border 2px solid #0E7C86. Label: `[ انتقال بین‌بانکی ]`.
     * `Crypto / Amber`: Tint #F7E7D6, Text #7A3406, Border 2px solid #A8480A. Label: `[ فقط‌خواندنی ]`.
     * `Recurring / Purple`: Tint #ECE4F4, Text #4D2A78, Border 2px solid #6A3FA0. Label: `[ اشتراک ماهانه ]`.
     * `AI Intelligence / Blue`: Tint #E4E8F6, Text #1F2F78, Border 3px double #2A3F9E. Label: `[ پیشنهاد هوشمند ۹۴٪ ]`.
     * `Danger / Red`: Tint #F8E1DE, Text #8A1F18, Border 2px solid #B3261E. Label: `[ حذف قطعی ]`, `[ بدهکارید ]`.
     * `Neutral / Carbon`: Tint #F3F1EA, Text #1E1E1A, Border 2px solid #1E1E1A. Label: `[ ۱۰۰٪ محلی و آفلاین ]`.
   - Property `Border`: `Double-3px`, `Solid-2px`, `Dashed-1px`.
   - Property `Rotation`: `-3°`, `0°`, `+3°`.

4. COMPONENT SET: `LedgerRow` (Transaction Row)
   - Auto-layout horizontal row (Width 380px, Padding: 10px 0, Border-bottom: 1px dashed #E5E0D5).
   - Layout Elements:
     * Right Side: Category icon badge (28x28px) + Column: Merchant name (14px SemiBold) + Subtitle (Bank name, card last-4, Jalali timestamp, note).
     * Center: Dotted Leader Line (1px dotted #1E1E1A, 40% opacity, flex-grow / fill horizontal container).
     * Left Side: Tabular Amount (15px Bold Persian tabular numerals) + Currency suffix.
   - Property `Type`:
     * `Expense`: Amount `-۳۴۰,۰۰۰ تومان` in carbon black or dark red ink.
     * `Income`: Amount `+۶۵,۰۰۰,۰۰۰ تومان` in dark green ink with green stamp tag.
     * `Transfer`: Amount `۱۵,۰۰۰,۰۰۰ تومان` in teal ink with transfer icon.
     * `Split Parent`: Displays itemized split badge `[ ۲ قلم تفکیک‌شده ]`.
     * `Split Child`: Indented child row with branching tree guide line `└─`.

5. COMPONENT SET: `ReviewCard` (AI Triage Card)
   - Auto-layout box (Width: 380px, Background #F6EBB4, Border: 2px dashed #2A3F9E, Padding: 16px).
   - Top Bar: Bank badge + Jalali time + Bold amount `-۲۱۵,۰۰۰ تومان`.
   - Merchant: "کافه کتاب فردوسی" (16px Bold).
   - Suggestion Stamp: `[ پیشنهاد هوشمند: کافه و رستوران (اطمینان ۷۴٪) ]` (Blue ink).
   - Action Strip (Horizontal 4-button auto-layout):
     * Button "تأیید": Stamp Action (Green ink #1F7A4D, height 36px).
     * Button "تغییر دسته‌بندی": Secondary outline (height 36px).
     * Button "تفکیک": Secondary outline (height 36px).
     * Button "نادیده گرفتن": Ghost muted link (height 36px).

6. COMPONENT SET: `BankCardSlip`
   - Thermal receipt card format (Width: 380px, Background #F3F1EA, Border: 2px solid #1E1E1A, Padding: 16px).
   - Top Header: Bank logo (Mellat, Saman, Melli, Pasargad) + Bank Name + Stamp `[ کارت اصلی ]`.
   - Middle Number: Masked 16-digit card number in IBM Plex Mono `۶۰۳۷ - ۹۹** - **** - ۴۵۶۷`.
   - Bottom Row: Balance "۸۴,۲۰۰,۰۰۰ تومان" (Bold tabular digits) + Links: "ویرایش نام" | "گردش حساب".

7. COMPONENT SET: `BottomNavTape` (Docked Receipt Navigation Bar)
   - Fixed mobile footer (Width: 420px, Height: 64px, Background #F3F1EA, Top border: 2px solid #1E1E1A).
   - 4 Nav Items (Auto-layout horizontal space-between):
     * Item 1: `داشبورد` (Icon + Label)
     * Item 2: `تراکنش‌ها` (Icon + Label)
     * Item 3: `بودجه` (Icon + Label)
     * Item 4: `رمزارز` (Icon + Label)
   - Property `ActiveTab`: `Dashboard`, `Ledger`, `Budget`, `Crypto`.
   - Active Tab Styling: Inverted carbon ink box with white text `[ داشبورد ]` (13px Bold).

8. COMPONENT SET: `SegmentedControl`
   - Sharp border segmented toggle strip (Height: 40px, Border: 2px solid #1E1E1A).
   - Variants:
     * `CurrencyToggle`: `[تومان]` (Active black) | `[ریال]` (Inactive transparent).
     * `TransactionType`: `[هزینـه]` (Active black) | `[درآمـد]` | `[انتقـال]`.
     * `PeriodSelector`: `[هفتگی]` | `[ماهانه]` (Active black) | `[سالانه]`.

9. COMPONENT SET: `BudgetProgressBar`
   - Linear progress bar (Height: 12px, Background #E5E0D5, Border: 1px solid #1E1E1A).
   - Indicator Fill: Sharp 0px filled segment.
   - Property `ProgressState`:
     * `Safe` (<80%): Solid Green fill #1F7A4D.
     * `Warning` (80-100%): Solid Amber fill #A8480A with dotted threshold tick.
     * `Exceeded` (>100%): Solid Red fill #B3261E with overflow stripe.

10. COMPONENT SET: `PaperTearEdge` (Zig-Zag Tear Pattern)
    - 8px height repeating zig-zag vector pattern spanning full slip width (420px), simulating torn receipt tape.

11. COMPONENT SET: `BarcodeStamp`
    - Vertical POS thermal barcode vector graphic with centered serial numbers beneath (`||| | |||| | ||||||| | 982104-SF`).

12. COMPONENT SET: `ModalSheetWrapper`
    - Background scrim: `rgba(42, 41, 38, 0.75)` (Dimmed desk surface).
    - Sheet Container: Width 420px, Max-height 85% viewport, Background #F3F1EA, Border: 2px solid #1E1E1A.
    - Drag Handle: Centered 36px x 4px solid #1E1E1A rectangular bar.
    - Header: Title (Title 2 Bold) + Close button (`×`).

================================================================================
PART 3: MOBILE SCREEN INVENTORY (FRAMES S01 TO S16)
Frame Size: 420px width x Auto-height (Scrollable), Background: #2A2926 with centered #F3F1EA paper slip
================================================================================

--- FRAME S01: Onboarding & Permissions (Splash & Privacy) ---
Name: "S01_Splash_Permissions"
- Slip Header: Brand title "اسکناس | SmartFinance", subtitle "مدیریت مالی کاملاً محلی و امن", stamp "[ نسخه ۱.۰ - ۱۰۰٪ آفلاین ]".
- Hero Graphic: Receipt illustration with locked vault stamp "اطلاعات بانکی شما هرگز از دستگاه خارج نمی‌شود".
- Three Value Points (with dotted leader lines and check icons):
  1. "خواندن خودکار پیامک‌های بانکی" ... "بدون نیاز به اینترنت"
  2. "پالایش قطعی داده‌های شخصی (PII)" ... "حفظ حریم خصوصی"
  3. "ردیابی ولت‌های رمزارز" ... "فقط‌خواندنی (Read-Only)"
- Action Buttons:
  * Primary Button: "شروع و اعطای مجوز پیامک" (Inverse black, height 48px).
  * Secondary Link: "ورود یا بازیابی حساب ابری (اختیاری)" (Opens S16 Auth).
  * Outline Button: "حالت دستی و آفلاین (بدون پیامک)" (Direct to S02 Dashboard).
  * Info Link: "چرا به مجوز پیامک نیاز داریم؟" (Opens M03 Modal).

--- FRAME S02: Master Cockpit Dashboard (Home Tab) ---
Name: "S02_Dashboard"
- Top App Bar:
  * Left: Currency toggle button "[ تومان / ریال ]" (active Toman), Bell icon with unread badge (Opens M05).
  * Center: Logo stamp "اسکناس".
  * Right: Lock icon "[ قفل سریع ]" (Opens M04 PIN pad).
- Net Worth Card (Highlighted in #F4DE6B):
  * Label: "ارزش کل دارایی‌ها (خالص)"
  * Big Amount: "۲۸۴,۵۵۰,۰۰۰ تومان" (Tabular bold digits)
  * Growth Indicator: "+۴.۲٪ نسبت به ماه قبل" (Green stamp tag)
- Review Queue Banner (Soft yellow #F6EBB4 with 2px dashed #2A3F9E border):
  * Text: "۳ تراکنش جدید نیاز به تأیید شما دارند"
  * Action Button: "بررسی اقلام (۳)" (Navigates to S03 Review Queue).
- Fast Summary Cards (2-column grid):
  * "موجودی بانک‌ها": "۲۱۰,۳۰۰,۰۰۰ ت" (Routes to S07 Cards).
  * "پرتفوی رمزارز": "۷۴,۲۵۰,۰۰۰ ت" (Routes to S08 Crypto).
- Spend Overview Progress Bar:
  * Budget category breakdown with segmented bar (خوراک، مسکن، حمل‌ونقل).
- Recent Transactions Ledger (5 rows with dotted leader lines):
  * Row 1: "سوپرمارکت یاران" [خواربار] ... "-۳۴۰,۰۰۰ تومان" (بانک ملت - ۱۰:۴۲)
  * Row 2: "اسنپ" [حمل‌ونقل] ... "-۸۵,۰۰۰ تومان" (بانک سامان - دیروز)
  * Row 3: "واریز حقوق شرکت" [درآمد] ... "+۶۵,۰۰۰,۰۰۰ تومان" (بانک ملی - ۲ آبان)
  * (Each row clickable to S05 Transaction Detail).
- View All Button: "مشاهده تمام تراکنش‌ها در دفتر کل" (Navigates to S04).
- Bottom Docked Receipt Nav Bar: `[ [داشبورد] ]` (active), `[تراکنش‌ها]`, `[بودجه]`, `[رمزارز]`.

--- FRAME S03: Review Queue (Rapid Triage Modal/Sheet) ---
Name: "S03_Review_Queue"
- Header: Back arrow "← داشبورد", Title "صف بازبینی تراکنش‌ها", Badge "۳ مورد نیازمند تأیید".
- Subtitle: "تراکنش‌های زیر با اطمینان کمتر از ۸۵٪ دسته‌بندی شده‌اند. لطفاً درستی آن‌ها را تأیید کنید."
- Triage Cards (3 distinct cards with receipt tear borders):
  * Card 1:
    - Merchant: "کافه کتاب فردوسی" | Amount: "-۲۱۵,۰۰۰ تومان" | Date: "امروز ۱۴:۱۵ - کارت سامان"
    - AI Suggestion Stamp: "[ پیشنهاد هوشمند: کافه و رستوران (۷۴٪) ]" (Blue tint #E4E8F6)
    - Action Strip:
      * Button "تأیید پیشنهاد" (Green ink, confirms item)
      * Button "تغییر دسته‌بندی" (Opens M01 Category Picker)
      * Button "تفکیک اقلام" (Opens S05 Splitter)
      * Button "نادیده گرفتن" (Muted strike-through)
  * Card 2:
    - Merchant: "داروخانه شبانه‌روزی رازی" | Amount: "-۵۴۰,۰۰۰ تومان"
    - Suggestion: "[ پیشنهاد: سلامت و درمان (۸۱٪) ]"
  * Card 3:
    - Merchant: "انتقال ساتنا نامشخص" | Amount: "-۱۵,۰۰۰,۰۰۰ تومان"
    - Suggestion: "[ بدون دسته‌بندی قطعی - نیاز به انتخاب ]"
- Bottom Action: "تأیید همه موارد پیشنهادی" (Full-width inverse button, returns to S02).

--- FRAME S04: Ledger & History Stream (Tab 2) ---
Name: "S04_Ledger_History"
- Top Bar: Title "دفتر کل تراکنش‌ها", Search Input "جستجو در نام فروشگاه، یادداشت یا مبلغ...".
- Filter Strip:
  * Button "فیلتر پیشرفته" with funnel icon (Opens M06 Filter Sheet).
  * Active Filter Chips: `[ این ماه ]`, `[ همه کارت‌ها ]`, `[ مخارج و درآمد ]`.
- Grouped Date Sections:
  * Section "امروز - ۱۴ آبان ۱۴۰۳":
    - Item 1: "هایپراستار ارم" [خواربار] ... "-۱,۴۵۰,۰۰۰ تومان" (کارت ملت) -> S05
    - Item 2: "پمپ بنزین یادگار" [سوخت] ... "-۱۵۰,۰۰۰ تومان" (کارت سپه) -> S05
  * Section "دیروز - ۱۳ آبان ۱۴۰۳":
    - Item 3: "داروخانه شبانه‌روزی" [درمان] ... "-۲۸۰,۰۰۰ تومان" (کارت سامان) -> S05
    - Item 4: "کافه رستوران صبا" [رستوران] ... "-۶۲۰,۰۰۰ تومان" (نقدی) -> S05
  * Section "۱۰ آبان ۱۴۰۳":
    - Item 5: "واریز سود سپرده" [سرمایه‌گذاری] ... "+۴,۲۰۰,۰۰۰ تومان" (بانک ملی) -> S05
- Floating Action Button (FAB): Inverted square "+" button "ثبت تراکنش دستی" (Opens S06).
- Bottom Docked Nav: `[داشبورد]`, `[ [تراکنش‌ها] ]` (active), `[بودجه]`, `[رمزارز]`.

--- FRAME S05: Transaction Detail & Itemized Splitter ---
Name: "S05_Transaction_Detail_Split"
- Top Bar: Back arrow "← دفتر کل", Title "جزئیات و تفکیک تراکنش", Share icon.
- Header Block:
  * Large Amount: "-۱,۴۵۰,۰۰۰ تومان" (Red stamp outline)
  * Merchant Name: "فروشگاه هایپراستار ارم"
  * Metadata Row: "بانک ملت (۴۵۶۷) • ۱۴ آبان ۱۴۰۳ - ساعت ۱۸:۳۲ • شناسه: SMS-9821"
- Account & Category Selectors:
  * Account Row: "حساب منبع: کارت حقوق ملت (۴۵۶۷)" with "تغییر" link (Opens M08).
  * Category Row: "دسته‌بندی اصلی: خواربار و سوپرمارکت" with "ویرایش" link (Opens M01).
- Itemized Split Section ("تفکیک اقلام فاکتور"):
  * Explanation: "این تراکنش را بین چند سرفصل مجزا تقسیم کنید:"
  * Split Item 1: "خرید مواد غذایی" [خواربار] ... "۹۵۰,۰۰۰ تومان"
  * Split Item 2: "مواد شوینده و بهداشتی" [امور خانه] ... "۵۰۰,۰۰۰ تومان"
  * Split Balance Bar: "باقیمانده تخصیص‌نیافته: ۰ تومان (کامل)" (Green safe indicator)
  * Button: "+ افزودن ردیف تفکیک جدید"
- Tag & Notes:
  * Tags: `[ شخصی ]` (selected), `[ کاری / تنخواه ]`
  * Text Area: "یادداشت: خرید هفتگی مایحتاج منزل"
- Bottom Actions:
  * Primary Button: "ذخیره تغییرات" (Returns to S04).
  * Danger Link: "حذف این تراکنش" (Red ink, opens M07 Confirm).

--- FRAME S06: Manual Transaction Entry Form ---
Name: "S06_Manual_Entry"
- Top Bar: Back arrow "← بستن", Title "ثبت هزینه یا درآمد دستی".
- Type Segment Selector (3-way receipt stamp toggle):
  * `[ هزینـه ]` (Active black), `[ درآمـد ]`, `[ انتقـال بین حساب‌ها ]`
- Amount Keypad Input Display:
  * Huge Tabular Number: "۴۵۰,۰۰۰" with currency indicator "تومان".
- Source Selector:
  * Account Field: "کیف پول نقد / جیب" with dropdown arrow (Opens M08).
- Category Selector:
  * Category Chip: "کافه و رستوران" with icon and "انتخاب دسته‌بندی" (Opens M01).
- Jalali Date & Time:
  * Date Picker: "امروز - ۱۴ آبان ۱۴۰۳ • ساعت ۱۷:۴۵"
- Note Input:
  * Placeholder: "توضیح دلخواه (مثلاً: ناهار کاری با تیم)..."
- Bottom Button: "ثبت در دفتر کل" (Inverse black, routes to S04).

--- FRAME S07: Accounts & Bank Cards Manager ---
Name: "S07_Accounts_Cards"
- Top Bar: Back arrow "← داشبورد", Title "کارت‌ها و حساب‌های بانکی".
- Card Carousel / Stack (Stylized thermal bank card slips):
  * Card 1 (بانک ملت):
    - Top: Logo + "بانک ملت" | Stamp: "[ کارت اصلی حقوق ]"
    - Masked Number: `۶۰۳۷ - ۹۹** - **** - ۴۵۶۷`
    - Balance: "۸۴,۲۰۰,۰۰۰ تومان"
    - Action Links: "ویرایش نام" (Opens M09) | "گردش حساب" (Filters S04)
  * Card 2 (بانک سامان):
    - Top: Logo + "بانک سامان" | Stamp: "[ کارت روزمره ]"
    - Masked Number: `۶۲۱۹ - ۸۶** - **** - ۱۲۸۹`
    - Balance: "۱۲۶,۱۰۰,۰۰۰ تومان"
    - Action Links: "ویرایش نام" (Opens M09) | "گردش حساب" (Filters S04)
  * Cash Wallet Card:
    - Title: "کیف پول نقد (اسکناس)" | Balance: "۲,۵۰۰,۰۰۰ تومان"
- Bottom Action: "+ افزودن کارت بانکی جدید" (Dashed border box, opens M09).
- Docked Nav: `[داشبورد]`, `[تراکنش‌ها]`, `[بودجه]`, `[رمزارز]`.

--- FRAME S08: Crypto Portfolio (Read-Only Multi-Chain) ---
Name: "S08_Crypto_Portfolio"
- Top Bar: Title "پرتفوی دارایی‌های دیجیتال", Stamp "[ نظارت فقط‌خواندنی (Read-Only) ]" (INV-8).
- Header Net Worth (Amber border #A8480A):
  * Total Value: "۷۴,۲۵۰,۰۰۰ تومان" (~ ۱,۰۶۰ دلار تتر)
  * 24h Change: "+۳.۸٪ امروز" (Green stamp tag)
- Tracked Holdings List (Clickable to M10 Asset Detail):
  * Item 1 (Bitcoin): "Bitcoin (BTC)" ... "۰.۰۱۴ BTC" (معادل ۵۲,۸۰۰,۰۰۰ تومان)
  * Item 2 (Ethereum): "Ethereum (ETH)" ... "۰.۱۲ ETH" (معادل ۱۸,۲۰۰,۰۰۰ تومان)
  * Item 3 (Tether): "Tether (USDT)" ... "۴۵.۰۰ USDT" (معادل ۳,۲۵۰,۰۰۰ تومان)
- Tracked Wallets & Addresses:
  * Wallet 1 (EVM Ledger): `0x71C...89A4` (Ethereum, Arbitrum, Polygon)
  * Wallet 2 (Tron Cold): `TJv9...2xK1` (Tron TRC-20)
- Action Button: "+ افزودن آدرس ولت عمومی جدید (QR)" (Navigates to S09).
- Bottom Docked Nav: `[داشبورد]`, `[تراکنش‌ها]`, `[بودجه]`, `[ [رمزارز] ]` (active).

--- FRAME S09: Add Crypto Address (QR Scanner Viewfinder) ---
Name: "S09_Add_Crypto_Address"
- Top Bar: Back arrow "← بازگشت", Title "اتصال آدرس عمومی ولت".
- Chain Network Selector (Pills):
  * `[ EVM (Ethereum / Polygon / Arbitrum) ]` (active)
  * `[ Bitcoin (BTC) ]`
  * `[ Tron (TRC-20) ]`
- Simulated Camera Viewfinder Frame:
  * Dark 240x240 viewfinder box with 4 corner tick marks, scanning laser line.
  * Helper Text: "کد QR آدرس عمومی ولت خود را در کادر قرار دهید".
- Manual Input Alternative:
  * Input: `0x71C...` with "چسباندن (Paste)" button.
  * Nickname Input: "نام مستعار (مثلاً: تراست‌ولت شخصی)"
- Security Guarantee Seal:
  * "SmartFinance هرگز کلید خصوصی (Private Key) یا کلمات بازیابی شما را نمی‌پرسد. کلیه استعلام‌ها از طریق کاوشگرهای عمومی بلاکچین انجام می‌شوند (INV-8)."
- Action Buttons:
  * Primary Button: "تأیید و افزودن ولت" (Routes back to S08).
  * Cancel Link: "انصراف" (Returns to S08).

--- FRAME S10: Monthly Budgets & Spending Limits (Tab 3) ---
Name: "S10_Budget_Limits"
- Top Bar: Title "بودجه‌بندی و سقف مخارج", Jalali Month "آبان ۱۴۰۳".
- Overall Month Progress:
  * "کل بودجه تعیین‌شده: ۱۸,۰۰۰,۰۰۰ تومان"
  * "مصرف‌شده: ۱۱,۴۰۰,۰۰۰ تومان (۶۳٪)"
  * Progress Bar with 80% dotted threshold warning indicator.
- Category Budget Cards:
  * Card 1: "خواربار و سوپرمارکت"
    - Spent: "۴,۸۰۰,۰۰۰ از ۶,۰۰۰,۰۰۰ تومان" (۸۰٪ - زرد احتیاط)
  * Card 2: "کافه و رستوران"
    - Spent: "۲,۴۰۰,۰۰۰ از ۲,۰۰۰,۰۰۰ تومان" (۱۲۰٪ - قرمز هشدار عبور از بودجه)
  * Card 3: "حمل‌ونقل و بنزین"
    - Spent: "۸۵۰,۰۰۰ از ۲,۰۰۰,۰۰۰ تومان" (۴۲٪ - سبز ایمن)
- Detected Recurring Subscriptions ("اشتراک‌های ماهانه"):
  * Row 1: "شارژ اینترنت آسیاتک" ... "۲۸۰,۰۰۰ تومان" (موعد: ۲۸ آبان)
  * Row 2: "فیلیمو / نماوا" ... "۱۵۰,۰۰۰ تومان" (موعد: ۵ آذر)
- Action: "+ تعریف بودجه جدید برای دسته‌بندی" (Opens M01 Picker).
- Bottom Docked Nav: `[داشبورد]`, `[تراکنش‌ها]`, `[ [بودجه] ]` (active), `[رمزارز]`.

--- FRAME S11: Shared Spaces Overview ---
Name: "S11_Shared_Spaces"
- Top Bar: Back arrow "← داشبورد", Title "فضاهای اشتراکی و سفرها".
- Subtitle: "مدیریت دنگ و مخارج گروهی با اعضای خانواده، هم‌خانه‌ها یا همسفران."
- Active Spaces List:
  * Space Card 1:
    - Name: "سفر شمال - پاییز ۱۴۰۳" | 4 Member Avatars
    - Total Spend: "۱۴,۸۰۰,۰۰۰ تومان"
    - User Net Balance: "+۲,۳۵۰,۰۰۰ تومان (طلبکارید)" (Green stamp)
    - Action: "ورود به فضا و تسویه دنگ‌ها" (Navigates to S12).
  * Space Card 2:
    - Name: "هزینه‌های مشترک خانه" | 3 Members
    - User Net Balance: "-۸۲۰,۰۰۰ تومان (بدهکارید)" (Red stamp)
    - Action: "ورود به فضا و تسویه دنگ‌ها" (Navigates to S12).
- Action Buttons:
  * Button 1: "+ ایجاد فضای اشتراکی جدید"
  * Button 2: "ورود با کد دعوت گروه"

--- FRAME S12: Space Detail & Bill Splitter ---
Name: "S12_Space_Detail_Splitter"
- Top Bar: Back arrow "← فضاهای اشتراکی", Title "سفر شمال - پاییز ۱۴۰۳", Share code "کد دعوت: SHOMAL-94".
- Settlement Plan Summary ("طرح تسویه حساب هوشمند"):
  * Highlight Card: "کمترین تعداد تراکنش برای صفر کردن بدهی‌ها:"
  * Step 1: "علی مبلغ ۸۵۰,۰۰۰ تومان به شما پرداخت کند" [ثبت شد]
  * Step 2: "رضا مبلغ ۱,۵۰۰,۰۰۰ تومان به شما پرداخت کند" [دکمه: تأیید دریافت]
- Shared Expense Stream:
  * Item 1: "خرید ویلا و اقامتگاه" ... "۸,۰۰۰,۰۰۰ تومان" (پرداخت‌کننده: شما • تقسیم: مساوی بین ۴ نفر)
  * Item 2: "رستوران خاورخانم" ... "۲,۴۰۰,۰۰۰ تومان" (پرداخت‌کننده: علی • تقسیم: مساوی بین ۴ نفر)
- Bottom Button: "+ ثبت هزینه جدید در این فضا"

--- FRAME S13: Analytics, Reports & Export ---
Name: "S13_Analytics_Reports"
- Top Bar: Back arrow "← داشبورد", Title "گزارش‌ها و نمودارهای تحلیلی".
- Period Tab Selector: `[ هفتگی ]`, `[ [ماهانه - آبان] ]`, `[ سالانه ]`.
- Spend Category Donut Chart:
  * Visual donut chart with color-coded receipt stamps:
    - ۴۲٪ خواربار و خانه (سبز)
    - ۲۴٪ کافه و رستوران (قرمز)
    - ۱۸٪ تفریح و سفر (آبی)
    - ۱۶٪ سایر اقلام (خاکستری)
- Month-over-Month Trend Line Bar:
  * Comparison bar graph (مهر vs آبان) showing 8% overall savings.
- Export Section ("خروجی داده‌ها و گزارش رسمی"):
  * Button: "دریافت خروجی Excel (.xlsx)" (Table icon)
  * Button: "دریافت فایل پشتیبان کامل JSON" (Code icon)
  * Button: "چاپ کارنامه ماهانه (PDF)" (Printer icon)

--- FRAME S14: Settings, Security & Preferences ---
Name: "S14_Settings_Security"
- Top Bar: Back arrow "← داشبورد", Title "تنظیمات و امنیت برنامه".
- Security & Lock Section:
  * Row 1: "قفل ورود به برنامه (PIN و بیومتریک)" ... Toggle ON
  * Row 2: "تغییر رمز ۴ رقمی (PIN)" ... Link (Opens M04 PIN Pad)
  * Row 3: "قفل خودکار پس از خروج" ... Dropdown "بلافاصله"
- Preferences Section:
  * Row 4: "واحد پول پیش‌فرض" ... Toggle `[تومان / ریال]`
  * Row 5: "تقویم سیستم" ... `[ هجری شمسی (جلالی) ]`
- Cloud Sync & Backup Section (Encrypted Replica):
  * Status: "همگام‌سازی ابری فعال است (۰۹۱۲۳۴۵۶۷۸۹)"
  * Last Sync: "آخرین همگام‌سازی: امروز ۱۱:۲۰"
  * Action Links: "همگام‌سازی فوری" | "تغییر یا اتصال شماره همراه" (Opens S16 Auth).
- Audit & Danger Section:
  * Row 6: "شفافیت، ممیزی داده و امحای کامل" ... Link (Navigates to S15).

--- FRAME S15: Privacy Audit & Cryptographic Shredding ---
Name: "S15_Privacy_Audit_Shredding"
- Top Bar: Back arrow "← تنظیمات", Title "ممیزی حریم خصوصی و امحای داده‌ها".
- Privacy Architecture Badges:
  * Stamp 1: "[ INV-1: بدون خروج متن پیامک ]"
  * Stamp 2: "[ INV-2: پالایشگر قطعی داده‌های هویتی ]"
  * Stamp 3: "[ INV-3: پایگاه داده رمزنگاری‌شده AES-256 ]"
- Live PII Scrubber Inspector:
  * Card showing raw SMS masked sample: `"واریز ۶۵۰,۰۰۰ به کارت ۶۰۳۷...۴۵۶۷ بنام م. یاوری"`
  * Cleaned outgoing payload: `{"amount": 650000, "bank": "Melli", "type": "DEPOSIT", "pii": null}`
- Local Storage Vault Statistics:
  * SQLite DB Size: "۴.۲ مگابایت" | Cached Templates: "۲۸ الگو"
- Red Destructive Zone ("منطقه خطر - حق فراموشی کامل"):
  * Text: "با انجام این عملیات کلید رمزنگاری محلی نابود شده و نسخه پشتیبان ابری بدون بازگشت پاک می‌شود."
  * Button: "امحای رمزی داده‌ها (Crypto-Shredding)" (Red inverse button, opens M02 Dialog).

--- FRAME S16: Auth Login & Signup (Phone OTP) ---
Name: "S16_Auth_Login_Signup"
- Slip Header: Brand title "ورود یا فعال‌سازی همگام‌سازی", subtitle "اسکناس - امن، بدون رمز عبور، مبتنی بر پیامک یک‌بارمصرف".
- Step 1: Phone Number Input:
  * Label: "شماره تلفن همراه خود را وارد کنید:"
  * Input Box: `۰۹۱۲ ۳۴۵ ۶۷۸۹` (Formatted Iranian number input)
- Channel Selector Toggle:
  * `[ پیامک معمولی (SMS) ]` (Active black)
  * `[ پیام‌رسان بله (Bale) ]` (Alternative fast channel)
- Step 2: 5-Digit OTP Verification Boxes:
  * 5 discrete square receipt boxes: `[ ۴ ] [ ۲ ] [ ۹ ] [ ۰ ] [ ۱ ]`
  * Timer & Resend: "ارسال مجدد کد پس از ۰۰:۵۴ ثانیه"
- Action Buttons:
  * Primary Button: "تأیید و ورود به برنامه" (Routes to S02 Dashboard).
  * Guest Bypass Link: "ورود به عنوان مهمان (حالت کاملاً آفلاین)" (Routes to S02 Dashboard).
- Privacy Notice Seal:
  * "شماره شما صرفاً جهت احراز هویت و تولید کلید همگام‌سازی سرور رمزنگاری‌شده استفاده می‌شود."

================================================================================
PART 4: INTERACTIVE MODALS & BOTTOM SHEETS (FRAMES M01 TO M10)
Overlay Frame Size: 420px width x 500–700px height, Background: Dimmed translucent scrim with #F3F1EA sheet
================================================================================

--- MODAL M01: Universal Category Selector Bottom Sheet ---
Name: "M01_Category_Picker_Modal"
- Header: Drag handle, Title "انتخاب دسته‌بندی تراکنش", Search bar "جستجو در دسته‌ها...".
- Categorized Icon Grid:
  * مخارج روزمره: `[ خواربار و سوپرمارکت ]` (selected), `[ کافه و رستوران ]`, `[ حمل‌ونقل و اسنپ ]`, `[ نانوایی ]`
  * امور منزل و قبوض: `[ قبوض آب، برق، گاز ]`, `[ اجاره‌بها ]`, `[ خرید وسایل منزل ]`
  * سلامت و شخصی: `[ داروخانه و درمان ]`, `[ پوشاک ]`, `[ آموزش و کتاب ]`
  * درآمدها: `[ حقوق ماهانه ]`, `[ سود بانکی ]`, `[ فروش و متفرقه ]`
- Action: "تأیید دسته‌بندی انتخابی" (Returns to calling screen: S03, S05, S06, S10).

--- MODAL M02: Irreversible Crypto-Shredding Confirmation Dialog ---
Name: "M02_Crypto_Shred_Dialog"
- Dialog Box: Heavy 3px solid #B3261E red border, Red warning stamp "[ امحای دائمی - غیرقابل بازگشت ]".
- Warning Checklist:
  * "✓ انهدام کامل کلید رمزنگاری محلی (SQLCipher AES-256)"
  * "✓ پاکسازی رونوشت‌های همگام‌سازی‌شده روی سرور"
  * "✓ بازگشت برنامه به تنظیمات اولیه کارخانه"
- Confirmation Text Input:
  * Prompt: "عبارت «حذف کامل» را برای تأیید بنویسید:"
  * Input: `حذف کامل`
- Action Buttons:
  * Destructive Button: "بله، تمام اطلاعات را نابود کن" (Navigates to S01 Splash).
  * Cancel Button: "انصراف و بازگشت" (Returns to S15).

--- MODAL M03: SMS Permission Rationale Sheet ---
Name: "M03_SMS_Permission_Modal"
- Header: Drag handle, Shield Icon, Title "چرا اسکناس به مجوز پیامک نیاز دارد؟".
- Direct Privacy Comparison (2-column receipt layout):
  * "برنامه‌های معمولی": پیامک‌ها را به سرورهای ناشناس ابری ارسال می‌کنند.
  * "اسکناس (SmartFinance)": پیامک ۱۰۰٪ روی پردازنده گوشی شما تحلیل شده و هرگز به اینترنت منتقل نمی‌شود (INV-1).
- Allowed Bank Senders Filter:
  * List of whitelisted banks: بانک ملی، ملت، سامان، پاسارگاد، صادرات، تجارت، سپه.
  * Notice: "پیامک‌های شخصی و غیربانکی به‌صورت قطعی توسط سیستم‌عامل نادیده گرفته می‌شوند."
- Actions:
  * Primary Button: "متوجه شدم؛ اعطای مجوز" (Returns to S01).
  * Secondary Button: "انصراف و استفاده آفلاین" (Closes sheet).

--- MODAL M04: App Lock & Quick PIN Pad Overlay ---
Name: "M04_App_Lock_Modal"
- Header: Padlock icon, Title "قفل امنیتی اسکناس", Subtitle "کد ۴ رقمی ورود را وارد کنید".
- 4-Dot Code Indicators: `[ ● ] [ ● ] [ ● ] [ ○ ]` (3 filled, 1 active).
- Numeric Keypad Grid (Tactile receipt buttons 3x4):
  * Row 1: `[ ۱ ]` `[ ۲ ]` `[ ۳ ]`
  * Row 2: `[ ۴ ]` `[ ۵ ]` `[ ۶ ]`
  * Row 3: `[ ۷ ]` `[ ۸ ]` `[ ۹ ]`
  * Row 4: `[ اثر انگشت ]` `[ ۰ ]` `[ پاک کردن ]`
- Action: Unlocks and returns to S02 or S14.

--- MODAL M05: In-App Notifications & Financial Alerts Sheet ---
Name: "M05_Notifications_Modal"
- Header: Drag handle, Title "مرکز پیام‌ها و هشدارها", Action "خواندن همه".
- Notification Items:
  * Alert 1 (هشدار بودجه): "۸۰٪ بودجه کافه و رستوران مصرف شده است." (زرد احتیاط - امروز ۱۰:۱۵)
  * Alert 2 (پایان همگام‌سازی): "رونوشت رمزنگاری‌شده با موفقیت پشتیبان‌گیری شد." (سبز - دیروز)
  * Alert 3 (به‌روزرسانی الگوها): "بسته الگوهای پیامکی نسخه ۱.۴ برای بانک سپه فعال شد." (آبی - ۳ روز پیش)
- Close: Tap outside or swipe down returns to S02.

--- MODAL M06: Advanced Ledger Filter & Sort Bottom Sheet ---
Name: "M06_Ledger_Filter_Modal"
- Header: Drag handle, Title "فیلتر و مرتب‌سازی پیشرفته تراکنش‌ها", Reset link "بازنشانی".
- Filter Controls:
  * Date Presets: `[ این ماه ]` `[ ۳ ماه اخیر ]` `[ سال جاری ]` `[ انتخاب بازه شمسی ]`
  * Transaction Type: `[ همه ]` `[ فقط هزینه‌ها ]` `[ فقط درآمدها ]` `[ انتقال‌ها ]`
  * Bank Account Multi-Select: `[ همه کارت‌ها ]` `[ کارت ملت ]` `[ کارت سامان ]` `[ نقدی ]`
  * Amount Range Slider: از ۰ تا ۵۰,۰۰۰,۰۰۰ تومان
- Action: "اعمال فیلترها (۳۴ تراکنش)" (Returns to S04 with active filter state).

--- MODAL M07: Delete Transaction Confirmation Dialog ---
Name: "M07_Delete_Confirm_Modal"
- Dialog Box: Title "حذف این تراکنش؟", Subtitle "آیا از حذف تراکنش «هایپراستار ارم» به مبلغ ۱,۴۵۰,۰۰۰ تومان اطمینان دارید؟".
- Notice: "این تراکنش تا ۳۰ روز در بخش سطل زباله قابل بازیابی است و از تراز ماهانه کسر خواهد شد."
- Actions:
  * Button 1: "بله، حذف شود" (Red ink, deletes and routes to S04).
  * Button 2: "انصراف" (Returns to S05).

--- MODAL M08: Bank Account & Cash Wallet Selector Bottom Sheet ---
Name: "M08_Account_Picker_Modal"
- Header: Drag handle, Title "انتخاب کارت یا حساب منبع".
- Accounts List:
  * Item 1: Logo بانک ملت | "کارت حقوق (۴۵۶۷)" | موجودی: "۸۴,۲۰۰,۰۰۰ تومان" (selected)
  * Item 2: Logo بانک سامان | "کارت روزمره (۱۲۸۹)" | موجودی: "۱۲۶,۱۰۰,۰۰۰ تومان"
  * Item 3: Logo بانک ملی | "سپرده پس‌انداز (۳۱۰۲)" | موجودی: "۴۵,۰۰۰,۰۰۰ تومان"
  * Item 4: کیف پول نقدی | "جیب و پول نقد" | موجودی: "۲,۵۰۰,۰۰۰ تومان"
- Action: Selecting an item assigns it and returns to S05 or S06.

--- MODAL M09: Add & Edit Bank Card Modal ---
Name: "M09_Add_Card_Modal"
- Header: Drag handle, Title "مشخصات کارت بانکی جدید".
- Live Interactive Card Preview Slip:
  * Renders bank logo automatically upon 6-digit BIN input.
  * Masked preview: `۶۰۳۷ - ۹۹** - **** - ****`
- Input Fields:
  * 16-Digit Card Number: `۶۰۳۷ ۹۹۱۸ ۴۵۶۷ ۱۲۳۴`
  * Card Nickname: "کارت حقوق / کارت خرید روزمره"
  * Initial Balance: "موجودی اولیه (تومان): ۵۰,۰۰۰,۰۰۰"
- Actions:
  * Primary Button: "ذخیره و ثبت کارت" (Routes back to S07).
  * Cancel Button: "انصراف" (Closes modal).

--- MODAL M10: Crypto Asset & Public Address Detail Sheet ---
Name: "M10_Crypto_Asset_Detail_Modal"
- Header: Coin Icon, Title "جزئیات دارایی: Bitcoin (BTC)", Subtitle "شبکه بیت‌کوین اصلی".
- Holding Metrics:
  * Balance: "۰.۰۱۴ BTC"
  * Value: "۵۲,۸۰۰,۰۰۰ تومان (~ ۷۵۴.۲ USDT)"
  * 24h Price: "$68,450 (+2.4%)"
- Holding Wallets List:
  * "تراست‌ولت شخصی": `bc1qxy2kgdygjrsqtzq2n0yrf2493p83kkfjhx0wlh` (0.014 BTC)
- External Action:
  * Link Button: "مشاهده در بلاکچین (Mempool / Blockchain.com) ↗"
- Close: Tap outside returns to S08.

================================================================================
PART 5: DESKTOP WEB ADMIN PORTAL (FRAMES A01 TO A03)
Frame Size: 1440px width x 900px height, Background: #2A2926 with 1200px centered paper slip container
================================================================================

--- FRAME A01: Operator Login & MFA Portal ---
Name: "A01_Admin_Login"
- Header: "درگاه مدیریت و مهندسی الگوهای اسکناس | SmartFinance Admin".
- Card Box: Centered 480px thermal slip with 2px solid border.
- Inputs:
  * Operator Email: `operator@smartfinance.ir`
  * Password: `••••••••••••••••`
  * 6-Digit TOTP Authenticator Code: `[ 8 ] [ 4 ] [ 2 ] [ 1 ] [ 0 ] [ 9 ]`
- Security Compliance Banner (INV-9):
  * "هشدار ایزولاسیون: پنل مدیریت تحت هیچ شرایطی به پایگاه داده یا تراکنش‌های کاربران دسترسی ندارد."
- Action: "ورود به پیشخوان مدیریت الگوها" (Routes to A02).

--- FRAME A02: Parser Template Studio Screen ---
Name: "A02_Parser_Studio"
- Left Sidebar (Templates List):
  * Bank list with regex version badges:
    - Mellat v2.4 (99.4% match)
    - Saman v3.1 (98.9% match)
    - Melli v2.1 (97.8% match)
    - Sepah v1.3 (Draft proposal)
- Main Workspace (Split View):
  * Left: Proposed Regex Pattern Diff:
    `- (?P<amount>\d+) ریال از (?P<card>\d+) برداشت شد`
    `+ (?P<amount>[\d,]+) ریال از حساب (?P<card>\d+) کسر گردید`
  * Right: Cluster of Masked User Skeletons (INV-1 & INV-2 compliant):
    `"برداشت XXXX ریال از حساب XXXX سپه تاریخ XX:XX"`
- Actions Toolbar:
  * Button: "اجرای آزمون‌های رگرسیون CI (۴۲۰ تست)" -> Status: "All 420 passed (12ms)"
  * Primary Button: "امضای دیجیتال و انتشار بسته الگوها (Ed25519)" (Green stamp).

--- FRAME A03: AI Cascade Quality & Metrics Dashboard ---
Name: "A03_Metrics_Dashboard"
- KPI Grid (4 big thermal metrics tiles):
  * Tile 1: "میانگین اطمینان کالیبره‌شده" ... "۹۴.۲٪" (سبز)
  * Tile 2: "تأخیر پاسخگویی p95" ... "۲۴ میلی‌ثانیه" (سریع)
  * Tile 3: "تفکیک محلی بدون نیاز به هوش ابری" ... "۸۶.۵٪" (آفلاین)
  * Tile 4: "هزینه توکن روزانه LLM" ... "$0.42 / day" (اقتصادی)
- Cascade Routing Distribution Bar:
  * Layer 0 (قوانین قطعی): ۴۲٪
  * Layer 1 (کش الگوهای محلی): ۲۸٪
  * Layer 2 (بردار معنایی kNN / pgvector): ۱۹٪
  * Layer 3 (هوش مصنوعی مولد LLM Fallback): ۱۱٪
- Confidence Calibration Curve:
  * Reliability diagram showing calibrated confidence vs true empirical accuracy.
- Privacy Guarantee Footer:
  * "سیستم مانیتورینگ کاملاً مبتنی بر متادیتای آماری و بدون دسترسی به محتوای مالی کاربران است (INV-9)."

================================================================================
PART 6: COMPLETE INTERACTIVE PROTOTYPING GRAPH
Connect the following triggers and actions across frames in Figma Prototype Mode:
================================================================================

1. ONBOARDING & AUTHENTICATION FLOW:
   - `S01_Splash_Permissions`:
     * Click button "شروع و اعطای مجوز پیامک" -> Navigate to `S02_Dashboard` (Instant).
     * Click button "حالت دستی و آفلاین" -> Navigate to `S02_Dashboard` (Instant).
     * Click link "ورود یا بازیابی حساب ابری" -> Navigate to `S16_Auth_Login_Signup` (Push right).
     * Click link "چرا به مجوز پیامک نیاز داریم؟" -> Open Overlay `M03_SMS_Permission_Modal` (Bottom sheet, 300ms ease-out).
   - `M03_SMS_Permission_Modal`:
     * Click "متوجه شدم؛ اعطای مجوز" or "بستن" -> Close Overlay (Returns to `S01_Splash_Permissions`).
   - `S16_Auth_Login_Signup`:
     * Click "تأیید و ورود به برنامه" -> Navigate to `S02_Dashboard`.
     * Click "ورود به عنوان مهمان (حالت کاملاً آفلاین)" -> Navigate to `S02_Dashboard`.
     * Click "← بازگشت" -> Navigate to `S01_Splash_Permissions`.

2. DASHBOARD & GLOBAL NAVIGATION:
   - `S02_Dashboard`:
     * Click Lock Button "[ قفل سریع ]" -> Open Overlay `M04_App_Lock_Modal` (Center modal with background dim).
     * Click Bell Icon -> Open Overlay `M05_Notifications_Modal` (Bottom sheet).
     * Click Banner "بررسی اقلام (۳)" -> Navigate to `S03_Review_Queue` (Smart animate slide up).
     * Click Card "موجودی بانک‌ها" -> Navigate to `S07_Accounts_Cards`.
     * Click Card "پرتفوی رمزارز" -> Navigate to `S08_Crypto_Portfolio`.
     * Click any Recent Transaction Row -> Navigate to `S05_Transaction_Detail_Split`.
     * Click "مشاهده تمام تراکنش‌ها در دفتر کل" -> Navigate to `S04_Ledger_History`.
     * Bottom Nav `[تراکنش‌ها]` -> Navigate to `S04_Ledger_History`.
     * Bottom Nav `[بودجه]` -> Navigate to `S10_Budget_Limits`.
     * Bottom Nav `[رمزارز]` -> Navigate to `S08_Crypto_Portfolio`.
   - `M04_App_Lock_Modal`:
     * Click any numeric pad button or fingerprint -> Close Overlay (Unlocks to `S02_Dashboard`).
   - `M05_Notifications_Modal`:
     * Click outside or close button -> Close Overlay.

3. TRIAGE & REVIEW QUEUE FLOW:
   - `S03_Review_Queue`:
     * Click "← داشبورد" -> Navigate to `S02_Dashboard`.
     * Click "تغییر دسته‌بندی" on Card 1 -> Open Overlay `M01_Category_Picker_Modal` (Bottom sheet).
     * Click "تفکیک اقلام" on Card 1 -> Navigate to `S05_Transaction_Detail_Split`.
     * Click "تأیید همه موارد پیشنهادی" -> Navigate to `S02_Dashboard` (Smart toast feedback).

4. LEDGER & TRANSACTION DETAIL FLOW:
   - `S04_Ledger_History`:
     * Click "فیلتر پیشرفته" -> Open Overlay `M06_Ledger_Filter_Modal` (Bottom sheet).
     * Click any transaction row -> Navigate to `S05_Transaction_Detail_Split`.
     * Click FAB button "ثبت تراکنش دستی" -> Navigate to `S06_Manual_Entry` (Slide up).
     * Bottom Nav `[داشبورد]` -> Navigate to `S02_Dashboard`.
     * Bottom Nav `[بودجه]` -> Navigate to `S10_Budget_Limits`.
     * Bottom Nav `[رمزارز]` -> Navigate to `S08_Crypto_Portfolio`.
   - `M06_Ledger_Filter_Modal`:
     * Click "اعمال فیلترها" or close -> Close Overlay (Returns to `S04_Ledger_History`).
   - `S05_Transaction_Detail_Split`:
     * Click "← دفتر کل" -> Navigate to `S04_Ledger_History`.
     * Click "تغییر" on Account row -> Open Overlay `M08_Account_Picker_Modal` (Bottom sheet).
     * Click "ویرایش" on Category row -> Open Overlay `M01_Category_Picker_Modal` (Bottom sheet).
     * Click "ذخیره تغییرات" -> Navigate to `S04_Ledger_History`.
     * Click "حذف این تراکنش" -> Open Overlay `M07_Delete_Confirm_Modal` (Center modal).
   - `M07_Delete_Confirm_Modal`:
     * Click "بله، حذف شود" -> Close Overlay and Navigate to `S04_Ledger_History`.
     * Click "انصراف" -> Close Overlay.
   - `S06_Manual_Entry`:
     * Click "← بستن" -> Navigate to `S02_Dashboard`.
     * Click Account row -> Open Overlay `M08_Account_Picker_Modal`.
     * Click Category row -> Open Overlay `M01_Category_Picker_Modal`.
     * Click "ثبت در دفتر کل" -> Navigate to `S04_Ledger_History`.

5. ACCOUNTS & CARDS FLOW:
   - `S07_Accounts_Cards`:
     * Click "← داشبورد" -> Navigate to `S02_Dashboard`.
     * Click "ویرایش نام" on any card -> Open Overlay `M09_Add_Card_Modal`.
     * Click "گردش حساب" on any card -> Navigate to `S04_Ledger_History`.
     * Click "+ افزودن کارت بانکی جدید" -> Open Overlay `M09_Add_Card_Modal`.
     * Bottom Nav -> Connected to S02, S04, S10, S08.
   - `M09_Add_Card_Modal`:
     * Click "ذخیره و ثبت کارت" or "انصراف" -> Close Overlay (Returns to `S07_Accounts_Cards`).

6. CRYPTO PORTFOLIO FLOW:
   - `S08_Crypto_Portfolio`:
     * Click "← داشبورد" -> Navigate to `S02_Dashboard`.
     * Click any crypto holding row (Bitcoin, Ethereum, Tether) -> Open Overlay `M10_Crypto_Asset_Detail_Modal`.
     * Click "+ افزودن آدرس ولت عمومی جدید (QR)" -> Navigate to `S09_Add_Crypto_Address`.
     * Bottom Nav -> Connected to S02, S04, S10, S08.
   - `M10_Crypto_Asset_Detail_Modal`:
     * Click outside or close -> Close Overlay.
   - `S09_Add_Crypto_Address`:
     * Click "← بازگشت" or "انصراف" -> Navigate to `S08_Crypto_Portfolio`.
     * Click "تأیید و افزودن ولت" -> Navigate to `S08_Crypto_Portfolio`.

7. BUDGETS & RECURRING FLOW:
   - `S10_Budget_Limits`:
     * Click "+ تعریف بودجه جدید برای دسته‌بندی" -> Open Overlay `M01_Category_Picker_Modal`.
     * Bottom Nav -> Connected to S02, S04, S10, S08.

8. SHARED SPACES FLOW:
   - `S11_Shared_Spaces`:
     * Click "← داشبورد" -> Navigate to `S02_Dashboard`.
     * Click "ورود به فضا و تسویه دنگ‌ها" -> Navigate to `S12_Space_Detail_Splitter`.
   - `S12_Space_Detail_Splitter`:
     * Click "← فضاهای اشتراکی" -> Navigate to `S11_Shared_Spaces`.

9. SETTINGS & PRIVACY FLOW:
   - `S14_Settings_Security`:
     * Click "← داشبورد" -> Navigate to `S02_Dashboard`.
     * Click "تغییر رمز ۴ رقمی (PIN)" -> Open Overlay `M04_App_Lock_Modal`.
     * Click "تغییر یا اتصال شماره همراه" -> Navigate to `S16_Auth_Login_Signup`.
     * Click "شفافیت، ممیزی داده و امحای کامل" -> Navigate to `S15_Privacy_Audit_Shredding`.
   - `S15_Privacy_Audit_Shredding`:
     * Click "← تنظیمات" -> Navigate to `S14_Settings_Security`.
     * Click "امحای رمزی داده‌ها (Crypto-Shredding)" -> Open Overlay `M02_Crypto_Shred_Dialog`.
   - `M02_Crypto_Shred_Dialog`:
     * Click "بله، تمام اطلاعات را نابود کن" -> Close Overlay and Navigate to `S01_Splash_Permissions`.
     * Click "انصراف و بازگشت" -> Close Overlay.

10. WEB ADMIN PORTAL FLOW:
   - `A01_Admin_Login`:
     * Click "ورود به پیشخوان مدیریت الگوها" -> Navigate to `A02_Parser_Studio`.
   - `A02_Parser_Studio`:
     * Click "مشاهده شاخص‌های کیفیت و عملکرد" -> Navigate to `A03_Metrics_Dashboard`.
   - `A03_Metrics_Dashboard`:
     * Click "بازگشت به استودیوی الگوها" -> Navigate to `A02_Parser_Studio`.
```
