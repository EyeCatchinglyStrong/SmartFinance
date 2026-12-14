import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format/jalali.dart';
import '../../core/l10n/notifications_sheet_labels.dart';
import '../../core/settings/currency_mode_provider.dart';
import '../../core/theme/app_design_system.dart';
import '../../core/theme/calm_tokens.dart';
import '../../core/theme/receipt_tokens.dart';
import '../../data/local/app_database.dart' as db;
import '../../data/local/balances.dart';
import '../../data/local/repositories/notification_repository.dart';
import '../../ui/receipt/action/receipt_button.dart';
import '../../ui/receipt/container/receipt_sheet.dart';
import '../../ui/receipt/surface/receipt_slip.dart';
import 'notification_renderer.dart';

final notificationDataSourceProvider = FutureProvider<NotificationDataSource>((
  ref,
) async {
  final database = await ref.watch(localDatabaseProvider.future);
  return NotificationRepository(database);
});

final notificationsClockProvider = Provider<DateTime Function()>(
  (ref) =>
      () => DateTime.now().toUtc(),
);

/// M05 reads its notification content from the local encrypted database.
class NotificationsSheet extends ConsumerStatefulWidget {
  const NotificationsSheet({super.key, this.clock});

  final DateTime Function()? clock;

  @override
  ConsumerState<NotificationsSheet> createState() => _NotificationsSheetState();
}

class _NotificationsSheetState extends ConsumerState<NotificationsSheet> {
  NotificationDataSource? _repository;
  StreamSubscription<List<db.Notification>>? _subscription;
  List<db.Notification> _rows = const [];
  int? _capturedUnread;
  Object? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_open());
  }

  Future<void> _open() async {
    try {
      final repository = await ref.read(notificationDataSourceProvider.future);
      final rows = await repository.getVisible();
      final unreadInSnapshot = rows.where((row) => row.readAt == null).length;
      final streamedUnread = await repository.watchUnreadCount().first;
      // Use the aggregate stream when it agrees, otherwise the captured rows
      // provide a coherent count for the exact IDs passed to markIdsRead.
      final unread = streamedUnread == unreadInSnapshot
          ? streamedUnread
          : unreadInSnapshot;
      if (!mounted) return;
      setState(() {
        _repository = repository;
        _capturedUnread = unread;
        _rows = rows;
      });
      // Capture the IDs displayed in this opening snapshot. Later arrivals are
      // streamed into the list but never included in this mark-read operation.
      final visibleIds = rows
          .where(_renderable)
          .map((row) => row.id)
          .toList(growable: false);
      _subscription = repository.watchVisible().listen(
        (updated) {
          if (mounted) setState(() => _rows = updated);
        },
        onError: (Object error) {
          if (mounted) setState(() => _error = error);
        },
      );
      await repository.markIdsRead(visibleIds);
    } on Object catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  bool _renderable(db.Notification row) => _render(row) != null;

  RenderedNotification? _render(db.Notification row) {
    final kind = NotificationKind.tryParse(row.kind);
    if (kind == null) return null;
    final dynamic decoded;
    try {
      decoded = jsonDecode(row.paramsJson);
    } on FormatException {
      return null;
    }
    if (decoded is! Map<String, dynamic>) return null;
    final params = switch (kind) {
      NotificationKind.reviewNeeded => _reviewParams(decoded),
      NotificationKind.incomeReceived => _incomeParams(decoded),
      NotificationKind.templateUpdated => _templateParams(decoded),
    };
    if (params == null) return null;
    try {
      final rendered = NotificationRenderer.render(
        kind: kind,
        params: params,
        locale: Localizations.localeOf(context),
        currencyMode: ref.read(currencyModeProvider),
      );
      final target = row.targetRoute.trim();
      if (target.isEmpty) return rendered;
      final isAllowed = switch (rendered.action) {
        ReviewNotificationAction() => const {
          'review',
          '/review',
          '/dashboard/review',
        }.contains(target),
        TxnDetailNotificationAction(:final transactionId) =>
          target == 'txnDetail' || target == '/ledger/$transactionId',
        null => false,
      };
      return isAllowed
          ? rendered
          : RenderedNotification(
              kind: rendered.kind,
              title: rendered.title,
              body: rendered.body,
              icon: rendered.icon,
              ink: rendered.ink,
              action: null,
            );
    } on ArgumentError {
      return null;
    }
  }

  NotificationParams? _reviewParams(Map<String, dynamic> json) {
    final count = _integer(json['count']);
    return count != null && count >= 0
        ? ReviewNeededParams(count: count)
        : null;
  }

  NotificationParams? _incomeParams(Map<String, dynamic> json) {
    final amount = _integer(json['amount_rial'] ?? json['amount_minor']);
    if (amount == null || amount < 0) return null;
    final id = json['transactionId'] ?? json['transaction_id'];
    return IncomeReceivedParams(
      amountRial: amount,
      transactionId: _validTransactionId(id),
    );
  }

  String? _validTransactionId(Object? value) {
    if (value is! String) return null;
    final id = value.trim();
    if (id == '.' ||
        id == '..' ||
        const {'new', 'filter', 'trash'}.contains(id.toLowerCase()) ||
        !RegExp(r'^[A-Za-z0-9][A-Za-z0-9._~-]*$').hasMatch(id)) {
      return null;
    }
    try {
      if (Uri.decodeComponent(id) != id) return null;
    } on FormatException {
      return null;
    }
    return id;
  }

  NotificationParams? _templateParams(Map<String, dynamic> json) {
    final version = json['version'];
    return version is String && version.trim().isNotEmpty
        ? TemplateUpdatedParams(version: version.trim())
        : null;
  }

  int? _integer(Object? value) {
    if (value is int) return value;
    if (value is String) return int.tryParse(value.trim());
    return null;
  }

  DateTime get _now =>
      widget.clock?.call() ?? ref.read(notificationsClockProvider)();

  Future<void> _clearAll() async {
    await _repository?.dismissAll();
  }

  void _navigate(NotificationAction action) {
    final router = GoRouter.of(context);
    Navigator.of(context, rootNavigator: true).pop();
    switch (action) {
      case ReviewNotificationAction():
        router.pushNamed('review');
        break;
      case TxnDetailNotificationAction(:final transactionId):
        router.pushNamed('txnDetail', pathParameters: {'id': transactionId});
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(currencyModeProvider);
    final locale = Localizations.localeOf(context);
    final unread = _capturedUnread;
    final isEmpty = _rows.where(_renderable).isEmpty;
    final hasActiveRows = _rows.isNotEmpty;
    final headerCount = unread == null
        ? null
        : NotificationsSheetLabels.unread(unread, locale);
    final content = _error != null
        ? _EmptyMessage(message: NotificationsSheetLabels.unavailable(locale))
        : unread == null
        ? const Center(child: CircularProgressIndicator())
        : isEmpty
        ? _EmptyMessage(message: NotificationsSheetLabels.empty(locale))
        : Column(
            children: [
              for (final row in _rows)
                if (_render(row) case final rendered?)
                  _NotificationRow(
                    row: row,
                    rendered: rendered,
                    now: _now,
                    onAction: rendered.action == null
                        ? null
                        : () => _navigate(rendered.action!),
                  ),
            ],
          );

    if (!context.isCalmV2) {
      return ReceiptSheet(
        title: NotificationsSheetLabels.title(locale),
        subtitle: headerCount,
        onClose: () => Navigator.of(context).maybePop(),
        body: _ReceiptContent(
          content: content,
          hasActiveRows: hasActiveRows,
          onClearAll: _clearAll,
          onClose: () => Navigator.of(context).maybePop(),
          locale: locale,
        ),
      );
    }

    return _CalmNotificationsSheet(
      locale: locale,
      headerCount: headerCount,
      onClose: () => Navigator.of(context).maybePop(),
      onClearAll: _clearAll,
      content: content,
      hasActiveRows: hasActiveRows,
    );
  }
}

class _CalmNotificationsSheet extends StatelessWidget {
  const _CalmNotificationsSheet({
    required this.locale,
    required this.headerCount,
    required this.onClose,
    required this.onClearAll,
    required this.content,
    required this.hasActiveRows,
  });

  final Locale locale;
  final String? headerCount;
  final VoidCallback onClose;
  final Future<void> Function() onClearAll;
  final Widget content;
  final bool hasActiveRows;

  @override
  Widget build(BuildContext context) => Material(
    color: CalmTokens.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(CalmTokens.radiusSheet),
      ),
    ),
    clipBehavior: Clip.hardEdge,
    child: SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: CalmTokens.switchOff,
              borderRadius: BorderRadius.circular(CalmTokens.radiusPill),
            ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: CalmTokens.amber50,
                    borderRadius: BorderRadius.circular(CalmTokens.radiusSm),
                  ),
                  child: const Icon(
                    Icons.notifications_none,
                    color: CalmTokens.amber,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      NotificationsSheetLabels.title(locale),
                      style: const TextStyle(
                        color: CalmTokens.ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: 48,
                  height: 48,
                  child: IconButton(
                    tooltip: NotificationsSheetLabels.close(locale),
                    onPressed: onClose,
                    icon: Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(
                        color: CalmTokens.bg,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close, size: 18),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(height: 1, color: CalmTokens.line),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 18, end: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    headerCount ?? '',
                    style: const TextStyle(
                      color: CalmTokens.muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: hasActiveRows ? onClearAll : null,
                  style: TextButton.styleFrom(
                    foregroundColor: CalmTokens.red,
                    minimumSize: const Size(48, 48),
                  ),
                  child: Text(NotificationsSheetLabels.clearAll(locale)),
                ),
              ],
            ),
          ),
          Container(height: 1, color: CalmTokens.line),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              child: content,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: ReceiptButton(
              label: NotificationsSheetLabels.returnToDashboard(locale),
              icon: Icons.arrow_back,
              onPressed: onClose,
              size: ReceiptButtonSize.bar,
            ),
          ),
        ],
      ),
    ),
  );
}

class _ReceiptContent extends StatelessWidget {
  const _ReceiptContent({
    required this.content,
    required this.hasActiveRows,
    required this.onClearAll,
    required this.onClose,
    required this.locale,
  });

  final Widget content;
  final bool hasActiveRows;
  final Future<void> Function() onClearAll;
  final VoidCallback onClose;
  final Locale locale;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Align(
        alignment: AlignmentDirectional.centerEnd,
        child: TextButton(
          onPressed: hasActiveRows ? onClearAll : null,
          child: Text(NotificationsSheetLabels.clearAll(locale)),
        ),
      ),
      ReceiptSlip(edge: ReceiptEdge.none, child: content),
      const SizedBox(height: 12),
      ReceiptButton(
        label: NotificationsSheetLabels.returnToDashboard(locale),
        onPressed: onClose,
      ),
    ],
  );
}

class _NotificationRow extends StatelessWidget {
  const _NotificationRow({
    required this.row,
    required this.rendered,
    required this.now,
    required this.onAction,
  });

  final db.Notification row;
  final RenderedNotification rendered;
  final DateTime now;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final isV2 = context.isCalmV2;
    final inkBackground = rendered.ink.calmBackground;
    final inkForeground = rendered.ink.calmForeground;
    final created = DateTime.fromMillisecondsSinceEpoch(
      row.createdAt,
      isUtc: true,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                image: true,
                label: rendered.title,
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: isV2 ? inkBackground : rendered.ink.tintColor,
                    borderRadius: BorderRadius.circular(CalmTokens.radiusSm),
                  ),
                  child: Icon(
                    rendered.icon,
                    size: 17,
                    color: isV2 ? inkForeground : rendered.ink.textColor,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            rendered.title,
                            style: TextStyle(
                              color: isV2 ? CalmTokens.ink : ReceiptTokens.ink,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          formatRelativeDateTime(created, now),
                          style: TextStyle(
                            color: isV2
                                ? CalmTokens.faint
                                : ReceiptTokens.fadedInk,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      rendered.body,
                      style: TextStyle(
                        color: isV2 ? CalmTokens.muted : ReceiptTokens.fadedInk,
                        fontSize: 12,
                        height: 1.55,
                      ),
                    ),
                    if (rendered.action case final action?) ...[
                      const SizedBox(height: 8),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Semantics(
                          button: true,
                          child: InkWell(
                            key: ValueKey('notification-action-${row.id}'),
                            borderRadius: BorderRadius.circular(
                              CalmTokens.radiusPill,
                            ),
                            onTap: onAction,
                            child: Container(
                              constraints: const BoxConstraints(
                                minWidth: 48,
                                minHeight: 48,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: isV2
                                    ? inkBackground
                                    : rendered.ink.tintColor,
                                borderRadius: BorderRadius.circular(
                                  CalmTokens.radiusPill,
                                ),
                              ),
                              child: Text(
                                action.labelForLocale(
                                  Localizations.localeOf(context),
                                ),
                                style: TextStyle(
                                  color: isV2
                                      ? inkForeground
                                      : rendered.ink.textColor,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            height: 1,
            color: isV2 ? CalmTokens.line : ReceiptTokens.fadedInk,
          ),
        ],
      ),
    );
  }
}

class _EmptyMessage extends StatelessWidget {
  const _EmptyMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 42, horizontal: 18),
    child: Center(
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: context.isCalmV2 ? CalmTokens.muted : ReceiptTokens.fadedInk,
        ),
      ),
    ),
  );
}
