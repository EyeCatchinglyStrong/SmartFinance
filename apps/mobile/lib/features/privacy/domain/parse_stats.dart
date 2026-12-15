import 'dart:convert';

import '../../../data/local/repositories/settings_repository.dart';

/// Daily per-template matched/fallback counters stored locally (018 T033).
class ParseStatEntry {
  const ParseStatEntry({
    required this.templateId,
    required this.matched,
    required this.fallback,
  });

  factory ParseStatEntry.fromJson(Map<String, dynamic> json) => ParseStatEntry(
    templateId: json['template_id'] as String,
    matched: (json['matched'] as num).toInt(),
    fallback: (json['fallback'] as num).toInt(),
  );

  final String templateId;
  final int matched;
  final int fallback;

  Map<String, Object?> toJson() => <String, Object?>{
    'template_id': templateId,
    'matched': matched,
    'fallback': fallback,
  };
}

class ParseStatsTracker {
  const ParseStatsTracker(this._settings);

  static const _statsKey = 'pending_parse_stats';

  final SettingsRepository _settings;

  Future<Map<String, Map<String, ParseStatEntry>>> _loadAll() async {
    final raw = await _settings.readSetting(_statsKey);
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.map(
      (day, value) => MapEntry(
        day,
        (value as Map<String, dynamic>).map(
          (tpl, entry) => MapEntry(
            tpl,
            ParseStatEntry.fromJson(entry as Map<String, dynamic>),
          ),
        ),
      ),
    );
  }

  Future<void> _saveAll(Map<String, Map<String, ParseStatEntry>> data) async {
    if (data.isEmpty) {
      await _settings.writeSetting(_statsKey, null);
      return;
    }
    final encoded = data.map(
      (day, entries) => MapEntry(
        day,
        entries.map((tpl, e) => MapEntry(tpl, e.toJson())),
      ),
    );
    await _settings.writeSetting(_statsKey, jsonEncode(encoded));
  }

  Future<void> record({
    required String day,
    required String templateId,
    int matched = 0,
    int fallback = 0,
  }) async {
    final all = await _loadAll();
    final dayMap = all.putIfAbsent(day, () => {});
    final prev = dayMap[templateId];
    dayMap[templateId] = ParseStatEntry(
      templateId: templateId,
      matched: (prev?.matched ?? 0) + matched,
      fallback: (prev?.fallback ?? 0) + fallback,
    );
    await _saveAll(all);
  }

  Future<Map<String, List<ParseStatEntry>>> pendingByDay() async {
    final all = await _loadAll();
    return all.map((day, m) => MapEntry(day, m.values.toList()));
  }

  Future<void> clearDay(String day) async {
    final all = await _loadAll();
    all.remove(day);
    await _saveAll(all);
  }
}
