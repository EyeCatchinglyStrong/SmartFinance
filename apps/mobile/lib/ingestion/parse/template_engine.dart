import 'normalizers.dart';
import 'pattern_lint.dart';

class TemplateMatch {
  const TemplateMatch({
    required this.templateId,
    required this.bankId,
    required this.type,
    required this.direction,
    required this.amountMinor,
    required this.fields,
    this.balanceAfterMinor,
    this.categoryHint,
    this.occurredAt,
  });

  final String templateId;
  final String bankId;
  final String type;
  final String direction;
  final int amountMinor;
  final int? balanceAfterMinor;
  final String? categoryHint;
  final DateTime? occurredAt;
  final Map<String, String> fields;
}

class TemplateEngine {
  TemplateEngine(Iterable<Map<String, dynamic>> templates)
    : _templates = templates.map(_Template.new).toList()
        ..sort((left, right) {
          final priority = left.priority.compareTo(right.priority);
          return priority == 0 ? left.id.compareTo(right.id) : priority;
        });

  final List<_Template> _templates;

  TemplateMatch? parse(
    String message, {
    required String bankId,
    required String channel,
  }) {
    if (message.length > 4096) return null;
    final normalized = normalizeDigits(message);
    for (final template in _templates) {
      if (template.bankId != bankId ||
          (template.channel != 'any' && template.channel != channel))
        continue;
      final match = template.pattern.firstMatch(normalized);
      if (match == null) continue;
      final fields = template.extract(match);
      final direction = fields['direction'];
      final amount = template.toRials(fields['amount'], 'amount');
      if (amount == null ||
          amount <= 0 ||
          (direction != 'credit' && direction != 'debit'))
        continue;
      final balance = template.toRials(fields['balance'], 'balance');
      if (fields.containsKey('balance') && balance == null) continue;
      DateTime? occurredAt;
      if (fields.containsKey('date')) {
        try {
          occurredAt = jalaliDateTimeToUtc(fields['date']!, fields['time']);
        } on Object {
          occurredAt = null;
        }
      }
      return TemplateMatch(
        templateId: template.id,
        bankId: bankId,
        type: template.type == 'from_direction'
            ? (direction == 'credit' ? 'transfer_in' : 'transfer_out')
            : template.type,
        direction: direction!,
        amountMinor: amount,
        balanceAfterMinor: balance,
        categoryHint: template.categoryHint,
        occurredAt: occurredAt,
        fields: Map.unmodifiable(fields),
      );
    }
    return null;
  }
}

class _Template {
  _Template(Map<String, dynamic> json)
    : id = json['id'] as String,
      bankId = json['bank_id'] as String,
      priority = json['priority'] as int? ?? 100,
      channel = json['channel'] as String,
      type = json['type'] as String,
      categoryHint = json['category_hint'] as String?,
      toman = json['unit'] == 'toman',
      pattern = compileTemplatePattern(json['pattern'] as String),
      fieldSpecs = (json['fields'] as Map).cast<String, Map<String, dynamic>>();

  final String id;
  final String bankId;
  final int priority;
  final String channel;
  final String type;
  final String? categoryHint;
  final bool toman;
  final RegExp pattern;
  final Map<String, Map<String, dynamic>> fieldSpecs;

  Map<String, String> extract(RegExpMatch match) {
    final fields = <String, String>{};
    for (final MapEntry(key: field, value: spec) in fieldSpecs.entries) {
      final group = spec['group'] as String;
      if (!match.groupNames.contains(group)) continue;
      var value = match.namedGroup(group);
      if (value == null) continue;
      for (final operation in (spec['normalize'] as List? ?? const [])) {
        value = switch (operation) {
          'persian_digits' => normalizeDigits(value!),
          'strip_separators' => value!.replaceAll(RegExp(r'[,٬،\s]'), ''),
          'trim' => value!.trim(),
          'merchant_clean' => normalizeMerchantClean(value!),
          'jalali_date' => normalizeJalaliDate(value!),
          'time_hm' => normalizeTimeHM(value!),
          'direction_map' || 'toman_to_rial' => value,
          _ => throw const FormatException('Unknown template normalizer.'),
        };
      }
      final mapping = spec['map'] as Map?;
      fields[field] =
          (mapping?[value] as String?) ?? (mapping?['*'] as String?) ?? value!;
    }
    return fields;
  }

  int? toRials(String? value, String field) {
    if (value == null) return null;
    final digits = value.replaceAll(RegExp(r'[,٬،\s]'), '');
    if (!RegExp(r'^-?[0-9]+$').hasMatch(digits)) return null;
    final amount = BigInt.parse(digits);
    final convert =
        toman ||
        (fieldSpecs[field]?['normalize'] as List?)?.contains('toman_to_rial') ==
            true;
    final rials = convert ? amount * BigInt.from(10) : amount;
    if (rials < -(BigInt.one << 63) || rials >= (BigInt.one << 63)) return null;
    return rials.toInt();
  }
}
