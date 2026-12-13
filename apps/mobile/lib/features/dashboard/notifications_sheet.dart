import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format/money.dart';
import '../../core/theme/app_design_system.dart';
import '../../core/theme/calm_components.dart';
import '../../core/theme/calm_tokens.dart';
import '../../core/theme/receipt_tokens.dart';
import '../../data/local/app_database.dart' as db;
import '../../data/local/repositories/notification_repository.dart';
import '../../ui/receipt/receipt.dart';
import 'dashboard_provider.dart';
import 'notification_renderer.dart';

/// M05 Notifications bottom sheet backed by local Drift notifications and [NotificationRenderer].
class NotificationsSheet extends ConsumerWidget {
  const NotificationsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(activeNotificationsProvider);
    final currencyMode = ref.watch(currencyModeProvider);
    final locale = Localizations.maybeLocaleOf(context) ?? const Locale('fa');
    final isCalm = context.isCalmV2;

    if (isCalm) {
      return SafeArea(
        top: false,
        child: Container(
          decoration: const BoxDecoration(
            color: CalmTokens.card,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(CalmTokens.radiusSheet),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: CalmTokens.switchOff,
                    borderRadius: BorderRadius.circular(CalmTokens.radiusPill),
                  ),
                ),
              ),
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'اعلان‌ها',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: CalmTokens.ink,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'رویدادها و هشدارهای اخیر',
                          style: TextStyle(
                            fontSize: 12,
                            color: CalmTokens.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  CalmCircleButton(
                    icon: Icons.close_rounded,
                    semanticLabel: 'بستن',
                    size: 36,
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              notificationsAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (_, _) => const _EmptyNotifications(),
                data: (items) {
                  if (items.isEmpty) return const _EmptyNotifications();
                  return ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(context).height * 0.58,
                    ),
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              InkWell(
                                borderRadius: BorderRadius.circular(
                                  CalmTokens.radiusPill,
                                ),
                                onTap: () async {
                                  try {
                                    final repo = await ref.read(
                                      notificationRepositoryProvider.future,
                                    );
                                    await repo.markAllRead();
                                  } catch (_) {}
                                },
                                child: const CalmPillBadge(
                                  label: 'خواندن همه',
                                  icon: Icons.done_all_rounded,
                                ),
                              ),
                              const Spacer(),
                              InkWell(
                                borderRadius: BorderRadius.circular(
                                  CalmTokens.radiusPill,
                                ),
                                onTap: () async {
                                  try {
                                    final repo = await ref.read(
                                      notificationRepositoryProvider.future,
                                    );
                                    await repo.dismissAll();
                                  } catch (_) {}
                                },
                                child: const CalmPillBadge(
                                  label: 'پاک کردن همه',
                                  backgroundColor: CalmTokens.segBg,
                                  foregroundColor: CalmTokens.muted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ...items.map(
                            (item) => _NotificationTile(
                              item: item,
                              locale: locale,
                              currencyMode: currencyMode,
                              isCalm: true,
                              onTap: (route) async {
                                try {
                                  final repo = await ref.read(
                                    notificationRepositoryProvider.future,
                                  );
                                  await repo.markRead(item.id);
                                } catch (_) {}
                                if (!context.mounted) return;
                                Navigator.of(context).pop();
                                if (route != null && route.isNotEmpty) {
                                  context.go(route);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      );
    }

    return ReceiptSheet(
      title: 'اعلان‌ها',
      subtitle: 'رویدادها و هشدارهای اخیر',
      onClose: () => Navigator.of(context).maybePop(),
      body: ReceiptSlip(
        edge: ReceiptEdge.none,
        child: notificationsAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, _) => const _EmptyNotifications(),
          data: (items) {
            if (items.isEmpty) {
              return const _EmptyNotifications();
            }
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: () async {
                        try {
                          final repo = await ref.read(
                            notificationRepositoryProvider.future,
                          );
                          await repo.markAllRead();
                        } catch (_) {}
                      },
                      icon: const Icon(Icons.done_all, size: 16),
                      label: const Text('خواندن همه'),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () async {
                        try {
                          final repo = await ref.read(
                            notificationRepositoryProvider.future,
                          );
                          await repo.dismissAll();
                        } catch (_) {}
                      },
                      icon: const Icon(Icons.clear_all, size: 16),
                      label: const Text('پاک کردن همه'),
                    ),
                  ],
                ),
                const ReceiptDivider(style: ReceiptDividerStyle.dotted),
                const SizedBox(height: 8),
                ...items.map(
                  (item) => _NotificationTile(
                    item: item,
                    locale: locale,
                    currencyMode: currencyMode,
                    isCalm: isCalm,
                    onTap: (route) async {
                      try {
                        final repo = await ref.read(
                          notificationRepositoryProvider.future,
                        );
                        await repo.markRead(item.id);
                      } catch (_) {}
                      if (!context.mounted) return;
                      Navigator.of(context).pop();
                      if (route != null && route.isNotEmpty) {
                        context.go(route);
                      }
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _EmptyNotifications extends StatelessWidget {
  const _EmptyNotifications();

  @override
  Widget build(BuildContext context) {
    final isCalm = context.isCalmV2;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.notifications_none_outlined,
            size: 36,
            color: isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk,
          ),
          const SizedBox(height: 10),
          Text(
            'اعلان جدیدی ندارید',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: isCalm ? CalmTokens.ink : ReceiptTokens.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'هشدارهای صف بررسی، واریزهای جدید و به‌روزرسانی قالب‌های بانکی اینجا نمایش داده می‌شوند.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk,
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.item,
    required this.locale,
    required this.currencyMode,
    required this.isCalm,
    required this.onTap,
  });

  final db.Notification item;
  final Locale locale;
  final CurrencyMode currencyMode;
  final bool isCalm;
  final Future<void> Function(String? route) onTap;

  @override
  Widget build(BuildContext context) {
    final rendered = _tryRender(item, locale, currencyMode);
    final isUnread = item.readAt == null;
    final title = rendered?.title ?? item.kind;
    final body = rendered?.body ?? '';
    final icon = rendered?.icon ?? Icons.notifications_outlined;
    final accent = _accentColor(rendered?.ink, isCalm: isCalm);
    final targetRoute = _resolveRoute(rendered?.action, item.targetRoute);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () => onTap(targetRoute),
        borderRadius: BorderRadius.circular(isCalm ? CalmTokens.radiusSm : 0),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isUnread
                ? (isCalm ? CalmTokens.primary50 : ReceiptTokens.softYellow)
                : (isCalm ? CalmTokens.bg : ReceiptTokens.paper),
            borderRadius: BorderRadius.circular(
              isCalm ? CalmTokens.radius : 0,
            ),
            border: isCalm
                ? null
                : Border.all(
                    color: ReceiptTokens.ink,
                    width: ReceiptTokens.slipBorderWidth,
                  ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: accent, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: isUnread
                            ? FontWeight.w700
                            : FontWeight.w600,
                        fontSize: 13,
                        color: isCalm ? CalmTokens.ink : ReceiptTokens.ink,
                      ),
                    ),
                    if (body.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        body,
                        style: TextStyle(
                          fontSize: 12,
                          color: isCalm
                              ? CalmTokens.muted
                              : ReceiptTokens.fadedInk,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (targetRoute != null && targetRoute.isNotEmpty)
                Icon(
                  Icons.keyboard_arrow_left_rounded,
                  size: 18,
                  color: isCalm ? CalmTokens.muted : ReceiptTokens.fadedInk,
                ),
            ],
          ),
        ),
      ),
    );
  }

  static RenderedNotification? _tryRender(
    db.Notification item,
    Locale locale,
    CurrencyMode currencyMode,
  ) {
    final kind = NotificationKind.tryParse(item.kind);
    if (kind == null) return null;
    Map<String, dynamic> raw = const {};
    try {
      final decoded = jsonDecode(item.paramsJson);
      if (decoded is Map<String, dynamic>) raw = decoded;
    } catch (_) {}

    final params = switch (kind) {
      NotificationKind.reviewNeeded => ReviewNeededParams(
        count: int.tryParse('${raw['count'] ?? 0}') ?? 0,
      ),
      NotificationKind.incomeReceived => IncomeReceivedParams(
        amountRial: int.tryParse('${raw['amount_rial'] ?? raw['amount'] ?? 0}') ?? 0,
        transactionId: raw['transaction_id']?.toString(),
      ),
      NotificationKind.templateUpdated => TemplateUpdatedParams(
        version: raw['version']?.toString() ?? '1',
      ),
    };
    return NotificationRenderer.render(
      kind: kind,
      params: params,
      locale: locale,
      currencyMode: currencyMode,
    );
  }

  static String? _resolveRoute(NotificationAction? action, String fallback) {
    return switch (action) {
      ReviewNotificationAction() => '/dashboard/review',
      TxnDetailNotificationAction(:final transactionId) =>
        '/ledger/$transactionId',
      null => fallback.isNotEmpty ? fallback : null,
    };
  }

  static Color _accentColor(ReceiptInk? ink, {required bool isCalm}) {
    return switch (ink) {
      ReceiptInk.green => isCalm ? CalmTokens.green : ReceiptTokens.green,
      ReceiptInk.teal => isCalm ? CalmTokens.teal : ReceiptTokens.teal,
      ReceiptInk.blue => isCalm ? CalmTokens.primary : ReceiptTokens.blue,
      ReceiptInk.amber => isCalm ? CalmTokens.amber : ReceiptTokens.amber,
      ReceiptInk.red => isCalm ? CalmTokens.red : ReceiptTokens.red,
      ReceiptInk.purple => isCalm ? CalmTokens.purple : ReceiptTokens.purple,
      _ => isCalm ? CalmTokens.primary : ReceiptTokens.ink,
    };
  }
}
