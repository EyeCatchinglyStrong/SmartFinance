import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/observability/crash_reporting.dart';

void main() {
  test('disabled reporter never invokes sink', () async {
    var calls = 0;
    final reporter = CrashReporter(
      enabled: false,
      environment: 'staging',
      sink: (_) {
        calls++;
      },
    );
    await reporter.captureEvent(const CrashReportEvent(message: 'private'));
    expect(calls, 0);
  });

  test('only fixed diagnostic values reach the local sink', () async {
    final captured = <Map<String, Object?>>[];
    final reporter = CrashReporter(
      enabled: true,
      environment: 'staging',
      sink: captured.add,
    );
    await reporter.captureEvent(
      CrashReportEvent(
        message: 'private screen text',
        errorType: 'private error',
        route: '/private route',
        release: 'private release',
        stackTrace: 'private stack',
        tags: const {'feature': 'private tag', 'locale': 'fa'},
        extra: const {
          'operation': 'private operation',
          'details': {'state': 'private nested'},
          'retry_count': 123456789,
          'status_code': 123456789,
          'state': 'resumed',
        },
        breadcrumbs: const [
          CrashBreadcrumb(
            category: 'lifecycle',
            message: 'private crumb',
            data: {'state': 'resumed', 'reason': 'private reason'},
          ),
          CrashBreadcrumb(
            category: 'private category',
            message: 'private other',
          ),
        ],
      ),
    );
    final payload = captured.single;
    expect(payload['service'], 'mobile');
    expect(payload['environment'], 'staging');
    expect(payload['tags'], {'locale': 'fa'});
    expect(payload['extra'], {'state': 'resumed'});
    expect(payload['breadcrumbs'], [
      {
        'category': 'lifecycle',
        'data': {'state': 'resumed'},
      },
    ]);
    expect(jsonEncode(payload), isNot(contains('private')));
    expect(jsonEncode(payload), isNot(contains('123456789')));
  });
}
