import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/observability/crash_reporting.dart';

void main() {
  test('disabled reporter never invokes sink', () async {
    var calls = 0;
    final reporter = CrashReporter(
      enabled: false,
      environment: 'staging',
      sink: (_) async {
        calls++;
      },
    );

    await reporter.captureEvent(
      CrashReportEvent(
        message: 'Unhandled StateError during sync',
        errorType: 'StateError',
        breadcrumbs: <CrashBreadcrumb>[
          CrashBreadcrumb(
            category: 'lifecycle',
            message: 'app_resumed',
          ),
        ],
      ),
    );

    expect(calls, 0);
  });

  test('enabled reporter submits sanitized event with service mobile and environment', () async {
    final captured = <Map<String, Object?>>[];
    final reporter = CrashReporter(
      enabled: true,
      environment: 'staging',
      sink: captured.add,
    );

    final at = DateTime.utc(2026, 12, 16, 17, 30, 0);
    await reporter.captureEvent(
      CrashReportEvent(
        message: 'Sync timeout on catalog fetch',
        errorType: 'TimeoutException',
        level: 'warning',
        route: '/home',
        release: '0.1.0+1',
        timestamp: at,
        tags: const <String, String>{'feature': 'catalog'},
      ),
    );

    expect(captured, hasLength(1));
    final payload = captured.single;
    expect(payload['service'], 'mobile');
    expect(payload['environment'], 'staging');
    expect(payload['level'], 'warning');
    expect(payload['error_type'], 'TimeoutException');
    expect(payload['route'], '/home');
    expect(payload['release'], '0.1.0+1');
    expect(payload['timestamp'], '2026-12-16T17:30:00.000Z');
    expect(payload['message'], 'Sync timeout on catalog fetch');
    expect(payload['tags'], <String, Object?>{'feature': 'catalog'});
  });

  test('drops unsafe fields, unknown keys, and unsafe breadcrumbs while keeping safe lifecycle breadcrumb', () async {
    final captured = <Map<String, Object?>>[];
    final reporter = CrashReporter(
      enabled: true,
      environment: 'production',
      sink: captured.add,
    );

    await reporter.captureEvent(
      CrashReportEvent(
        message: 'Database write failed',
        errorType: 'DatabaseException',
        tags: const <String, String>{
          'feature': 'ledger',
          'authorization': 'Bearer should-not-leak',
          'unknown_tag': 'drop-me',
        },
        extra: <String, Object?>{
          'screen_text': 'Secret balance 12,000,000',
          'raw_sms': 'برداشت 500000 ریال از حساب',
          'sms_body': 'بانک ملی کارت 6037-9970-0000-0001',
          'http_body': '{"refresh_token":"secret-token"}',
          'authorization': 'Bearer top-secret-jwt',
          'console_message': 'console debug sensitive text',
          'unknown_freeform_key': 'arbitrary freeform payload',
          'operation': 'upsert_tx',
        },
        breadcrumbs: <CrashBreadcrumb>[
          CrashBreadcrumb(
            category: 'console',
            type: 'console',
            message: 'console log leak',
          ),
          CrashBreadcrumb(
            category: 'ui.text',
            type: 'ui',
            message: 'TextField value leak',
          ),
          CrashBreadcrumb(
            category: 'http',
            type: 'http',
            message: 'POST /v1/auth/token/refresh',
            data: <String, Object?>{
              'http_body': '{"token":"secret"}',
              'authorization': 'Bearer secret',
            },
          ),
          CrashBreadcrumb(
            category: 'lifecycle',
            type: 'lifecycle',
            level: 'info',
            message: 'app_resumed',
            data: <String, Object?>{
              'state': 'resumed',
              'screen_text': 'must-be-dropped',
              'raw_sms': 'must-be-dropped',
            },
          ),
        ],
      ),
    );

    expect(captured, hasLength(1));
    final payload = captured.single;
    expect(payload['service'], 'mobile');
    expect(payload['environment'], 'production');
    expect(payload['tags'], <String, Object?>{'feature': 'ledger'});
    expect(payload['extra'], <String, Object?>{'operation': 'upsert_tx'});

    final breadcrumbs = payload['breadcrumbs'] as List<Object?>;
    expect(breadcrumbs, hasLength(1));
    final safeCrumb = breadcrumbs.single as Map<String, Object?>;
    expect(safeCrumb['category'], 'lifecycle');
    expect(safeCrumb['message'], 'app_resumed');
    expect(safeCrumb['data'], <String, Object?>{'state': 'resumed'});

    final encoded = jsonEncode(payload);
    for (final forbidden in const <String>[
      'screen_text',
      'Secret balance',
      'raw_sms',
      'sms_body',
      'http_body',
      'authorization',
      'console_message',
      'unknown_freeform_key',
      'arbitrary freeform payload',
      'unknown_tag',
      'console log leak',
      'TextField value leak',
      'must-be-dropped',
      'should-not-leak',
      'top-secret-jwt',
    ]) {
      expect(encoded, isNot(contains(forbidden)));
    }
  });

  test('scrubs Luhn-valid cards, IBANs, and phones (ASCII and Persian) while preserving Luhn-invalid 16-digit numbers', () async {
    final captured = <Map<String, Object?>>[];
    final reporter = CrashReporter(
      enabled: true,
      environment: 'staging',
      sink: captured.add,
    );

    await reporter.captureEvent(
      CrashReportEvent(
        message:
            'CardA 6037-9970-0000-0001 CardB ۶۰۳۷ ۹۹۷۰ ۰۰۰۰ ۰۰۰۱ '
            'InvalidA 6037 9970 0000 0007 InvalidB ۶۰۳۷۹۹۷۰۰۰۰۰۰۰۰۷ '
            'Auth Bearer synthetic-jwt-token',
        stackTrace:
            'IbanA IR120170000000123456789012 '
            'IbanB ir۱۲ ۰۱۷۰ ۰۰۰۰ ۰۰۱۲ ۳۴۵۶ ۷۸۹۰ ۱۲',
        breadcrumbs: <CrashBreadcrumb>[
          CrashBreadcrumb(
            category: 'lifecycle',
            message: 'PhoneA 09123456789 PhoneB +989123456789',
            data: <String, Object?>{
              'reason': 'PhoneC ۰۹۱۲۳۴۵۶۷۸۹ PhoneD +۹۸۹۱۲۳۴۵۶۷۸۹',
            },
          ),
        ],
      ),
    );

    final payload = captured.single;
    final message = payload['message'] as String;
    expect(
      message,
      'CardA [redacted] CardB [redacted] '
      'InvalidA 6037 9970 0000 0007 InvalidB 6037997000000007 '
      'Auth Bearer [redacted]',
    );
    expect(message, isNot(contains('6037-9970-0000-0001')));
    expect(message, isNot(contains('synthetic-jwt-token')));

    final stackTrace = payload['stack_trace'] as String;
    expect(stackTrace, 'IbanA [redacted] IbanB [redacted]');

    final crumb = (payload['breadcrumbs'] as List<Object?>).single
        as Map<String, Object?>;
    expect(crumb['message'], 'PhoneA [redacted] PhoneB [redacted]');
    expect(crumb['data'], <String, Object?>{
      'reason': 'PhoneC [redacted] PhoneD [redacted]',
    });
  });

  test('recursively nested maps/lists and pre-attached breadcrumbs cannot bypass filter', () async {
    final captured = <Map<String, Object?>>[];
    final reporter = CrashReporter(
      enabled: true,
      environment: 'staging',
      sink: captured.add,
    );

    await reporter.captureEvent(
      CrashReportEvent(
        message: 'Nested payload test',
        extra: <String, Object?>{
          'breadcrumbs': <Object?>[
            <String, Object?>{'category': 'console', 'message': 'smuggled-1'},
          ],
          'details': <String, Object?>{
            'operation': 'batch_parse',
            'raw_sms': 'smuggled-sms',
            'breadcrumbs': <Object?>[
              <String, Object?>{'category': 'http', 'message': 'smuggled-2'},
            ],
            'details': <Object?>[
              <String, Object?>{
                'code': 'IR120170000000123456789012',
                'http_body': 'smuggled-http-body',
                'unknown_nested': 'smuggled-unknown',
              },
              'Phone +۹۸۹۱۲۳۴۵۶۷۸۹',
            ],
          },
        },
        breadcrumbs: <CrashBreadcrumb>[
          CrashBreadcrumb(
            category: 'lifecycle',
            message: 'pre_attached_lifecycle',
            data: <String, Object?>{
              'breadcrumbs': <Object?>[
                <String, Object?>{'category': 'ui.text', 'message': 'smuggled-3'},
              ],
              'details': <String, Object?>{
                'authorization': 'Bearer smuggled-token',
                'reason': 'Card 6037-9970-0000-0001',
              },
            },
          ),
          CrashBreadcrumb(
            category: 'http_body',
            message: 'pre_attached_unsafe_category',
          ),
        ],
      ),
    );

    final payload = captured.single;
    expect(payload['extra'], <String, Object?>{
      'details': <String, Object?>{
        'operation': 'batch_parse',
        'details': <Object?>[
          <String, Object?>{'code': '[redacted]'},
          'Phone [redacted]',
        ],
      },
    });

    final breadcrumbs = payload['breadcrumbs'] as List<Object?>;
    expect(breadcrumbs, hasLength(1));
    final crumb = breadcrumbs.single as Map<String, Object?>;
    expect(crumb['category'], 'lifecycle');
    expect(crumb['data'], <String, Object?>{
      'details': <String, Object?>{'reason': 'Card [redacted]'},
    });

    final encoded = jsonEncode(payload);
    for (final smuggled in const <String>[
      'smuggled-1',
      'smuggled-2',
      'smuggled-3',
      'smuggled-sms',
      'smuggled-http-body',
      'smuggled-unknown',
      'smuggled-token',
      'pre_attached_unsafe_category',
    ]) {
      expect(encoded, isNot(contains(smuggled)));
    }
  });
}
