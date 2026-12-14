import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_design_system.dart';
import '../../../core/theme/calm_tokens.dart';
import '../../../core/theme/receipt_tokens.dart';
import '../../../data/local/app_database.dart';
import '../../../data/local/balances.dart';
import '../../../data/local/repositories/category_repository.dart';
import 'receipt_stamp.dart';

const String _taxonomyAssetPath = 'assets/catalog/taxonomy.v1.json';

/// Minimal taxonomy metadata needed to render a [CategoryBadge].
@immutable
class TaxonomyBadgeEntry {
  const TaxonomyBadgeEntry({
    required this.id,
    required this.labelFa,
    required this.labelEn,
    required this.icon,
    required this.colorToken,
  });

  factory TaxonomyBadgeEntry.fromTaxonomyCategory(TaxonomyCategory row) =>
      TaxonomyBadgeEntry(
        id: row.id,
        labelFa: row.labelFa,
        labelEn: row.labelEn,
        icon: row.icon,
        colorToken: row.colorToken,
      );

  factory TaxonomyBadgeEntry.fromJson(Map<String, dynamic> json) =>
      TaxonomyBadgeEntry(
        id: json['id'] as String,
        labelFa: json['label_fa'] as String,
        labelEn: json['label_en'] as String,
        icon: json['icon'] as String,
        colorToken: json['color_token'] as String,
      );

  final String id;
  final String labelFa;
  final String labelEn;
  final String icon;
  final String colorToken;

  String localizedLabel(Locale? locale) =>
      locale?.languageCode == 'en' ? labelEn : labelFa;
}

/// Whether [taxonomyCatalogProvider] can read the encrypted Drift database.
final taxonomySupportsDatabaseProvider = Provider<bool>(
  (ref) => !kIsWeb && Platform.isAndroid,
);

/// Loads active taxonomy categories from [CategoryRepository.taxonomy] on
/// Android, falling back to the bundled `taxonomy.v1.json` catalog when the
/// local vault is unavailable (for example, in desktop widget tests).
final taxonomyCatalogProvider = FutureProvider<Map<String, TaxonomyBadgeEntry>>((
  ref,
) async {
  if (ref.watch(taxonomySupportsDatabaseProvider)) {
    try {
      final db = await ref.watch(localDatabaseProvider.future);
      final rows = await CategoryRepository(db).taxonomy();
      if (rows.isNotEmpty) {
        return {
          for (final row in rows)
            row.id: TaxonomyBadgeEntry.fromTaxonomyCategory(row),
        };
      }
    } on Object catch (_) {
      // Fall back to the bundled catalog asset if the vault is unavailable.
    }
  }
  return _loadBundledTaxonomy();
});

/// Synchronous taxonomy lookup keyed by category ID; overridable in tests.
final taxonomyProvider = Provider<Map<String, TaxonomyBadgeEntry>>(
  (ref) => ref.watch(taxonomyCatalogProvider).valueOrNull ?? const {},
);

Future<Map<String, TaxonomyBadgeEntry>> _loadBundledTaxonomy() async {
  final raw = await rootBundle.loadString(_taxonomyAssetPath);
  final decoded = jsonDecode(raw) as Map<String, dynamic>;
  final categories = (decoded['categories'] as List<dynamic>)
      .cast<Map<String, dynamic>>();
  return {
    for (final row in categories)
      if ((row['is_active'] as num?)?.toInt() == 1)
        row['id'] as String: TaxonomyBadgeEntry.fromJson(row),
  };
}

/// Shared category badge displaying localized label, icon, and semantic color.
class CategoryBadge extends ConsumerWidget {
  const CategoryBadge({
    super.key,
    required this.categoryId,
    this.taxonomy,
  });

  final String categoryId;
  final Map<String, TaxonomyBadgeEntry>? taxonomy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lookup =
        taxonomy ?? ref.watch<Map<String, TaxonomyBadgeEntry>>(taxonomyProvider);
    final entry = lookup[categoryId];
    final locale = Localizations.maybeLocaleOf(context);
    final isEnglish = locale?.languageCode == 'en';

    final label =
        entry?.localizedLabel(locale) ??
        (isEnglish ? 'Uncategorized' : 'دسته‌بندی‌نشده');
    final iconData = _iconForName(entry?.icon ?? 'help');
    final isV2 = context.isCalmV2;
    final colors = _resolveBadgeColors(
      entry?.colorToken ?? 'faded-ink',
      isCalmV2: isV2,
    );

    return Semantics(
      container: true,
      label: label,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: isV2 ? 8 : 6,
          vertical: 2,
        ),
        decoration: BoxDecoration(
          color: colors.background,
          border: isV2 ? null : Border.all(color: colors.border, width: 1),
          borderRadius: isV2
              ? BorderRadius.circular(CalmTokens.radiusPill)
              : BorderRadius.zero,
        ),
        child: ExcludeSemantics(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(iconData, size: 12, color: colors.foreground),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.foreground,
                    fontSize: 10,
                    fontWeight: isV2 ? FontWeight.w700 : FontWeight.w600,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

typedef _BadgeColors = ({Color background, Color foreground, Color border});

_BadgeColors _resolveBadgeColors(
  String colorToken, {
  required bool isCalmV2,
}) {
  final ink = _stampInkForToken(colorToken);
  if (ink != null) {
    return isCalmV2
        ? (
            background: ink.calmBackground,
            foreground: ink.calmForeground,
            border: ink.calmForeground,
          )
        : (
            background: ink.tintColor,
            foreground: ink.textColor,
            border: ink.color,
          );
  }
  if (colorToken == 'ink') {
    return isCalmV2
        ? (
            background: CalmTokens.segBg,
            foreground: CalmTokens.ink,
            border: CalmTokens.ink,
          )
        : (
            background: ReceiptTokens.paper,
            foreground: ReceiptTokens.ink,
            border: ReceiptTokens.ink,
          );
  }
  return isCalmV2
      ? (
          background: CalmTokens.slate50,
          foreground: CalmTokens.slate,
          border: CalmTokens.slate,
        )
      : (
          background: ReceiptTokens.paper,
          foreground: ReceiptTokens.fadedInk,
          border: ReceiptTokens.fadedInk,
        );
}

ReceiptInk? _stampInkForToken(String colorToken) => switch (colorToken) {
  'stamp-green' => ReceiptInk.green,
  'stamp-teal' => ReceiptInk.teal,
  'stamp-amber' => ReceiptInk.amber,
  'stamp-purple' => ReceiptInk.purple,
  'stamp-blue' => ReceiptInk.blue,
  'stamp-red' => ReceiptInk.red,
  _ => null,
};

IconData _iconForName(String name) => _taxonomyIcons[name] ?? Icons.help_outline;

const Map<String, IconData> _taxonomyIcons = {
  'account_balance': Icons.account_balance_outlined,
  'add_card': Icons.add_card_outlined,
  'airplane_ticket': Icons.airplane_ticket_outlined,
  'apartment': Icons.apartment_outlined,
  'atm': Icons.atm_outlined,
  'bolt': Icons.bolt_outlined,
  'car_repair': Icons.car_repair_outlined,
  'card_giftcard': Icons.card_giftcard_outlined,
  'chair': Icons.chair_outlined,
  'checkroom': Icons.checkroom_outlined,
  'confirmation_number': Icons.confirmation_number_outlined,
  'currency_bitcoin': Icons.currency_bitcoin_outlined,
  'delivery_dining': Icons.delivery_dining_outlined,
  'design_services': Icons.design_services_outlined,
  'devices': Icons.devices_outlined,
  'directions_bus': Icons.directions_bus_outlined,
  'directions_car': Icons.directions_car_outlined,
  'flight': Icons.flight_outlined,
  'gavel': Icons.gavel_outlined,
  'handshake': Icons.handshake_outlined,
  'handyman': Icons.handyman_outlined,
  'health_and_safety': Icons.health_and_safety_outlined,
  'help': Icons.help_outline,
  'home': Icons.home_outlined,
  'hotel': Icons.hotel_outlined,
  'local_atm': Icons.local_atm_outlined,
  'local_cafe': Icons.local_cafe_outlined,
  'local_gas_station': Icons.local_gas_station_outlined,
  'local_grocery_store': Icons.local_grocery_store_outlined,
  'local_parking': Icons.local_parking_outlined,
  'local_taxi': Icons.local_taxi_outlined,
  'medical_services': Icons.medical_services_outlined,
  'medication': Icons.medication_outlined,
  'menu_book': Icons.menu_book_outlined,
  'more_horiz': Icons.more_horiz,
  'movie': Icons.movie_outlined,
  'payments': Icons.payments_outlined,
  'person': Icons.person_outline,
  'person_add': Icons.person_add_outlined,
  'receipt_long': Icons.receipt_long_outlined,
  'redeem': Icons.redeem_outlined,
  'request_quote': Icons.request_quote_outlined,
  'restaurant': Icons.restaurant_outlined,
  'savings': Icons.savings_outlined,
  'school': Icons.school_outlined,
  'shopping_bag': Icons.shopping_bag_outlined,
  'shopping_cart': Icons.shopping_cart_outlined,
  'smartphone': Icons.smartphone_outlined,
  'spa': Icons.spa_outlined,
  'sports_esports': Icons.sports_esports_outlined,
  'stethoscope': Icons.medical_information_outlined,
  'subscriptions': Icons.subscriptions_outlined,
  'swap_horiz': Icons.swap_horiz,
  'sync_alt': Icons.sync_alt,
  'theaters': Icons.theaters_outlined,
  'trending_up': Icons.trending_up,
  'undo': Icons.undo,
  'wifi': Icons.wifi,
  'work_history': Icons.work_history_outlined,
};
