import 'dart:async';

import '../../ingestion/privacy/scrubber.dart';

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

/// Local crash-sanitization seam (T090).
///
/// Builds allowlisted, PII-scrubbed payloads tagged with `service: 'mobile'`
/// and forwards them to an injected [CrashReportSink] only when [enabled].
class CrashReporter {
  CrashReporter({
    required this.enabled,
    required this.environment,
    required CrashReportSink sink,
    SmsScrubber? scrubber,
  }) : _sink = sink,
       _scrubber = scrubber ?? SmsScrubber();

  final bool enabled;
  final String environment;
  final CrashReportSink _sink;
  final SmsScrubber _scrubber;

  static const String serviceName = 'mobile';

  static const Set<String> _allowedLevels = <String>{
    'fatal',
    'error',
    'warning',
    'info',
    'debug',
  };

  static const Set<String> _allowedBreadcrumbCategories = <String>{
    'lifecycle',
    'app.lifecycle',
    'navigation',
    'state',
  };

  static const Set<String> _allowedBreadcrumbTypes = <String>{
    'default',
    'lifecycle',
    'navigation',
    'state',
  };

  static const Set<String> _allowedTagKeys = <String>{
    'app_version',
    'build_mode',
    'feature',
    'locale',
    'os',
    'platform',
  };

  static const Set<String> _allowedContextKeys = <String>{
    'app_state',
    'attempt',
    'code',
    'details',
    'duration_ms',
    'endpoint',
    'method',
    'operation',
    'path_template',
    'reason',
    'retry_count',
    'state',
    'status_code',
  };

  static final RegExp _bearerPattern = RegExp(
    r'Bearer\s+[A-Za-z0-9\-._~+/]+=*',
    caseSensitive: false,
  );

  /// Captures [event] and forwards the sanitized payload if [enabled] is true.
  Future<void> captureEvent(CrashReportEvent event) async {
    if (!enabled) {
      return;
    }
    final payload = sanitizeEvent(event);
    await _sink(payload);
  }

  /// Returns an allowlisted, recursively scrubbed copy of [event].
  Map<String, Object?> sanitizeEvent(CrashReportEvent event) {
    final payload = <String, Object?>{
      'service': serviceName,
      'environment': _scrubText(environment),
      'level': _normalizeLevel(event.level),
      'message': _scrubText(event.message),
    };

    final errorType = event.errorType;
    if (errorType != null && errorType.trim().isNotEmpty) {
      payload['error_type'] = _scrubText(errorType);
    }

    final route = event.route;
    if (route != null && route.trim().isNotEmpty) {
      payload['route'] = _scrubText(route);
    }

    final release = event.release;
    if (release != null && release.trim().isNotEmpty) {
      payload['release'] = _scrubText(release);
    }

    final timestamp = event.timestamp;
    if (timestamp != null) {
      payload['timestamp'] = timestamp.toUtc().toIso8601String();
    }

    final stackTrace = event.stackTrace;
    if (stackTrace != null && stackTrace.trim().isNotEmpty) {
      payload['stack_trace'] = _scrubText(stackTrace);
    }

    final sanitizedTags = _sanitizeTags(event.tags);
    if (sanitizedTags.isNotEmpty) {
      payload['tags'] = sanitizedTags;
    }

    final sanitizedExtra = _sanitizeContextMap(event.extra);
    if (sanitizedExtra.isNotEmpty) {
      payload['extra'] = sanitizedExtra;
    }

    final sanitizedBreadcrumbs = <Map<String, Object?>>[];
    for (final crumb in event.breadcrumbs) {
      final sanitized = _sanitizeBreadcrumb(crumb);
      if (sanitized != null) {
        sanitizedBreadcrumbs.add(sanitized);
      }
    }
    if (sanitizedBreadcrumbs.isNotEmpty) {
      payload['breadcrumbs'] = sanitizedBreadcrumbs;
    }

    return payload;
  }

  String _normalizeLevel(String raw) {
    final normalized = raw.trim().toLowerCase();
    return _allowedLevels.contains(normalized) ? normalized : 'error';
  }

  Map<String, Object?> _sanitizeTags(Map<String, String> tags) {
    final out = <String, Object?>{};
    for (final entry in tags.entries) {
      final key = entry.key.trim();
      if (_allowedTagKeys.contains(key)) {
        out[key] = _scrubText(entry.value);
      }
    }
    return out;
  }

  Map<String, Object?>? _sanitizeBreadcrumb(CrashBreadcrumb crumb) {
    final category = crumb.category.trim().toLowerCase();
    if (!_allowedBreadcrumbCategories.contains(category)) {
      return null;
    }

    final rawType = crumb.type?.trim().toLowerCase();
    if (rawType != null &&
        rawType.isNotEmpty &&
        !_allowedBreadcrumbTypes.contains(rawType)) {
      return null;
    }

    final out = <String, Object?>{'category': category};
    if (rawType != null && rawType.isNotEmpty) {
      out['type'] = rawType;
    }

    final rawLevel = crumb.level;
    if (rawLevel != null && rawLevel.trim().isNotEmpty) {
      out['level'] = _normalizeLevel(rawLevel);
    }

    final rawMessage = crumb.message;
    if (rawMessage != null && rawMessage.trim().isNotEmpty) {
      out['message'] = _scrubText(rawMessage);
    }

    final timestamp = crumb.timestamp;
    if (timestamp != null) {
      out['timestamp'] = timestamp.toUtc().toIso8601String();
    }

    final sanitizedData = _sanitizeContextMap(crumb.data);
    if (sanitizedData.isNotEmpty) {
      out['data'] = sanitizedData;
    }

    return out;
  }

  Map<String, Object?> _sanitizeContextMap(Map<Object?, Object?> input) {
    final out = <String, Object?>{};
    for (final entry in input.entries) {
      final key = entry.key?.toString().trim();
      if (key == null || !_allowedContextKeys.contains(key)) {
        continue;
      }
      out[key] = _sanitizeValue(entry.value);
    }
    return out;
  }

  Object? _sanitizeValue(Object? value) {
    if (value == null || value is num || value is bool) {
      return value;
    }
    if (value is DateTime) {
      return value.toUtc().toIso8601String();
    }
    if (value is String) {
      return _scrubText(value);
    }
    if (value is Map<Object?, Object?>) {
      return _sanitizeContextMap(value);
    }
    if (value is Iterable<Object?>) {
      return value.map(_sanitizeValue).toList(growable: false);
    }
    return _scrubText(value.toString());
  }

  String _scrubText(String text) {
    final scrubbed = _scrubber.scrub(text);
    return scrubbed.replaceAll(_bearerPattern, 'Bearer [redacted]');
  }
}
