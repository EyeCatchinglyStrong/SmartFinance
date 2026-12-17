import 'dart:async';

/// Sink invoked with a sanitized crash report payload when reporting is enabled.
typedef CrashReportSink = FutureOr<void> Function(Map<String, Object?> payload);

/// A structured breadcrumb attached to a [CrashReportEvent].
class CrashBreadcrumb {
  const CrashBreadcrumb({
    required this.category,
    this.type,
    this.level,
    this.message,
    this.timestamp,
    this.data = const <String, Object?>{},
  });

  final String category;
  final String? type;
  final String? level;
  final String? message;
  final DateTime? timestamp;
  final Map<String, Object?> data;
}

/// Input crash event before allowlist filtering and PII redaction.
class CrashReportEvent {
  const CrashReportEvent({
    required this.message,
    this.errorType,
    this.level = 'error',
    this.route,
    this.release,
    this.timestamp,
    this.stackTrace,
    this.tags = const <String, String>{},
    this.extra = const <String, Object?>{},
    this.breadcrumbs = const <CrashBreadcrumb>[],
  });

  final String message;
  final String? errorType;
  final String level;
  final String? route;
  final String? release;
  final DateTime? timestamp;
  final String? stackTrace;
  final Map<String, String> tags;
  final Map<String, Object?> extra;
  final List<CrashBreadcrumb> breadcrumbs;
}

/// Local crash preparation. Production delivery remains disabled until approved.
/// Only values from fixed vocabularies can enter the payload.
class CrashReporter {
  CrashReporter({
    required this.enabled,
    required this.environment,
    required CrashReportSink sink,
  }) : _sink = sink;

  final bool enabled;
  final String environment;
  final CrashReportSink _sink;

  static const String serviceName = 'mobile';
  static const _levels = {'fatal', 'error', 'warning', 'info', 'debug'};
  static const _categories = {
    'lifecycle',
    'app.lifecycle',
    'navigation',
    'state',
  };
  static const _types = {'default', 'lifecycle', 'navigation', 'state'};
  static const _tagValues = <String, Set<String>>{
    'build_mode': {'debug', 'profile', 'release'},
    'locale': {'fa', 'en'},
    'platform': {'android', 'ios'},
    'os': {'android', 'ios'},
    'feature': {'ledger', 'catalog', 'onboarding', 'capture'},
  };
  static const _contextValues = <String, Set<String>>{
    'app_state': {'resumed', 'inactive', 'paused', 'detached', 'hidden'},
    'state': {'resumed', 'inactive', 'paused', 'detached', 'hidden'},
    'operation': {'upsert_tx', 'batch_parse', 'sync', 'refresh'},
    'method': {'GET', 'POST', 'PUT', 'PATCH', 'DELETE'},
  };

  Future<void> captureEvent(CrashReportEvent event) async {
    if (enabled) await _sink(sanitizeEvent(event));
  }

  Map<String, Object?> sanitizeEvent(CrashReportEvent event) {
    final payload = <String, Object?>{
      'service': serviceName,
      'environment':
          const {'local', 'ci', 'staging', 'production'}.contains(environment)
          ? environment
          : 'unknown',
      'level': _levels.contains(event.level) ? event.level : 'error',
    };
    if (event.timestamp != null) {
      payload['timestamp'] = event.timestamp!.toUtc().toIso8601String();
    }
    final tags = _filter(event.tags, _tagValues);
    if (tags.isNotEmpty) payload['tags'] = tags;
    final extra = _filter(event.extra, _contextValues);
    if (extra.isNotEmpty) payload['extra'] = extra;
    final crumbs = <Map<String, Object?>>[];
    for (final crumb in event.breadcrumbs) {
      if (!_categories.contains(crumb.category) ||
          (crumb.type != null && !_types.contains(crumb.type))) {
        continue;
      }
      final safe = <String, Object?>{'category': crumb.category};
      if (crumb.type != null) safe['type'] = crumb.type;
      if (_levels.contains(crumb.level)) safe['level'] = crumb.level;
      if (crumb.timestamp != null) {
        safe['timestamp'] = crumb.timestamp!.toUtc().toIso8601String();
      }
      final data = _filter(crumb.data, _contextValues);
      if (data.isNotEmpty) safe['data'] = data;
      crumbs.add(safe);
    }
    if (crumbs.isNotEmpty) payload['breadcrumbs'] = crumbs;
    return payload;
  }

  Map<String, Object?> _filter(
    Map<String, Object?> input,
    Map<String, Set<String>> allowed,
  ) => {
    for (final entry in input.entries)
      if (entry.value is String &&
          (allowed[entry.key]?.contains(entry.value) ?? false))
        entry.key: entry.value,
  };
}
