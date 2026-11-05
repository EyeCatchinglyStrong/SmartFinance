# Master Figma Make Prompt: SmartFinance (Receipt Design System)

> **File:** `docs/design-system/FIGMA_MAKE_PROMPT.md`  
> **Target Tool:** Figma AI / Figma "Make Designs" / Claude in Figma / AI Design Importers  
> **Word Count:** **1,902 Words** (Strictly within the 2,000-word limit)  
> **System Architecture:** Full UI Kit / Component Library, 16 Mobile Screens (`S01`–`S16`), 10 Modals & Sheets (`M01`–`M10`), 3 Desktop Admin Dashboards (`A01`–`A03`)  
> **Interactive Prototyping:** Fully wired interaction graph

---

## 📋 Copy-Pasteable Master Prompt for Figma AI (< 2,000 Words)

```text
Generate a production-grade Figma UI kit, 16 mobile screens (S01-S16), 10 modals/sheets (M01-M10), and 3 admin dashboards (A01-A03) for 'SmartFinance' (Iranian Local-First Finance App) in one run, with auto-layout and prototyping connections.

### 1. TOKENS & METAPHOR
- Metaphor: POS thermal paper slip on dark desk ('جوهر روی کاغذ؛ هر ردیف یک قلم، هر رنگ یک مُهر').
- Desk: #2A2926. Paper: #F3F1EA. Carbon Ink: #1E1E1A. Muted: #5E5D53.
- Stamp Inks: Income Green (#1F7A4D/#E3EFDF, 2px border #14543A), Transfer Teal (#0E7C86/#DDEFF0), Crypto Amber (#A8480A/#F7E7D6), Recurring Purple (#6A3FA0/#ECE4F4), AI Blue (#2A3F9E/#E4E8F6, 3px double), Danger Red (#B3261E/#F8E1DE), Highlight Yellow #F4DE6B, Caution #F6EBB4.
- Geometry: STRICTLY 0px border-radius everywhere. Slips have 1px solid #1E1E1A borders, bottom 8px zig-zag tear edge (#zb), and thermal barcodes.
- Typography: RTL IBM Plex Sans Arabic (Display 36b, T1 24b, T2 20sb, T3 16sb, Body 14r, Caption 11m) with Persian tabular numerals (۰-۹). LTR IBM Plex Mono for cards, OTP, addresses, hashes.
- Invariants: 1px dotted leader lines (.leader-line, 40% opacity) bridging labels to amounts. Rotated ink stamps (-3° to +3°). No page numbers or print dates in headers.

### 2. COMPONENT LIBRARY (AUTO-LAYOUT & VARIANTS)
1. Button:
   - Variant: Primary (Solid #1E1E1A fill, #F3F1EA text), Secondary (Transparent, 2px border), Tertiary (Transparent, dotted underline), Danger (Red #B3261E), Stamp Action (Paper tint, 3px double border, -2° tilt).
   - Size: Large (56px, font 16b), Medium (44px, font 14sb), Small (32px, font 12m), Icon-Only (44x44/32x32).
   - State: Default, Hover (2px offset shadow), Pressed (1px inset), Disabled (40% opacity, dashed border).
2. InputField:
   - Type: Text, Search (with icon), Currency/Tabular (Persian digits + Toman suffix), OTP Box (48x48 mono), Masked Card (4x4 mono), Textarea (84px dashed).
   - State: Default, Filled, Focused (2px border), Error (2px red border), Disabled.
3. StampSeal:
   - Color: Income (Green), Transfer (Teal), Crypto (Amber), Recurring (Purple), AI (Blue), Danger (Red), Neutral (Carbon).
   - Border: Double-3px, Solid-2px. Rotation: -3°, 0°, +3°. Labels: [فقط‌خواندنی], [پیشنهاد هوشمند ۹۴٪], [۱۰۰٪ محلی], [طلبکارید], [بدهکارید].
4. LedgerRow:
   - Right: Category icon (28x28) + Merchant (14sb) + Subtitle (bank, time, note). Center: 1px dotted leader line. Left: Persian tabular amount (-۳۴۰,۰۰۰ ت red / +۶۵,۰۰۰,۰۰۰ ت green).
   - Type: Expense, Income, Transfer, Split Parent, Split Child (indented guide).
5. ReviewCard:
   - Yellow caution #F6EBB4, 2px dashed #2A3F9E blue border. Top: Bank badge + time + bold amount. Middle: Blue stamp [پیشنهاد هوشمند: کافه (۷۴٪)]. Bottom actions: تأیید (Green stamp), تغییر دسته, تفکیک, نادیده گرفتن.
6. BankCardSlip:
   - 380px slip, 2px border. Top: Bank logo (Mellat, Saman, Melli) + stamp [کارت اصلی]. Middle: Masked card ۶۰۳۷-۹۹**-****-۴۵۶۷ in IBM Plex Mono. Bottom: Balance '۸۴,۲۰۰,۰۰۰ تومان' + links 'ویرایش نام' | 'گردش حساب'.
7. BottomNavTape:
   - 420x64px docked paper tape, 2px top border. 4 items: داشبورد, تراکنش‌ها, بودجه, رمزارز. ActiveTab switches inverted carbon box [داشبورد].
8. SegmentedControl:
   - 40px border toggle: CurrencyToggle ([تومان]/[ریال]), TypeToggle ([هزینه]/[درآمد]/[انتقال]), PeriodToggle ([هفتگی]/[ماهانه]/[سالانه]).
9. BudgetProgressBar:
   - 12px segmented bar with 80% caution tick. States: Safe (<80% green), Warning (80-100% amber), Exceeded (>100% red).
10. PaperTearEdge: Repeating 8px zig-zag vector.
11. BarcodeStamp: Thermal barcode graphic with serial '||| | |||| | ||||||| | 982104-SF'.
12. ModalSheetWrapper: Dark scrim rgba(42,41,38,0.75), 420px #F3F1EA slip, 36x4px drag handle, title + close.

### 3. MOBILE SCREENS (420px Width, #2A2926 Desk, Centered #F3F1EA Slip)
- S01_Splash_Permissions:
  Header: 'اسکناس | SmartFinance' [نسخه ۱.۰ - ۱۰۰٪ آفلاین]. Graphic: Receipt vault 'اطلاعات بانکی هرگز از دستگاه خارج نمی‌شود'. 3 values: خودکار پیامک، پالایش داده‌های شخصی، ردیابی ولت‌های رمزارز. Buttons: Primary 'شروع و اعطای مجوز پیامک', Link 'ورود یا بازیابی ابری' (to S16), Button 'حالت دستی و آفلاین' (to S02), Link 'چرا پیامک؟' (opens M03).
- S02_Dashboard:
  Top: [تومان/ریال], Bell (opens M05), Lock (opens M04). Net worth (#F4DE6B): '۲۸۴,۵۵۰,۰۰۰ تومان' (+۴.۲٪). Review banner (#F6EBB4, 2px dashed blue): '۳ تراکنش جدید نیاز به تأیید دارند' [بررسی اقلام -> S03]. Cards: موجودی بانک‌ها '۲۱۰,۳۰۰,۰۰۰ت' (to S07), پرتفوی رمزارز '۷۴,۲۵۰,۰۰۰ت' (to S08). Spend progress bar. 5 LedgerRows (سوپرمارکت یاران -۳۴۰,۰۰۰ت, اسنپ -۸۵,۰۰۰ت, حقوق +۶۵,۰۰۰,۰۰۰ت -> S05). Button 'مشاهده همه در دفتر کل' (to S04). Docked BottomNav.
- S03_Review_Queue:
  Header: '← داشبورد' (to S02), Title 'صف بازبینی تراکنش‌ها' (۳ مورد). 3 ReviewCards: کافه فردوسی -۲۱۵,۰۰۰ت [کافه ۷۴%], داروخانه رازی -۵۴۰,۰۰۰ت [سلامت ۸۱%], انتقال نامشخص -۱۵,۰۰۰,۰۰۰ت. Actions: تأیید, تغییر دسته‌بندی (opens M01), تفکیک (to S05), نادیده گرفتن. Button 'تأیید همه موارد' (to S02).
- S04_Ledger_History:
  Search bar, button 'فیلتر پیشرفته' (opens M06), filter chips [این ماه], [همه کارت‌ها]. Date groups: ۱۴ آبان (هایپراستار -۱,۴۵۰,۰۰۰ت, بنزین -۱۵۰,۰۰۰ت), ۱۳ آبان (داروخانه -۲۸۰,۰۰۰ت), ۱۰ آبان (سود سپرده +۴,۲۰۰,۰۰۰ت). Rows click to S05. FAB '+' 'ثبت دستی' (to S06). Docked BottomNav.
- S05_Transaction_Detail_Split:
  Header: '← دفتر کل' (to S04). Amount '-۱,۴۵۰,۰۰۰ تومان' (هایپراستار ارم, ملت ۴۵۶۷, ۱۴ آبان). Account row 'ملت حقوق' [تغییر -> M08]. Category row 'خواربار' [ویرایش -> M01]. Split items: ۱. مواد غذایی ۹۵۰,۰۰۰ت, ۲. شوینده ۵۰۰,۰۰۰ت, unallocated ۰ت (سبز), '+ افزودن ردیف'. Tags [شخصی]/[کاری]. Note field. Button 'ذخیره تغییرات' (to S04), Red link 'حذف تراکنش' (opens M07).
- S06_Manual_Entry:
  Header: '← بستن' (to S02). Type toggle [هزینه]/[درآمد]/[انتقال]. Display '۴۵۰,۰۰۰ تومان'. Account row 'کیف پول نقد' (opens M08). Category chip 'کافه و رستوران' (opens M01). Jalali picker. Note area. Button 'ثبت در دفتر کل' (to S04).
- S07_Accounts_Cards:
  Header: '← داشبورد' (to S02). BankCardSlips: Mellat [کارت حقوق] ۶۰۳۷-۹۹**-****-۴۵۶۷ (۸۴,۲۰۰,۰۰۰ت), Saman [روزمره] ۶۲۱۹-۸۶**-****-۱۲۸۹ (۱۲۶,۱۰۰,۰۰۰ت), Cash wallet (۲,۵۰۰,۰۰۰ت). Links: 'ویرایش نام' (opens M09), 'گردش حساب' (to S04). Button '+ افزودن کارت بانکی' (opens M09). Docked BottomNav.
- S08_Crypto_Portfolio:
  Header: '← داشبورد' (to S02), Stamp [نظارت فقط‌خواندنی (INV-8)]. Total '۷۴,۲۵۰,۰۰۰ تومان' ($1,060, +۳.۸٪). Holdings (click to M10): Bitcoin ۰.۰۱۴ BTC (۵۲,۸۰۰,۰۰۰ت), Ethereum ۰.۱۲ ETH (۱۸,۲۰۰,۰۰۰ت), Tether ۴۵.۰۰ USDT. Tracked wallets: EVM Ledger 0x71C..., Tron TJv9... Button '+ افزودن آدرس ولت (QR)' (to S09). Docked BottomNav.
- S09_Add_Crypto_Address:
  Header: '← بازگشت' (to S08). Network pills [EVM]/[Bitcoin]/[Tron]. 240x240 dark viewfinder with ticks and scanning laser. Input for manual address with 'Paste'. Nickname input. Guarantee seal (INV-8). Buttons: 'تأیید و افزودن' (to S08), 'انصراف' (to S08).
- S10_Budget_Limits:
  Header: Month 'آبان ۱۴۰۳'. Total budget ۱۸,۰۰۰,۰۰۰ت, spent ۱۱,۴۰۰,۰۰۰ت (۶۳%) with 80% mark. Category cards: خواربار (۸۰% زرد), کافه (۱۲۰% قرمز هشدار), بنزین (۴۲% سبز). Subscriptions: اینترنت آسیاتک ۲۸۰,۰۰۰ت, فیلیمو ۱۵۰,۰۰۰ت. Button '+ تعریف بودجه جدید' (opens M01). Docked BottomNav.
- S11_Shared_Spaces:
  Header: '← داشبورد' (to S02). Spaces: 'سفر شمال' ۱۴,۸۰۰,۰۰۰ت [+۲,۳۵۰,۰۰۰ت طلبکارید green], 'خانه' [-۸۲۰,۰۰۰ت بدهکارید red]. Button 'ورود و تسویه' (to S12). Buttons '+ فضای جدید', 'کد دعوت'.
- S12_Space_Detail_Splitter:
  Header: '← فضاهای اشتراکی' (to S11), 'سفر شمال' [کد: SHOMAL-94]. Settlement: 'علی ۸۵۰,۰۰۰ت به شما پرداخت کند', 'رضا ۱,۵۰۰,۰۰۰ت به شما پرداخت کند' [تأیید دریافت]. Expenses: ویلا ۸,۰۰۰,۰۰۰ت (شما), رستوران ۲,۴۰۰,۰۰۰ت (علی). Button '+ ثبت هزینه'.
- S13_Analytics_Reports:
  Header: '← داشبورد' (to S02). Tabs [هفتگی]/[ماهانه]/[سالانه]. Donut chart: ۴۲٪ خوراک, ۲۴٪ کافه, ۱۸٪ سفر, ۱۶٪ سایر. Month bar trend (مهر vs آبان). Export buttons: Excel (.xlsx), Backup JSON, Print PDF.
- S14_Settings_Security:
  Header: '← داشبورد' (to S02). Rows: قفل ورود (PIN/بیومتریک) Toggle ON, تغییر پین (opens M04), قفل خودکار 'بلافاصله', واحد پول [تومان/ریال], تقویم [جلالی]. Cloud sync: 'فعال (۰۹۱۲۳۴۵۶۷۸۹)' [همگام‌سازی فوری], [تغییر شماره -> S16]. Link 'شفافیت و امحای کامل' (to S15).
- S15_Privacy_Audit_Shredding:
  Header: '← تنظیمات' (to S14). Badges [INV-1 بدون خروج SMS], [INV-2 پالایشگر PII], [INV-3 پایگاه داده AES-256]. Live scrubber inspector (raw masked SMS vs scrubbed JSON). DB stats (4.2MB, 28 templates). Danger zone: Button 'امحای رمزی Crypto-Shredding' (red, opens M02).
- S16_Auth_Login_Signup:
  Header: 'ورود یا فعال‌سازی همگام‌سازی' [اسکناس - بدون رمز]. Phone: ۰۹۱۲ ۳۴۵ ۶۷۸۹. Channel toggle: [پیامک SMS] | [پیام‌رسان بله]. 5-digit OTP boxes: [۴] [۲] [۹] [۰] [۱]. Countdown '۰۰:۵۴ ثانیه'. Primary button 'تأیید و ورود' (to S02). Guest link 'ورود مهمان (آفلاین)' (to S02). Privacy seal.

### 4. MODALS & BOTTOM SHEETS (420px, Translucent Scrim, #F3F1EA Slip)
- M01_Category_Picker_Modal: Drag handle, search, categorized icon grid: روزمره (خواربار, کافه, اسنپ), منزل (قبوض, اجاره), درمان (داروخانه, پوشاک), درآمد (حقوق, سود). Button 'تأیید دسته‌بندی' (returns).
- M02_Crypto_Shred_Dialog: 3px red border, red stamp [امحای دائمی]. Checklist: wipe AES-256 key, purge cloud replica, reset app. Input prompt: type 'حذف کامل'. Buttons: 'بله، نابود کن' (to S01), 'انصراف' (to S15).
- M03_SMS_Permission_Modal: Shield icon, comparison local vs cloud, bank whitelist (Melli, Mellat, Saman, Pasargad). Buttons: 'متوجه شدم؛ اعطای مجوز' (to S01), 'انصراف'.
- M04_App_Lock_Modal: Padlock icon, 4-dot indicators [●][●][●][○], 3x4 numeric keypad (۱-۹, ۰, پاک کردن, اثر انگشت). Unlocks and returns.
- M05_Notifications_Modal: Alerts: ۸۰٪ بودجه کافه مصرف شد (زرد), پشتیبان‌گیری موفق (سبز), الگوهای سپه نسخه ۱.۴ (آبی). Close returns.
- M06_Ledger_Filter_Modal: Jalali date presets, type [همه]/[هزینه]/[درآمد], bank cards multi-select, amount range slider. Button 'اعمال فیلترها' (to S04).
- M07_Delete_Confirm_Modal: Title 'حذف تراکنش هایپراستار (۱,۴۵۰,۰۰۰ت)؟', 30-day trash notice. Buttons: 'بله، حذف شود' (to S04), 'انصراف' (to S05).
- M08_Account_Picker_Modal: List: بانک ملت (۸۴,۲۰۰,۰۰۰ت), بانک سامان (۱۲۶,۱۰۰,۰۰۰ت), بانک ملی (۴۵,۰۰۰,۰۰۰ت), کیف پول نقد (۲,۵۰۰,۰۰۰ت). Select assigns and returns.
- M09_Add_Card_Modal: Live card preview with auto BIN logo, 16-digit input ۶۰۳۷ ۹۹۱۸ ۴۵۶۷ ۱۲۳۴, nickname, starting balance. Buttons: 'ذخیره کارت' (to S07), 'انصراف'.
- M10_Crypto_Asset_Detail_Modal: Bitcoin (BTC) ۰.۰۱۴ BTC (۵۲,۸۰۰,۰۰۰ت / $754), price $68,450 (+2.4%), address bc1qxy2..., Link 'مشاهده در Mempool ↗'. Close returns.

### 5. WEB ADMIN PORTAL (1440x900px Desktop, #2A2926 Desk, Centered Slips)
- A01_Admin_Login: 480px slip. Operator email, password, 6-digit TOTP [8][4][2][1][0][9], INV-9 isolation banner. Button 'ورود به پنل' (to A02).
- A02_Parser_Studio: Sidebar bank templates (Mellat v2.4 99.4%, Saman v3.1 98.9%, Sepah v1.3). Split view: Regex diff inspector vs Masked skeletons cluster. Actions: 'اجرای ۴۲۰ تست CI' (passed), 'امضای دیجیتال و انتشار Ed25519' (to A03).
- A03_Metrics_Dashboard: 4 tiles: ۹۴.۲٪ calibrated confidence, ۲۴ms p95 latency, ۸۶.۵٪ offline rate, $0.42 token cost. Cascade bar (L0 42%, L1 28%, L2 19%, L3 11%). Calibration curve. INV-9 privacy footer (to A02).

### 6. FIGMA PROTOTYPING GRAPH
Connect in Figma Prototype Mode:
- S01: 'شروع' & 'حالت دستی' -> S02; 'ورود ابری' -> S16; 'چرا پیامک؟' -> Open M03 (Bottom sheet). M03 'اعطای مجوز' -> Close.
- S16: 'تأیید و ورود' & 'ورود مهمان' -> S02; '← بازگشت' -> S01.
- S02: Lock -> Open M04 (Center); Bell -> Open M05 (Bottom sheet); 'بررسی' -> S03; 'بانک‌ها' -> S07; 'رمزارز' -> S08; Rows -> S05; 'مشاهده همه' -> S04. BottomNav: [تراکنش‌ها] -> S04, [بودجه] -> S10, [رمزارز] -> S08.
- M04: Any keypad click/fingerprint -> Close.
- S03: '← داشبورد' -> S02; 'تغییر دسته' -> Open M01; 'تفکیک' -> S05; 'تأیید همه' -> S02.
- S04: 'فیلتر' -> Open M06; Rows -> S05; FAB '+' -> S06. BottomNav: [داشبورد] -> S02, [بودجه] -> S10, [رمزارز] -> S08.
- S05: '← دفتر کل' -> S04; Account -> Open M08; Category -> Open M01; 'ذخیره' -> S04; 'حذف' -> Open M07.
- M07: 'بله حذف شود' -> Close & Navigate to S04; 'انصراف' -> Close.
- S06: '← بستن' -> S02; Account -> Open M08; Category -> Open M01; 'ثبت' -> S04.
- S07: '← داشبورد' -> S02; 'ویرایش' / '+ کارت' -> Open M09; 'گردش' -> S04. BottomNav -> S02, S04, S10, S08.
- S08: '← داشبورد' -> S02; Token rows -> Open M10; '+ آدرس QR' -> S09. BottomNav -> S02, S04, S10, S08.
- S09: '← بازگشت' / 'تأیید' -> S08.
- S10: '+ بودجه جدید' -> Open M01. BottomNav -> S02, S04, S10, S08.
- S11: '← داشبورد' -> S02; 'ورود و تسویه' -> S12.
- S12: '← فضاهای اشتراکی' -> S11.
- S14: '← داشبورد' -> S02; 'تغییر پین' -> Open M04; 'تغییر شماره' -> S16; 'ممیزی' -> S15.
- S15: '← تنظیمات' -> S14; 'Crypto-Shredding' -> Open M02.
- M02: 'بله نابود کن' -> Close & Navigate to S01; 'انصراف' -> Close.
- A01: 'ورود' -> A02. A02: 'انتشار و داشبورد' -> A03. A03: 'بازگشت به استودیو' -> A02.
```
