import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/receipt_theme.dart';
import '../../core/theme/receipt_tokens.dart';
import '../../ui/receipt/receipt.dart';

/// Contract §1 widget catalog groups in canonical order.
enum ReceiptGalleryGroup {
  surface('Surface', 'سطح و کاغذ'),
  text('Text', 'متن و مبلغ'),
  action('Action', 'کنش و انتخاب'),
  input('Input', 'ورودی و صفحه کلید'),
  data('Data', 'ردیف و نمودار'),
  container('Container', 'قاب و ناوبری'),
  state('State', 'وضعیت و خطا');

  const ReceiptGalleryGroup(this.code, this.persianLabel);

  final String code;
  final String persianLabel;
}

/// Deterministic synthetic reference UTC timestamp used across gallery previews.
final DateTime galleryNowUtc = DateTime.utc(2026, 10, 16, 10, 30);

/// Builds ordered gallery list items in contract §1 group order.
List<Widget> buildGalleryItems(ReceiptGalleryGroup? filter) {
  final groups = filter == null
      ? ReceiptGalleryGroup.values
      : <ReceiptGalleryGroup>[filter];
  return [
    for (final group in groups) ..._buildGroupItems(group),
  ];
}

List<Widget> _buildGroupItems(ReceiptGalleryGroup group) => switch (group) {
  ReceiptGalleryGroup.surface => _surfaceItems(),
  ReceiptGalleryGroup.text => _textItems(),
  ReceiptGalleryGroup.action => _actionItems(),
  ReceiptGalleryGroup.input => _inputItems(),
  ReceiptGalleryGroup.data => _dataItems(),
  ReceiptGalleryGroup.container => _containerItems(),
  ReceiptGalleryGroup.state => _stateItems(),
};

class _GroupBannerCard extends StatelessWidget {
  const _GroupBannerCard({required this.group, required this.itemCount});

  final ReceiptGalleryGroup group;
  final int itemCount;

  @override
  Widget build(BuildContext context) => ReceiptSlip(
    edge: ReceiptEdge.top,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: '${group.code} · ${group.persianLabel}',
          count: '$itemCount',
        ),
        const SizedBox(height: ReceiptTokens.containerGap),
        const ReceiptDivider(style: ReceiptDividerStyle.total),
      ],
    ),
  );
}

class _ScenarioCard extends StatelessWidget {
  const _ScenarioCard({
    required this.title,
    this.note,
    required this.child,
  });

  final String title;
  final String? note;
  final Widget child;

  @override
  Widget build(BuildContext context) => ReceiptSlip(
    edge: ReceiptEdge.both,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: ReceiptTokens.ink,
          ),
        ),
        if (note != null) ...[
          const SizedBox(height: 2),
          Text(
            note!,
            style: const TextStyle(
              fontSize: 11,
              color: ReceiptTokens.fadedInk,
            ),
          ),
        ],
        const SizedBox(height: ReceiptTokens.containerGap),
        const ReceiptDivider(style: ReceiptDividerStyle.dashed),
        const SizedBox(height: ReceiptTokens.containerGap),
        child,
      ],
    ),
  );
}

/// Synthetic placeholder badge used where `004/T018` (`CategoryBadge`,
/// `CountBadge`, `ConfidenceMeter`) slots are pending from another contributor.
class _SyntheticBadge extends StatelessWidget {
  const _SyntheticBadge({
    required this.label,
    required this.ink,
    required this.tint,
    required this.textColor,
  });

  final String label;
  final Color ink;
  final Color tint;
  final Color textColor;

  @override
  Widget build(BuildContext context) => Container(
    padding: ReceiptTokens.sectionCountPadding,
    decoration: BoxDecoration(
      color: tint,
      border: Border.all(
        color: ink,
        width: ReceiptTokens.actionThinBorderWidth,
      ),
    ),
    child: Text(
      label,
      style: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w700,
        color: textColor,
      ),
    ),
  );
}

void _noop() {}

// ---------------------------------------------------------------------------
// 1. Surface
// ---------------------------------------------------------------------------

List<Widget> _surfaceItems() {
  const scenarios = <Widget>[
    _ScenarioCard(
      title: 'ReceiptSlip & DeskBackground',
      note: 'لبه دندانه‌دار پایین، دوطرفه و میز تیره',
      child: DeskBackground(
        child: Padding(
          padding: ReceiptTokens.slipPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ReceiptSlip(
                edge: ReceiptEdge.bottom,
                child: Text('لبه دندانه‌دار پایین (پیش‌فرض)'),
              ),
              SizedBox(height: ReceiptTokens.containerSectionGap),
              ReceiptSlip(
                edge: ReceiptEdge.both,
                child: Text('لبه دندانه‌دار بالا و پایین'),
              ),
            ],
          ),
        ),
      ),
    ),
    _ScenarioCard(
      title: 'SectionHeader',
      note: 'پیش‌فرض، شمارنده، و دکمه یا نشان انتهایی',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(title: 'تراکنش‌های اخیر'),
          SizedBox(height: ReceiptTokens.containerGap),
          SectionHeader(
            title: 'دفتر کل',
            count: '۴۲ تراکنش ثبت‌شده',
            trailing: ReceiptStamp(
              text: 'به‌روز',
              ink: ReceiptInk.teal,
              rotation: -2,
            ),
          ),
        ],
      ),
    ),
    _ScenarioCard(
      title: 'ReceiptDivider',
      note: 'چهار سبک خط‌چین، نقطه‌چین، جمع کل و مهر دوخطی',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('dashed', style: TextStyle(fontSize: 11)),
          SizedBox(height: 4),
          ReceiptDivider(style: ReceiptDividerStyle.dashed),
          SizedBox(height: ReceiptTokens.containerGap),
          Text('dotted', style: TextStyle(fontSize: 11)),
          SizedBox(height: 4),
          ReceiptDivider(style: ReceiptDividerStyle.dotted),
          SizedBox(height: ReceiptTokens.containerGap),
          Text('total', style: TextStyle(fontSize: 11)),
          SizedBox(height: 4),
          ReceiptDivider(style: ReceiptDividerStyle.total),
          SizedBox(height: ReceiptTokens.containerGap),
          Text('seal', style: TextStyle(fontSize: 11)),
          SizedBox(height: 4),
          ReceiptDivider(style: ReceiptDividerStyle.seal),
        ],
      ),
    ),
  ];

  return [
    _GroupBannerCard(
      group: ReceiptGalleryGroup.surface,
      itemCount: scenarios.length,
    ),
    ...scenarios,
  ];
}

// ---------------------------------------------------------------------------
// 2. Text
// ---------------------------------------------------------------------------

List<Widget> _textItems() {
  final todayMorning = DateTime.utc(2026, 10, 16, 6, 45);
  final yesterdayAfternoon = DateTime.utc(2026, 10, 15, 13, 0);
  final olderUtc = DateTime.utc(2026, 10, 12, 8, 15);
  final fiveMinsAgo = galleryNowUtc.subtract(const Duration(minutes: 5));

  final scenarios = <Widget>[
    const _ScenarioCard(
      title: 'AmountText',
      note: 'تغییر هم‌زمان با کنترل ریال / تومان و مقیاس متن پیش‌نمایش',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LeaderRow(
            label: Text('برداشت متوسط (debit · m)'),
            value: AmountText(
              minor: -284000,
              direction: AmountDirection.debit,
              size: AmountSize.m,
            ),
          ),
          SizedBox(height: ReceiptTokens.containerGap),
          LeaderRow(
            label: Text('واریز بزرگ (credit · l)'),
            value: AmountText(
              minor: 85000000,
              direction: AmountDirection.credit,
              size: AmountSize.l,
            ),
          ),
          SizedBox(height: ReceiptTokens.containerGap),
          LeaderRow(
            label: Text('انتقال خنثی (neutral · s)'),
            value: AmountText(
              minor: 50000000,
              direction: AmountDirection.neutral,
              size: AmountSize.s,
            ),
          ),
          SizedBox(height: ReceiptTokens.containerGap),
          AmountText(
            minor: 145000000,
            direction: AmountDirection.neutral,
            size: AmountSize.display,
            showCurrency: false,
          ),
          SizedBox(height: ReceiptTokens.containerGap),
          LeaderRow(
            label: Text('سقف int64'),
            value: AmountText(
              minor: 9223372036854775807,
              direction: AmountDirection.neutral,
              size: AmountSize.s,
            ),
          ),
        ],
      ),
    ),
    const _ScenarioCard(
      title: 'LeaderRow',
      note: 'عادی، تأکیدی و کوتاه‌سازی برچسب طولانی',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LeaderRow(
            label: Text('کارمزد شتاب'),
            value: AmountText(
              minor: -6000,
              direction: AmountDirection.debit,
            ),
          ),
          SizedBox(height: ReceiptTokens.containerGap),
          LeaderRow(
            label: Text('جمع کل ماه جاری'),
            emphasis: true,
            value: AmountText(
              minor: -12450000,
              direction: AmountDirection.debit,
            ),
          ),
          SizedBox(height: ReceiptTokens.containerGap),
          LeaderRow(
            label: Text(
              'عنوان بسیار طولانی برای بررسی رفتار برش متن در ردیف نقطه‌چین رسید',
            ),
            value: Text('تأیید‌شده'),
          ),
        ],
      ),
    ),
    _ScenarioCard(
      title: 'JalaliDateText',
      note: 'امروز، دیروز، تاریخ کامل و نسبی به وقت تهران',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LeaderRow(
            label: const Text('dayHeader (امروز)'),
            value: JalaliDateText(
              utc: todayMorning,
              format: JalaliDateFormat.dayHeader,
              clock: () => galleryNowUtc,
            ),
          ),
          const SizedBox(height: ReceiptTokens.containerGap),
          LeaderRow(
            label: const Text('dayHeader (دیروز)'),
            value: JalaliDateText(
              utc: yesterdayAfternoon,
              format: JalaliDateFormat.dayHeader,
              clock: () => galleryNowUtc,
            ),
          ),
          const SizedBox(height: ReceiptTokens.containerGap),
          LeaderRow(
            label: const Text('dateTime (قدیمی‌تر)'),
            value: JalaliDateText(
              utc: olderUtc,
              format: JalaliDateFormat.dateTime,
              clock: () => galleryNowUtc,
            ),
          ),
          const SizedBox(height: ReceiptTokens.containerGap),
          LeaderRow(
            label: const Text('time & relative'),
            value: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                JalaliDateText(
                  utc: todayMorning,
                  format: JalaliDateFormat.time,
                ),
                const Text(' • '),
                JalaliDateText(
                  utc: fiveMinsAgo,
                  format: JalaliDateFormat.relative,
                  clock: () => galleryNowUtc,
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  ];

  return [
    _GroupBannerCard(
      group: ReceiptGalleryGroup.text,
      itemCount: scenarios.length,
    ),
    ...scenarios,
  ];
}

// ---------------------------------------------------------------------------
// 3. Action
// ---------------------------------------------------------------------------

List<Widget> _actionItems() {
  const scenarios = <Widget>[
    _ScenarioCard(
      title: 'ReceiptButton',
      note: 'چهار گونه اصلی، ثانویه، مخرب، شبح؛ حالت نوار، غیرفعال و در حال بارگذاری',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ReceiptButton(
            label: 'ثبت تراکنش (primary · m)',
            icon: Icons.check,
            onPressed: _noop,
          ),
          SizedBox(height: ReceiptTokens.containerGap),
          ReceiptButton(
            label: 'تأیید و ادامه (primary · bar)',
            size: ReceiptButtonSize.bar,
            onPressed: _noop,
          ),
          SizedBox(height: ReceiptTokens.containerGap),
          ReceiptButton(
            label: 'انصراف (secondary)',
            variant: ReceiptButtonVariant.secondary,
            onPressed: _noop,
          ),
          SizedBox(height: ReceiptTokens.containerGap),
          ReceiptButton(
            label: 'حذف تراکنش (destructive)',
            variant: ReceiptButtonVariant.destructive,
            icon: Icons.delete_outline,
            onPressed: _noop,
          ),
          SizedBox(height: ReceiptTokens.containerGap),
          ReceiptButton(
            label: 'رد کردن (ghost)',
            variant: ReceiptButtonVariant.ghost,
            onPressed: _noop,
          ),
          SizedBox(height: ReceiptTokens.containerGap),
          Row(
            children: [
              Expanded(
                child: ReceiptButton(
                  label: 'غیرفعال',
                  onPressed: null,
                ),
              ),
              SizedBox(width: ReceiptTokens.containerGap),
              Expanded(
                child: ReceiptButton(
                  label: 'در حال ارسال',
                  loading: true,
                  onPressed: _noop,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
    _ScenarioCard(
      title: 'ReceiptIconButton (با نشان مصنوعی به جای 004/T018 CountBadge)',
      child: Wrap(
        spacing: ReceiptTokens.containerGap,
        runSpacing: ReceiptTokens.containerGap,
        children: [
          ReceiptIconButton(
            icon: Icons.tune,
            semanticLabel: 'فیلتر',
            onPressed: _noop,
          ),
          ReceiptIconButton(
            icon: Icons.notifications_outlined,
            semanticLabel: 'اعلان‌ها',
            badge: _SyntheticBadge(
              label: '۳',
              ink: ReceiptTokens.red,
              tint: ReceiptTokens.redTint,
              textColor: ReceiptTokens.redText,
            ),
            onPressed: _noop,
          ),
          ReceiptIconButton(
            icon: Icons.lock_outline,
            semanticLabel: 'قفل غیرفعال',
            onPressed: null,
          ),
        ],
      ),
    ),
    _InteractiveActionControlsCard(),
  ];

  return [
    _GroupBannerCard(
      group: ReceiptGalleryGroup.action,
      itemCount: scenarios.length,
    ),
    ...scenarios,
  ];
}

class _InteractiveActionControlsCard extends StatefulWidget {
  const _InteractiveActionControlsCard();

  @override
  State<_InteractiveActionControlsCard> createState() =>
      _InteractiveActionControlsCardState();
}

class _InteractiveActionControlsCardState
    extends State<_InteractiveActionControlsCard> {
  int _segmentTwo = 0;
  int _segmentThree = 1;
  bool _filterSelected = true;
  bool _choiceSelected = false;
  bool _checked = true;
  String _radioValue = 'rial';
  bool _switched = true;

  @override
  Widget build(BuildContext context) => _ScenarioCard(
    title: 'SegmentedToggle, ReceiptChip & Selection Rows',
    note: 'کنترل‌های تعاملی انتخاب و سوئیچ',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedToggle<int>(
          value: _segmentTwo,
          options: const [
            SegmentedOption(value: 0, label: 'هزینه'),
            SegmentedOption(value: 1, label: 'درآمد'),
          ],
          onChanged: (next) => setState(() => _segmentTwo = next),
        ),
        const SizedBox(height: ReceiptTokens.containerGap),
        SegmentedToggle<int>(
          value: _segmentThree,
          options: const [
            SegmentedOption(value: 0, label: 'همه'),
            SegmentedOption(value: 1, label: 'نیاز به بررسی'),
            SegmentedOption(value: 2, label: 'انتقال'),
          ],
          onChanged: (next) => setState(() => _segmentThree = next),
        ),
        const SizedBox(height: ReceiptTokens.containerSectionGap),
        Wrap(
          spacing: ReceiptTokens.containerGap,
          runSpacing: ReceiptTokens.containerGap,
          children: [
            ReceiptChip(
              label: 'فیلتر فعال',
              selected: _filterSelected,
              kind: ReceiptChipKind.filter,
              onPressed: () =>
                  setState(() => _filterSelected = !_filterSelected),
            ),
            ReceiptChip(
              label: 'انتخاب',
              selected: _choiceSelected,
              kind: ReceiptChipKind.choice,
              onPressed: () =>
                  setState(() => _choiceSelected = !_choiceSelected),
            ),
            const ReceiptChip(
              label: 'غیرفعال',
              selected: false,
              onPressed: null,
            ),
          ],
        ),
        const SizedBox(height: ReceiptTokens.containerSectionGap),
        CheckRow(
          label: 'فقط تراکنش‌های تاییدنشده',
          subtitle: 'نمایش پیامک‌های نیازمند بازبینی',
          value: _checked,
          onChanged: (next) => setState(() => _checked = next),
        ),
        const SizedBox(height: ReceiptTokens.containerGap),
        RadioRow<String>(
          label: 'نمایش به ریال',
          value: 'rial',
          groupValue: _radioValue,
          onChanged: (next) {
            if (next != null) setState(() => _radioValue = next);
          },
        ),
        const SizedBox(height: ReceiptTokens.containerGap),
        RadioRow<String>(
          label: 'نمایش به تومان',
          value: 'toman',
          groupValue: _radioValue,
          onChanged: (next) {
            if (next != null) setState(() => _radioValue = next);
          },
        ),
        const SizedBox(height: ReceiptTokens.containerGap),
        SwitchRow(
          label: 'تشخیص خودکار پیامک بانکی',
          value: _switched,
          onChanged: (next) => setState(() => _switched = next),
        ),
        const SizedBox(height: ReceiptTokens.containerGap),
        const CheckRow(
          label: 'گزینه قفل‌شده (غیرفعال)',
          value: false,
          onChanged: null,
        ),
      ],
    ),
  );
}

// ---------------------------------------------------------------------------
// 4. Input
// ---------------------------------------------------------------------------

List<Widget> _inputItems() {
  const scenarios = <Widget>[
    _TextFieldScenarioCard(),
    _AmountAndKeypadScenarioCard(),
    _PinAndOtpScenarioCard(),
    _SearchFieldScenarioCard(),
    _JalaliPickerScenarioCard(),
  ];

  return [
    _GroupBannerCard(
      group: ReceiptGalleryGroup.input,
      itemCount: scenarios.length,
    ),
    ...scenarios,
  ];
}

class _TextFieldScenarioCard extends StatefulWidget {
  const _TextFieldScenarioCard();

  @override
  State<_TextFieldScenarioCard> createState() => _TextFieldScenarioCardState();
}

class _TextFieldScenarioCardState extends State<_TextFieldScenarioCard> {
  final TextEditingController _textController = TextEditingController(
    text: 'خرید نان و صبحانه',
  );

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _ScenarioCard(
    title: 'ReceiptTextField',
    note: 'پرشده، راهنما، خطا، چپ‌چین مونو و غیرفعال',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ReceiptTextField(
          label: 'شرح هزینه',
          controller: _textController,
          helper: 'حداکثر ۶۰ نویسه',
        ),
        const SizedBox(height: ReceiptTokens.containerGap),
        const ReceiptTextField(
          label: 'آدرس عمومی کیف‌پول',
          hint: '0x71C...89A',
          ltr: true,
          mono: true,
          error: 'فرمت آدرس نامعتبر است',
        ),
        const SizedBox(height: ReceiptTokens.containerGap),
        const ReceiptTextField(
          label: 'فیلد فقط‌خواندنی (غیرفعال)',
          hint: 'غیرقابل ویرایش',
          enabled: false,
        ),
      ],
    ),
  );
}

class _AmountAndKeypadScenarioCard extends StatefulWidget {
  const _AmountAndKeypadScenarioCard();

  @override
  State<_AmountAndKeypadScenarioCard> createState() =>
      _AmountAndKeypadScenarioCardState();
}

class _AmountAndKeypadScenarioCardState
    extends State<_AmountAndKeypadScenarioCard> {
  final AmountFieldController _amountController = AmountFieldController(
    initialMinor: 284000,
  );
  String _lastKey = '—';

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _ScenarioCard(
    title: 'AmountField & NumericKeypad',
    note: 'همگام با کلید‌های صفحه‌کلید عدد و واحد پولی پیش‌نمایش',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AmountField(
          controller: _amountController,
          label: 'مبلغ تراکنش',
          helper: 'از صفحه‌کلید زیر برای تست استفاده کنید',
        ),
        const SizedBox(height: ReceiptTokens.containerGap),
        const AmountField(
          label: 'مبلغ با خطا',
          error: 'مبلغ باید بزرگ‌تر از صفر باشد',
        ),
        const SizedBox(height: ReceiptTokens.containerGap),
        NumericKeypad(
          variant: NumericKeypadVariant.amount,
          onKey: (key) {
            _amountController.applyNumericKey(key);
            setState(() => _lastKey = key.toString());
          },
        ),
        const SizedBox(height: ReceiptTokens.containerGap),
        LeaderRow(
          label: const Text('آخرین کلید'),
          value: Text(_lastKey, style: ReceiptTheme.monoStyle(fontSize: 11)),
        ),
      ],
    ),
  );
}

class _PinAndOtpScenarioCard extends StatefulWidget {
  const _PinAndOtpScenarioCard();

  @override
  State<_PinAndOtpScenarioCard> createState() => _PinAndOtpScenarioCardState();
}

class _PinAndOtpScenarioCardState extends State<_PinAndOtpScenarioCard> {
  int _pinFilled = 2;
  bool _pinError = false;
  String _otpValue = '';

  @override
  Widget build(BuildContext context) => _ScenarioCard(
    title: 'PinDots, NumericKeypad (pin) & OtpBoxes',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: PinDots(
            filled: _pinFilled,
            error: _pinError,
            errorText: _pinError ? 'رمز اشتباه است' : null,
          ),
        ),
        const SizedBox(height: ReceiptTokens.containerGap),
        Row(
          children: [
            Expanded(
              child: ReceiptButton(
                label: 'افزودن رقم پین',
                variant: ReceiptButtonVariant.secondary,
                onPressed: () => setState(() {
                  _pinFilled = (_pinFilled + 1) % 5;
                  _pinError = false;
                }),
              ),
            ),
            const SizedBox(width: ReceiptTokens.containerGap),
            Expanded(
              child: ReceiptButton(
                label: 'حالت خطای پین',
                variant: ReceiptButtonVariant.destructive,
                onPressed: () => setState(() => _pinError = !_pinError),
              ),
            ),
          ],
        ),
        const SizedBox(height: ReceiptTokens.containerGap),
        NumericKeypad(
          variant: NumericKeypadVariant.pin,
          showBiometric: true,
          onKey: (key) => setState(() {
            if (key is NumericDigitKey) {
              _pinFilled = (_pinFilled + 1) % 5;
              _pinError = false;
            } else if (key is NumericDeleteKey && _pinFilled > 0) {
              _pinFilled--;
            }
          }),
        ),
        const SizedBox(height: ReceiptTokens.containerSectionGap),
        OtpBoxes(
          onChanged: (value) => setState(() => _otpValue = value),
          onCompleted: (code) => setState(() => _otpValue = code),
        ),
        const SizedBox(height: ReceiptTokens.containerGap),
        LeaderRow(
          label: const Text('کد واردشده'),
          value: Text(_otpValue.isEmpty ? '—' : toPersianDigits(_otpValue)),
        ),
      ],
    ),
  );
}

class _SearchFieldScenarioCard extends StatefulWidget {
  const _SearchFieldScenarioCard();

  @override
  State<_SearchFieldScenarioCard> createState() =>
      _SearchFieldScenarioCardState();
}

class _SearchFieldScenarioCardState extends State<_SearchFieldScenarioCard> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _ScenarioCard(
    title: 'SearchField (۲۵۰ میلی‌ثانیه debounce)',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SearchField(
          controller: _searchController,
          hint: 'جستجوی پذیرنده یا مبلغ...',
          onChanged: (q) => setState(() => _searchQuery = q),
        ),
        const SizedBox(height: ReceiptTokens.containerGap),
        LeaderRow(
          label: const Text('عبارت جستجو'),
          value: Text(_searchQuery.isEmpty ? 'خالی' : _searchQuery),
        ),
      ],
    ),
  );
}

class _JalaliPickerScenarioCard extends StatefulWidget {
  const _JalaliPickerScenarioCard();

  @override
  State<_JalaliPickerScenarioCard> createState() =>
      _JalaliPickerScenarioCardState();
}

class _JalaliPickerScenarioCardState extends State<_JalaliPickerScenarioCard> {
  DateTime _selectedUtc = DateTime.utc(2026, 10, 16, 6, 45);

  Future<void> _openJalaliPicker() async {
    final picked = await showJalaliPicker(
      context,
      value: _selectedUtc,
      min: DateTime.utc(2025, 3, 21),
      max: DateTime.utc(2027, 3, 20),
      clock: () => galleryNowUtc,
    );
    if (picked != null && mounted) {
      setState(() => _selectedUtc = picked);
    }
  }

  @override
  Widget build(BuildContext context) => _ScenarioCard(
    title: 'JalaliDateTimeField + showJalaliPicker (c01)',
    note: 'انتخاب تاریخ و ساعت شمسی در برگه پایین',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        JalaliDateTimeField(
          value: _selectedUtc,
          min: DateTime.utc(2025, 3, 21),
          max: DateTime.utc(2027, 3, 20),
          clock: () => galleryNowUtc,
          helper: 'برای تغییر روی فیلد یا دکمه پایین ضربه بزنید',
          onChanged: (next) => setState(() => _selectedUtc = next),
        ),
        const SizedBox(height: ReceiptTokens.containerGap),
        ReceiptButton(
          key: const ValueKey('gallery-open-jalali-picker'),
          label: 'باز کردن انتخابگر تاریخ شمسی (c01)',
          icon: Icons.calendar_today_outlined,
          variant: ReceiptButtonVariant.secondary,
          onPressed: _openJalaliPicker,
        ),
      ],
    ),
  );
}

// ---------------------------------------------------------------------------
// 5. Data
// ---------------------------------------------------------------------------

List<Widget> _dataItems() {
  final scenarios = <Widget>[
    _ScenarioCard(
      title: 'LedgerRow',
      note: 'برداشت لاتین نیازمند بررسی، واریز طولانی فارسی، و انتقال داخلی',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LedgerRow(
            merchant: 'SNAPP*TRIP PAYMENT GATEWAY',
            categoryBadge: const _SyntheticBadge(
              label: 'حمل‌ونقل',
              ink: ReceiptTokens.teal,
              tint: ReceiptTokens.tealTint,
              textColor: ReceiptTokens.tealText,
            ),
            amountMinor: -960000,
            direction: AmountDirection.debit,
            subtitle: 'بانک ملت • ۱۰:۱۵ • کارت ۴۵۱۲',
            stamp: const ReceiptStamp(text: 'AI', ink: ReceiptInk.blue),
            needsReview: true,
            reviewMarker: const _SyntheticBadge(
              label: 'نیاز به بررسی',
              ink: ReceiptTokens.blue,
              tint: ReceiptTokens.blueTint,
              textColor: ReceiptTokens.blueText,
            ),
            onTap: _noop,
          ),
          const ReceiptDivider(style: ReceiptDividerStyle.dotted),
          LedgerRow(
            merchant: 'واریز حقوق شرکت فناوری پردازش داده',
            categoryBadge: const _SyntheticBadge(
              label: 'درآمد',
              ink: ReceiptTokens.green,
              tint: ReceiptTokens.greenTint,
              textColor: ReceiptTokens.greenText,
            ),
            amountMinor: 85000000,
            direction: AmountDirection.credit,
            subtitle: 'بلوبانک • دیروز ۱۶:۳۰',
            onTap: _noop,
          ),
          const ReceiptDivider(style: ReceiptDividerStyle.dotted),
          LedgerRow(
            merchant: 'انتقال داخلی بین‌حساب',
            categoryBadge: const _SyntheticBadge(
              label: 'انتقال',
              ink: ReceiptTokens.purple,
              tint: ReceiptTokens.purpleTint,
              textColor: ReceiptTokens.purpleText,
            ),
            amountMinor: 50000000,
            direction: AmountDirection.neutral,
            subtitle: 'ملت به بلوبانک • بدون اثر در هزینه کل',
            onTap: _noop,
          ),
        ],
      ),
    ),
    const _ScenarioCard(
      title: 'ReviewCard',
      note: 'پیشنهاد تکی و چندگزینه‌ای P2P با نشان مصنوعی برای جایگاه‌های T018',
      child: ReviewCard(
        merchant: 'کافه نادری',
        subtitle: 'بانک ملت • ۲ ساعت پیش',
        amountMinor: -284000,
        direction: AmountDirection.debit,
        suggestionTitle: 'خوراک و کافه',
        stamp: ReceiptStamp(text: '! مبهم', ink: ReceiptInk.amber),
        suggestedCategory: _SyntheticBadge(
          label: 'کافه و رستوران',
          ink: ReceiptTokens.amber,
          tint: ReceiptTokens.amberTint,
          textColor: ReceiptTokens.amberText,
        ),
        confidence: _SyntheticBadge(
          label: 'اطمینان ۶۸٪',
          ink: ReceiptTokens.blue,
          tint: ReceiptTokens.blueTint,
          textColor: ReceiptTokens.blueText,
        ),
        rationale: 'نام پذیرنده با دسته «کافه» هم‌خوانی دارد.',
        options: [
          ReviewSuggestionOption(
            label: 'انتقال به دوست',
            onPressed: _noop,
          ),
          ReviewSuggestionOption(
            label: 'کافه و رستوران',
            selected: true,
            onPressed: _noop,
          ),
        ],
        primaryAction: ReceiptButton(
          label: 'تأیید',
          onPressed: _noop,
        ),
        secondaryAction: ReceiptButton(
          label: 'تغییر دسته',
          variant: ReceiptButtonVariant.secondary,
          onPressed: _noop,
        ),
      ),
    ),
    const _ScenarioCard(
      title: 'ReceiptStamp (شش رنگ جوهر و چرخش‌های مجاز)',
      child: Wrap(
        spacing: ReceiptTokens.containerGap,
        runSpacing: ReceiptTokens.containerSectionGap,
        children: [
          ReceiptStamp(text: 'تأیید‌شده', ink: ReceiptInk.green, rotation: -4),
          ReceiptStamp(text: 'فقط‌خواندنی', ink: ReceiptInk.teal, rotation: 2),
          ReceiptStamp(text: '! مبهم', ink: ReceiptInk.amber, rotation: -3),
          ReceiptStamp(text: 'به‌زودی', ink: ReceiptInk.purple, rotation: 4),
          ReceiptStamp(text: 'AI', ink: ReceiptInk.blue, rotation: -2),
          ReceiptStamp(text: 'حذف‌شده', ink: ReceiptInk.red, rotation: 5),
        ],
      ),
    ),
    _ScenarioCard(
      title: 'BankCardSlip',
      note: 'رنگ‌های کارت بانکی، کارت اصلی و کیف‌پول نقدی',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BankCardSlip.data(
            clock: () => galleryNowUtc,
            data: BankCardSlipData(
              id: 'mellat-primary',
              kind: BankCardSlipKind.bankCard,
              bankOrMonogram: 'بانک ملت',
              alias: 'کارت روزمره',
              lastFour: '4512',
              balanceRials: 42500000,
              balanceSource: BankCardBalanceSource.reported,
              lastMessageAt: galleryNowUtc.subtract(const Duration(hours: 2)),
              isPrimary: true,
              color: BankCardColor.red,
            ),
          ),
          const SizedBox(height: ReceiptTokens.containerGap),
          BankCardSlip.data(
            clock: () => galleryNowUtc,
            data: BankCardSlipData(
              id: 'blu-savings',
              kind: BankCardSlipKind.bankCard,
              bankOrMonogram: 'بلوبانک',
              alias: 'پس‌انداز',
              lastFour: '8819',
              balanceRials: 120000000,
              balanceSource: BankCardBalanceSource.computed,
              color: BankCardColor.blue,
            ),
          ),
          const SizedBox(height: ReceiptTokens.containerGap),
          BankCardSlip.data(
            clock: () => galleryNowUtc,
            data: BankCardSlipData(
              id: 'cash-wallet',
              kind: BankCardSlipKind.cash,
              bankOrMonogram: 'نقد',
              alias: 'کیف پول نقدی',
              balanceRials: 3500000,
              balanceSource: BankCardBalanceSource.manual,
              color: BankCardColor.amber,
            ),
          ),
        ],
      ),
    ),
    const _ScenarioCard(
      title: 'ReceiptProgressBar (۰٪، ۴۵٪، ۱۰۰٪ و ۱۲۰٪)',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ReceiptProgressBar(
            label: 'خالی (۰٪)',
            fraction: (0, 100),
            ink: ReceiptInk.blue,
          ),
          SizedBox(height: ReceiptTokens.containerGap),
          ReceiptProgressBar(
            label: 'خوراک (۴۵٪)',
            fraction: (45, 100),
            ink: ReceiptInk.teal,
          ),
          SizedBox(height: ReceiptTokens.containerGap),
          ReceiptProgressBar(
            label: 'حمل‌ونقل (۱۰۰٪)',
            fraction: (100, 100),
            ink: ReceiptInk.amber,
          ),
          SizedBox(height: ReceiptTokens.containerGap),
          ReceiptProgressBar(
            label: 'تفریح (۱۲۰٪)',
            fraction: (120, 100),
            ink: ReceiptInk.red,
          ),
        ],
      ),
    ),
    const _ScenarioCard(
      title: 'DonutChart (توزیع پرتفو و دسته‌بندی)',
      child: DonutChart(
        centerLabel: '۴ دارایی',
        segments: [
          ('تتر', 45000000, ReceiptInk.teal),
          ('بیت‌کوین', 32000000, ReceiptInk.amber),
          ('اتریوم', 18000000, ReceiptInk.blue),
          ('سایر', 5000000, ReceiptInk.purple),
        ],
      ),
    ),
    ReceiptSlip(
      edge: ReceiptEdge.both,
      child: Container(
        padding: const EdgeInsets.all(ReceiptTokens.containerSectionGap),
        decoration: BoxDecoration(
          color: ReceiptTokens.softYellow.withValues(alpha: 0.35),
          border: Border.all(
            color: ReceiptTokens.ink,
            width: ReceiptTokens.actionThinBorderWidth,
          ),
        ),
        child: const Text(
          'وضعیت تکمیل کاتالوگ (004/T018): اجزای CategoryBadge، CountBadge و ConfidenceMeter در مالکیت تسک 004/T018 هستند و تا زمان ادغام آن تسک، در گالری با نشان‌های مصنوعی نمایش داده می‌شوند.',
          style: TextStyle(
            fontSize: 11,
            color: ReceiptTokens.ink,
          ),
        ),
      ),
    ),
  ];

  return [
    _GroupBannerCard(
      group: ReceiptGalleryGroup.data,
      itemCount: scenarios.length,
    ),
    ...scenarios,
  ];
}

// ---------------------------------------------------------------------------
// 6. Container
// ---------------------------------------------------------------------------

List<Widget> _containerItems() {
  const scenarios = <Widget>[
    _ScenarioCard(
      title: 'ReceiptTopBar',
      child: ReceiptTopBar(
        title: 'دفتر کل تراکنش‌ها',
        subtitle: 'مرتب‌سازی بر اساس تاریخ تهران',
        leading: ReceiptIconButton(
          icon: Icons.arrow_back,
          semanticLabel: 'بازگشت',
          onPressed: _noop,
        ),
        actions: [
          ReceiptIconButton(
            icon: Icons.search,
            semanticLabel: 'جستجو',
            onPressed: _noop,
          ),
        ],
      ),
    ),
    _TapeNavAndModalsScenarioCard(),
  ];

  return [
    _GroupBannerCard(
      group: ReceiptGalleryGroup.container,
      itemCount: scenarios.length,
    ),
    ...scenarios,
  ];
}

class _TapeNavAndModalsScenarioCard extends StatefulWidget {
  const _TapeNavAndModalsScenarioCard();

  @override
  State<_TapeNavAndModalsScenarioCard> createState() =>
      _TapeNavAndModalsScenarioCardState();
}

class _TapeNavAndModalsScenarioCardState
    extends State<_TapeNavAndModalsScenarioCard> {
  int _navIndex = 0;

  void _openSampleSheet() {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: ReceiptTokens.paper,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        builder: (sheetContext) => ReceiptSheet(
          title: 'نمونه برگه پایین (ReceiptSheet)',
          subtitle: 'گوشه تیز ۰ پیکسل با سرصفحه ثابت و پایین‌نویس چسبان',
          onClose: () => Navigator.of(sheetContext).pop(),
          body: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LeaderRow(
                label: Text('کارت مبدأ'),
                value: Text('بانک ملت •••• ۴۵۱۲'),
              ),
              SizedBox(height: ReceiptTokens.containerGap),
              LeaderRow(
                label: Text('مبلغ نمونه'),
                value: AmountText(
                  minor: -284000,
                  direction: AmountDirection.debit,
                ),
              ),
            ],
          ),
          footer: ReceiptButton(
            label: 'بستن برگه',
            onPressed: () => Navigator.of(sheetContext).pop(),
          ),
        ),
      ),
    );
  }

  void _openSampleConfirmDialog() {
    unawaited(
      showDialog<void>(
        context: context,
        builder: (dialogContext) => ConfirmDialog(
          title: 'حذف تراکنش نمونه',
          body: 'این تراکنش به زباله‌دان منتقل می‌شود و تا ۳۰ روز قابل بازگردانی است.',
          destructive: true,
          confirmLabel: 'حذف',
          summaryRows: const [
            LeaderRow(
              label: Text('پذیرنده'),
              value: Text('کافه نادری'),
            ),
            SizedBox(height: 4),
            LeaderRow(
              label: Text('مبلغ'),
              value: AmountText(
                minor: -284000,
                direction: AmountDirection.debit,
              ),
            ),
          ],
          onConfirm: () => Navigator.of(dialogContext).pop(),
          onCancel: () => Navigator.of(dialogContext).pop(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => _ScenarioCard(
    title: 'ReceiptTapeNav, ReceiptSheet & ConfirmDialog',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ReceiptTapeNav(
          currentIndex: _navIndex,
          onTap: (index) => setState(() => _navIndex = index),
        ),
        const SizedBox(height: ReceiptTokens.containerSectionGap),
        ReceiptButton(
          key: const ValueKey('gallery-open-sheet'),
          label: 'باز کردن برگه پایین (ReceiptSheet)',
          variant: ReceiptButtonVariant.secondary,
          onPressed: _openSampleSheet,
        ),
        const SizedBox(height: ReceiptTokens.containerGap),
        ReceiptButton(
          key: const ValueKey('gallery-open-dialog'),
          label: 'باز کردن گفت‌وگوی تأیید (ConfirmDialog)',
          variant: ReceiptButtonVariant.destructive,
          onPressed: _openSampleConfirmDialog,
        ),
      ],
    ),
  );
}

// ---------------------------------------------------------------------------
// 7. State (c02, c03, c04, StaleBanner)
// ---------------------------------------------------------------------------

List<Widget> _stateItems() {
  const scenarios = <Widget>[
    _ScenarioCard(
      title: 'SkeletonRow & SkeletonSlip (c02)',
      note: 'اسکلت بارگذاری با پالس هماهنگ ۱.۲ ثانیه‌ای',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SkeletonRow(titleWidth: 120, subtitleWidth: 72),
          SizedBox(height: ReceiptTokens.containerGap),
          SkeletonSlip(rowCount: 2, showSummary: false),
        ],
      ),
    ),
    _EmptyStatesScenarioCard(),
    _FeedbackAndStaleScenarioCard(),
  ];

  return [
    _GroupBannerCard(
      group: ReceiptGalleryGroup.state,
      itemCount: scenarios.length,
    ),
    ...scenarios,
  ];
}

class _EmptyStatesScenarioCard extends StatelessWidget {
  const _EmptyStatesScenarioCard();

  @override
  Widget build(BuildContext context) => _ScenarioCard(
    title: 'EmptySlip (c03)',
    note: 'پنج گونه تاییدشده داشبورد، دفتر کل، صف بررسی، کارت‌ها و رمزارز',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EmptySlip.dashboard(
          onAddTransaction: _noop,
          onGrantPermission: _noop,
        ),
        const SizedBox(height: ReceiptTokens.containerGap),
        EmptySlip.ledger(onClearFilters: _noop),
        const SizedBox(height: ReceiptTokens.containerGap),
        const EmptySlip.review(),
        const SizedBox(height: ReceiptTokens.containerGap),
        EmptySlip.cards(onAddCard: _noop),
        const SizedBox(height: ReceiptTokens.containerGap),
        EmptySlip.crypto(onAddAddress: _noop),
      ],
    ),
  );
}

class _FeedbackAndStaleScenarioCard extends StatefulWidget {
  const _FeedbackAndStaleScenarioCard();

  @override
  State<_FeedbackAndStaleScenarioCard> createState() =>
      _FeedbackAndStaleScenarioCardState();
}

class _FeedbackAndStaleScenarioCardState
    extends State<_FeedbackAndStaleScenarioCard> {
  String _lastStateAction = '—';

  void _showDemoSnackbar() {
    setState(() => _lastStateAction = 'نمایش اعلان بازگردانی');
    unawaited(
      ReceiptSnackbar.show(
        context,
        message: 'تراکنش «کافه نادری» به زباله‌دان منتقل شد',
        actionLabel: 'بازگردانی',
        variant: ReceiptSnackbarVariant.undo,
        onAction: () {
          if (mounted) {
            setState(() => _lastStateAction = 'بازگردانی انجام شد');
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => _ScenarioCard(
    title: 'InlineErrorBanner, ReceiptSnackbar (c04) & StaleBanner',
    note: 'نوار خطای قرمز، اعلان پایین صفحه و وضعیت تازگی داده‌ها',
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InlineErrorBanner(
          title: 'خطا در همگام‌سازی',
          message: 'اتصال به سرور برقرار نشد. داده‌های محلی همچنان در دسترس است.',
          retry: () => setState(() => _lastStateAction = 'تلاش مجدد خطا'),
        ),
        const SizedBox(height: ReceiptTokens.containerGap),
        const ReceiptSnackbar(
          message: 'نمونه خطای همگام‌سازی',
          badgeLabel: 'آفلاین',
          variant: ReceiptSnackbarVariant.error,
        ),
        const SizedBox(height: ReceiptTokens.containerGap),
        const ReceiptSnackbar(
          message: 'دسته‌بندی با موفقیت ذخیره شد',
          variant: ReceiptSnackbarVariant.success,
        ),
        const SizedBox(height: ReceiptTokens.containerGap),
        ReceiptButton(
          key: const ValueKey('gallery-show-snackbar'),
          label: 'نمایش اعلان بازگردانی (ReceiptSnackbar)',
          icon: Icons.undo,
          onPressed: _showDemoSnackbar,
        ),
        const SizedBox(height: ReceiptTokens.containerSectionGap),
        StaleBanner(
          since: galleryNowUtc.subtract(const Duration(minutes: 2)),
          clock: () => galleryNowUtc,
          onRetry: () => setState(() => _lastStateAction = 'تازه‌سازی تازه'),
        ),
        const SizedBox(height: ReceiptTokens.containerGap),
        StaleBanner(
          since: galleryNowUtc.subtract(const Duration(minutes: 18)),
          clock: () => galleryNowUtc,
          onRetry: () => setState(() => _lastStateAction = 'تازه‌سازی کهنه'),
        ),
        const SizedBox(height: ReceiptTokens.containerGap),
        LeaderRow(
          label: const Text('آخرین کنش وضعیت'),
          value: Text(_lastStateAction),
        ),
      ],
    ),
  );
}
