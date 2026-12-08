import 'package:flutter/material.dart';

import '../../core/format/digits.dart';
import '../../core/format/money.dart';
import '../../core/l10n/notification_labels.dart';
import '../../ui/receipt/data/receipt_stamp.dart';

/// Supported Sprint 1 in-app notification kinds (M05 / 011 FR-010).
enum NotificationKind {
  reviewNeeded('review_needed'),
  incomeReceived('income_received'),
  templateUpdated('template_updated');

  const NotificationKind(this.wireValue);

  /// Persisted `notifications.kind` wire identifier.
  final String wireValue;

  /// Parses a persisted wire kind string, returning `null` when unrecognized.
  static NotificationKind? tryParse(String raw) {
    final normalized = raw.trim().toLowerCase();
    for (final kind in values) {
      if (kind.wireValue == normalized) {
        return kind;
      }
    }
    return null;
  }
}

/// Typed parameters for rendering a [NotificationKind].
@immutable
sealed class NotificationParams {
  const NotificationParams();
}

/// Parameters for [NotificationKind.reviewNeeded].
@immutable
final class ReviewNeededParams extends NotificationParams {
  const ReviewNeededParams({required this.count});

  final int count;
}

/// Parameters for [NotificationKind.incomeReceived].
@immutable
final class IncomeReceivedParams extends NotificationParams {
  const IncomeReceivedParams({
    required this.amountRial,
    this.transactionId,
  });

  /// Monetary amount strictly in minor units (Rials, INV-7).
  final int amountRial;
  final String? transactionId;
}

/// Parameters for [NotificationKind.templateUpdated].
@immutable
final class TemplateUpdatedParams extends NotificationParams {
  const TemplateUpdatedParams({required this.version});

  final String version;
}

/// Typed, side-effect-free navigation target produced by [NotificationRenderer].
@immutable
sealed class NotificationAction {
  const NotificationAction();

  /// Named GoRouter target (`review` or `txnDetail`).
  String get routeName;

  /// Localized action chip label for [locale].
  String labelForLocale(Locale locale);
}

/// Navigates to the review queue (`S03`).
@immutable
final class ReviewNotificationAction extends NotificationAction {
  const ReviewNotificationAction();

  @override
  String get routeName => 'review';

  @override
  String labelForLocale(Locale locale) =>
      NotificationLabels.actionLabelsForLanguageCode(
        locale.languageCode,
      )['review']!;

  @override
  bool operator ==(Object other) => other is ReviewNotificationAction;

  @override
  int get hashCode => runtimeType.hashCode;
}

/// Navigates to transaction detail (`S05`) for [transactionId].
@immutable
final class TxnDetailNotificationAction extends NotificationAction {
  const TxnDetailNotificationAction({required this.transactionId});

  final String transactionId;

  @override
  String get routeName => 'txnDetail';

  @override
  String labelForLocale(Locale locale) =>
      NotificationLabels.actionLabelsForLanguageCode(
        locale.languageCode,
      )['txnDetail']!;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TxnDetailNotificationAction &&
          other.transactionId == transactionId;

  @override
  int get hashCode => Object.hash(runtimeType, transactionId);
}

/// Immutable presentation model for a single M05 notification row.
@immutable
final class RenderedNotification {
  const RenderedNotification({
    required this.kind,
    required this.title,
    required this.body,
    required this.icon,
    required this.ink,
    this.action,
  });

  final NotificationKind kind;
  final String title;
  final String body;
  final IconData icon;
  final ReceiptInk ink;
  final NotificationAction? action;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RenderedNotification &&
          other.kind == kind &&
          other.title == title &&
          other.body == body &&
          other.icon == icon &&
          other.ink == ink &&
          other.action == action;

  @override
  int get hashCode => Object.hash(kind, title, body, icon, ink, action);
}

/// Pure presentation renderer mapping `(kind, params, locale, currencyMode)`
/// to localized title, body, semantic ink, icon, and optional typed action.
abstract final class NotificationRenderer {
  /// Renders an immutable [RenderedNotification] without side effects.
  static RenderedNotification render({
    required NotificationKind kind,
    required NotificationParams params,
    required Locale locale,
    required CurrencyMode currencyMode,
  }) {
    final isEnglish = locale.languageCode.toLowerCase() == 'en';
    final catalog = NotificationLabels.forLanguageCode(locale.languageCode);

    return switch ((kind, params)) {
      (NotificationKind.reviewNeeded, final ReviewNeededParams p) =>
        RenderedNotification(
          kind: kind,
          title: catalog['notif_review_needed_title']!,
          body: catalog['notif_review_needed_body']!.replaceAll(
            '{count}',
            _formatDigits(p.count < 0 ? '0' : '${p.count}', isEnglish: isEnglish),
          ),
          icon: Icons.fact_check_outlined,
          ink: ReceiptInk.teal,
          action: const ReviewNotificationAction(),
        ),
      (NotificationKind.incomeReceived, final IncomeReceivedParams p) =>
        RenderedNotification(
          kind: kind,
          title: catalog['notif_income_received_title']!,
          body: catalog['notif_income_received_body']!.replaceAll(
            '{amount}',
            formatMoney(p.amountRial, mode: currencyMode, withUnit: true),
          ),
          icon: Icons.payments_outlined,
          ink: ReceiptInk.green,
          action: _txnDetailActionOrNull(p.transactionId),
        ),
      (NotificationKind.templateUpdated, final TemplateUpdatedParams p) =>
        RenderedNotification(
          kind: kind,
          title: catalog['notif_template_updated_title']!,
          body: catalog['notif_template_updated_body']!.replaceAll(
            '{version}',
            _formatVersion(p.version, isEnglish: isEnglish),
          ),
          icon: Icons.system_update_alt_outlined,
          ink: ReceiptInk.blue,
          action: null,
        ),
      _ => throw ArgumentError.value(
        params,
        'params',
        'Mismatched notification params for kind ${kind.wireValue}',
      ),
    };
  }

  static String _formatDigits(String raw, {required bool isEnglish}) =>
      isEnglish ? toAsciiDigits(raw) : toPersianDigits(raw);

  static String _formatVersion(String raw, {required bool isEnglish}) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return '—';
    }
    return _formatDigits(trimmed, isEnglish: isEnglish);
  }

  static NotificationAction? _txnDetailActionOrNull(String? transactionId) {
    final trimmed = transactionId?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }
    return TxnDetailNotificationAction(transactionId: trimmed);
  }
}
