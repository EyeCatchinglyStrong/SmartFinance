import 'package:flutter/material.dart';

import '../../core/theme/calm_components.dart';
import '../../core/theme/calm_tokens.dart';

class SmsRationaleSheetV2 extends StatelessWidget {
  const SmsRationaleSheetV2({
    super.key,
    required this.examples,
    required this.onGrant,
    required this.onClose,
  });

  final List<({String label, String sender})> examples;
  final VoidCallback? onGrant;
  final VoidCallback onClose;

  static const _heading = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w800,
    color: CalmTokens.ink,
  );
  static const _body = TextStyle(
    fontSize: 11,
    height: 1.7,
    color: CalmTokens.muted,
  );

  @override
  Widget build(BuildContext context) {
    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: CalmTokens.switchOff,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const CircleAvatar(
              radius: 15,
              backgroundColor: CalmTokens.teal50,
              child: Icon(
                Icons.shield_outlined,
                size: 16,
                color: CalmTokens.teal,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'چرا حسابچی به پیامک نیاز دارد؟',
                style: _heading.copyWith(fontSize: 15),
              ),
            ),
            IconButton(
              tooltip: 'بستن',
              onPressed: onClose,
              icon: const CircleAvatar(
                radius: 18,
                backgroundColor: CalmTokens.bg,
                child: Icon(Icons.close, size: 19, color: CalmTokens.ink2),
              ),
            ),
          ],
        ),
        const Text(
          'پیامک‌های بانکی روی همین گوشی پردازش می‌شوند.',
          style: _body,
        ),
        const SizedBox(height: 10),
      ],
    );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Panel(
          color: CalmTokens.green50,
          child: Column(
            children: [
              Text(
                'پردازش پیامک، ۱۰۰٪ آفلاین',
                textAlign: TextAlign.center,
                style: _heading.copyWith(color: CalmTokens.greenDark),
              ),
              Text(
                'متن پیامک از گوشی خارج نمی‌شود.',
                textAlign: TextAlign.center,
                style: _body.copyWith(color: CalmTokens.greenDark),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _Panel(
          color: CalmTokens.card,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                runSpacing: 4,
                children: [
                  Text('فیلتر اختصاصی پیامک‌های بانکی', style: _heading),
                  CalmPillBadge(label: 'فقط سرشماره‌های معتبر'),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'حسابچی فقط پیامک‌های فرستنده‌های بانکی تأییدشده را برای ثبت خودکار تراکنش‌ها بررسی می‌کند.',
                style: _body,
              ),
              if (examples.isNotEmpty) ...[
                const SizedBox(height: 8),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth;
                    final single =
                        width < 260 ||
                        MediaQuery.textScalerOf(context).scale(11) > 16;
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final bank in examples.take(4))
                          Container(
                            width: single ? width : (width - 8) / 2,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: CalmTokens.bg,
                              borderRadius: BorderRadius.circular(
                                CalmTokens.radiusSm,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  bank.label,
                                  style: _heading.copyWith(fontSize: 11.5),
                                ),
                                Text(
                                  bank.sender,
                                  textDirection: TextDirection.ltr,
                                  style: _body.copyWith(
                                    fontFamily: 'IBM Plex Mono',
                                    fontSize: 10.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        const _Panel(
          color: CalmTokens.bg,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('اطلاعات چگونه پردازش می‌شوند؟', style: _heading),
              SizedBox(height: 6),
              _PrivacyRule('مبلغ تراکنش', 'استخراج روی گوشی'),
              _PrivacyRule('نام فروشگاه یا پذیرنده', 'حذف مشخصات شخصی'),
              _PrivacyRule(
                'شماره کارت یا حساب',
                'فقط ۴ رقم آخر',
                private: true,
              ),
              _PrivacyRule('مانده حساب', 'محرمانه', private: true),
              _PrivacyRule(
                'پیامک شخصی و کد ورود',
                'نادیده گرفته می‌شود',
                private: true,
              ),
            ],
          ),
        ),
      ],
    );
    final actions = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(CalmTokens.radiusPill),
            boxShadow: CalmTokens.primaryShadow,
          ),
          child: ElevatedButton(
            key: const Key('m03_grant_button'),
            onPressed: onGrant,
            child: const Text(
              'متوجه شدم؛ تأیید دسترسی و ورود',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        TextButton(
          key: const Key('m03_back_button'),
          onPressed: onClose,
          style: TextButton.styleFrom(foregroundColor: CalmTokens.muted),
          child: const Text('بازگشت به صفحه دسترسی‌ها'),
        ),
      ],
    );
    return Material(
      color: CalmTokens.card,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(CalmTokens.radiusSheet),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 4),
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxHeight < 460 ||
                  MediaQuery.textScalerOf(context).scale(14) > 24) {
                return SingleChildScrollView(
                  child: Column(children: [header, details, actions]),
                );
              }
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  header,
                  Flexible(child: SingleChildScrollView(child: details)),
                  actions,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(CalmTokens.radius),
      border: color == CalmTokens.card
          ? Border.all(color: CalmTokens.line)
          : null,
    ),
    child: child,
  );
}

class _PrivacyRule extends StatelessWidget {
  const _PrivacyRule(this.label, this.action, {this.private = false});

  final String label;
  final String action;
  final bool private;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 4),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: CalmTokens.line)),
    ),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      runSpacing: 4,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11.5, color: CalmTokens.ink),
        ),
        CalmPillBadge(
          label: action,
          foregroundColor: private ? CalmTokens.redDark : CalmTokens.greenDark,
          backgroundColor: private ? CalmTokens.red50 : CalmTokens.green50,
        ),
      ],
    ),
  );
}
