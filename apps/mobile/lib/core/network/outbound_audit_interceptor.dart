import 'dart:typed_data';

import 'package:dio/dio.dart';

typedef OutboundAuditSink = Future<void> Function(OutboundAuditRecord record);

const _auditDescriptorKey = '_sf_outbound_audit_descriptor';

/// A value-free description of one actual HTTP transport attempt.
class OutboundAuditRecord {
  OutboundAuditRecord({
    required this.at,
    required this.method,
    required this.pathTemplate,
    required this.purpose,
    required Iterable<String> fieldPaths,
    required this.requestBytes,
    required this.responseStatus,
  }) : fieldPaths = List<String>.unmodifiable(
         fieldPaths.toSet().toList()..sort(),
       );

  final DateTime at;
  final String method;
  final String pathTemplate;
  final String purpose;
  final List<String> fieldPaths;
  final int? requestBytes;
  final int? responseStatus;

  Map<String, Object?> toJson() => <String, Object?>{
    'at': at.toUtc().toIso8601String(),
    'method': method,
    'path_template': pathTemplate,
    'purpose': purpose,
    'field_paths': fieldPaths,
    'request_bytes': requestBytes,
    'response_status': responseStatus,
  };
}

class OutboundAuditInterceptor extends Interceptor {
  OutboundAuditInterceptor({
    required OutboundAuditSink sink,
    DateTime Function()? now,
  }) : _sink = sink,
       _now = now ?? DateTime.now;

  static const unknownRoute = '/unknown';
  final OutboundAuditSink _sink;
  final DateTime Function() _now;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    try {
      options.extra[_auditDescriptorKey] = _descriptor(options);
    } on Object {
      options.extra[_auditDescriptorKey] = _AuditDescriptor(
        at: _safeNow(),
        method: 'OTHER',
        pathTemplate: unknownRoute,
        purpose: 'other',
        fieldPaths: const <String>[],
      );
    }
    handler.next(options);
  }

  HttpClientAdapter wrap(HttpClientAdapter delegate) =>
      _OutboundAuditTransportAdapter(delegate, _recordTransport);

  _AuditDescriptor _descriptor(RequestOptions options) {
    final normalized = _normalize(options.method, options.path);
    return _AuditDescriptor(
      at: _safeNow(),
      method: normalized == null ? 'OTHER' : options.method.toUpperCase(),
      pathTemplate: normalized?.path ?? unknownRoute,
      purpose: normalized?.purpose ?? 'other',
      fieldPaths: normalized == null
          ? const <String>[]
          : _extract(options.data, normalized.fields),
    );
  }

  void _recordTransport(
    RequestOptions options,
    int? status,
    int? requestBytes,
  ) {
    try {
      final descriptor = options.extra[_auditDescriptorKey] is _AuditDescriptor
          ? options.extra[_auditDescriptorKey] as _AuditDescriptor
          : _descriptor(options);
      final record = OutboundAuditRecord(
        at: descriptor.at,
        method: descriptor.method,
        pathTemplate: descriptor.pathTemplate,
        purpose: descriptor.purpose,
        fieldPaths: descriptor.fieldPaths,
        requestBytes: requestBytes,
        responseStatus: status,
      );
      // Isolate both a synchronously throwing sink and an asynchronously failing one.
      try {
        _sink(record).then<void>((_) {}, onError: (Object _, StackTrace _) {});
      } on Object {
        // Audit storage cannot affect network behavior.
      }
    } on Object {
      // Clock, size, and extraction failures also cannot affect the request.
    }
  }

  DateTime _safeNow() {
    try {
      return _now();
    } on Object {
      return DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    }
  }

  List<String> _extract(Object? body, Map<String, Object> schema) {
    final found = <String>{};
    void walk(Object? value, Map<String, Object> tree, String prefix) {
      if (value is List && tree['[]'] is Map<String, Object>) {
        final child = tree['[]'] as Map<String, Object>;
        for (final item in value) {
          walk(item, child, '$prefix[]');
        }
      } else if (value is Map) {
        for (final entry in value.entries) {
          final key = entry.key;
          if (key is! String || !_safeFieldName.hasMatch(key)) continue;
          final child = tree[key];
          if (child == null) continue;
          final path = prefix.isEmpty ? key : '$prefix.$key';
          if (child is Map<String, Object> && child.isNotEmpty) {
            walk(entry.value, child, path);
          } else {
            found.add(path);
          }
        }
      }
    }

    walk(body, schema, '');
    final paths = found.toList()..sort();
    return paths;
  }

  static final _safeFieldName = RegExp(r'^[a-z][a-z0-9_]{0,63}$');

  _Route? _normalize(String method, String path) {
    final verb = method.toUpperCase();
    final pathOnly = path.split(RegExp(r'[?#]')).first;
    for (final route in _routes) {
      if (route.method != verb) continue;
      if (route.path == pathOnly) return route;
      if (route.path == '/v1/spaces/{id}' &&
          RegExp(r'^/v1/spaces/[^/]+$').hasMatch(pathOnly)) {
        return route;
      }
      if (route.path == '/v1/spaces/{id}/settlement-plan' &&
          RegExp(r'^/v1/spaces/[^/]+/settlement-plan$').hasMatch(pathOnly)) {
        return route;
      }
      if (route.path == '/v1/spaces/{id}/settlements/{id}:confirm' &&
          RegExp(r'^/v1/spaces/[^/]+/settlements/[^/]+:confirm$')
              .hasMatch(pathOnly)) {
        return route;
      }
    }
    return null;
  }

  static const _leaf = <String, Object>{};
  static const _classifyItem = <String, Object>{
    'item_id': _leaf,
    'merchant_text': _leaf,
    'merchant_key': _leaf,
    'direction': _leaf,
    'amount_bucket': _leaf,
    'bank_id': _leaf,
    'txn_type': _leaf,
    'locale': _leaf,
  };
  static const _wallet = <String, Object>{
    'chain': _leaf,
    'network': _leaf,
    'address': _leaf,
  };
  static const _syncRecord = <String, Object>{
    'table': _leaf,
    'id': _leaf,
    'version': _leaf,
    'updated_at': _leaf,
    'deleted_at': _leaf,
    'server_seq': _leaf,
    'fields': _leaf,
  };
  static const _routes = <_Route>[
    _Route('POST', '/v1/devices/challenge', 'auth', _leaf),
    _Route('POST', '/v1/devices/register', 'auth', <String, Object>{
      'public_key': _leaf,
      'nonce': _leaf,
      'signature': _leaf,
      'platform': _leaf,
      'app_version': _leaf,
    }),
    _Route('POST', '/v1/auth/token/refresh', 'auth', <String, Object>{
      'refresh_token': _leaf,
    }),
    _Route('POST', '/v1/auth/otp/send', 'auth', <String, Object>{
      'phone': _leaf,
      'channel': _leaf,
      'captcha': _leaf,
    }),
    _Route('POST', '/v1/auth/otp/verify', 'auth', <String, Object>{
      'phone': _leaf,
      'code': _leaf,
    }),
    _Route('GET', '/v1/auth/captcha', 'auth', _leaf),
    _Route('POST', '/v1/auth/logout', 'auth', _leaf),
    _Route('GET', '/v1/me', 'auth', _leaf),
    _Route('GET', '/v1/catalog/taxonomy', 'catalog', _leaf),
    _Route('GET', '/v1/catalog/templates', 'catalog', _leaf),
    _Route('GET', '/v1/catalog/merchant-dictionary', 'catalog', _leaf),
    _Route('POST', '/v1/classify', 'classify', <String, Object>{
      'taxonomy_version': _leaf,
      'items': <String, Object>{'[]': _classifyItem},
    }),
    _Route('POST', '/v1/feedback', 'classify', <String, Object>{
      'merchant_text': _leaf,
      'merchant_key': _leaf,
      'from_category_id': _leaf,
      'to_category_id': _leaf,
      'from_level': _leaf,
      'model_ref': _leaf,
      'taxonomy_version': _leaf,
    }),
    _Route('POST', '/v1/search/interpret', 'search', <String, Object>{
      'query': _leaf,
      'locale': _leaf,
      'today_jalali': _leaf,
      'taxonomy_version': _leaf,
    }),
    _Route('POST', '/v1/crypto/balances', 'crypto', <String, Object>{
      'wallets': <String, Object>{'[]': _wallet},
    }),
    _Route('GET', '/v1/crypto/prices', 'crypto', _leaf),
    _Route('DELETE', '/v1/me', 'auth', _leaf),
    _Route('DELETE', '/v1/devices/me', 'auth', _leaf),
    _Route('GET', '/v1/sync/status', 'sync', _leaf),
    _Route('POST', '/v1/sync/push', 'sync', <String, Object>{
      'device_id': _leaf,
      'records': <String, Object>{'[]': _syncRecord},
    }),
    _Route('GET', '/v1/sync/pull', 'sync', _leaf),
    _Route('DELETE', '/v1/sync/replica', 'sync', _leaf),
    _Route('GET', '/v1/dashboard/summary', 'sync', _leaf),
    _Route('GET', '/v1/spaces', 'spaces', _leaf),
    _Route('POST', '/v1/spaces', 'spaces', <String, Object>{
      'name': _leaf,
      'my_nickname': _leaf,
    }),
    _Route('POST', '/v1/spaces/join', 'spaces', <String, Object>{
      'invite_code': _leaf,
      'nickname': _leaf,
      'claim_member_id': _leaf,
    }),
    _Route('GET', '/v1/spaces/{id}', 'spaces', _leaf),
    _Route('DELETE', '/v1/spaces/{id}', 'spaces', _leaf),
    _Route('GET', '/v1/spaces/{id}/settlement-plan', 'spaces', _leaf),
    _Route('POST', '/v1/spaces/{id}/settlements/{id}:confirm', 'spaces', _leaf),
    _Route('POST', '/admin/v1/auth/login', 'auth', <String, Object>{
      'email': _leaf,
      'password': _leaf,
      'totp': _leaf,
    }),
    _Route('POST', '/admin/v1/auth/refresh', 'auth', _leaf),
    _Route('POST', '/admin/v1/auth/logout', 'auth', _leaf),
    _Route('GET', '/admin/v1/templates', 'catalog', _leaf),
    _Route('POST', '/v1/catalog/skeletons', 'catalog', <String, Object>{
      'items': <String, Object>{
        '[]': <String, Object>{
          'bank_id': _leaf,
          'sender_id': _leaf,
          'skeleton_text': _leaf,
          'bundle_version': _leaf,
          'skeleton': _leaf,
        },
      },
    }),
    _Route('POST', '/v1/catalog/parse-stats', 'catalog', <String, Object>{
      'day': _leaf,
      'bundle_version': _leaf,
      'stats': <String, Object>{
        '[]': <String, Object>{
          'template_id': _leaf,
          'matched': _leaf,
          'fallback': _leaf,
        },
      },
    }),
  ];
}

class _Route {
  const _Route(this.method, this.path, this.purpose, this.fields);
  final String method;
  final String path;
  final String purpose;
  final Map<String, Object> fields;
}

class _AuditDescriptor {
  _AuditDescriptor({
    required this.at,
    required this.method,
    required this.pathTemplate,
    required this.purpose,
    required Iterable<String> fieldPaths,
  }) : fieldPaths = List<String>.unmodifiable(fieldPaths);

  final DateTime at;
  final String method;
  final String pathTemplate;
  final String purpose;
  final List<String> fieldPaths;
}

/// Captures Dio's post-transform content length and adapter status without
/// consuming or retaining request/response bytes.
class _OutboundAuditTransportAdapter implements HttpClientAdapter {
  _OutboundAuditTransportAdapter(this._delegate, this._record);

  final HttpClientAdapter _delegate;
  final void Function(RequestOptions, int?, int?) _record;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final size = _knownEncodedSize(options);
    try {
      final response = await _delegate.fetch(
        options,
        requestStream,
        cancelFuture,
      );
      _record(options, response.statusCode, size);
      return response;
    } on Object {
      _record(options, null, size);
      rethrow;
    }
  }

  int? _knownEncodedSize(RequestOptions options) {
    if (options.data == null) return 0;
    // Dio accepts caller supplied length for streams without validating it.
    if (options.data is Stream) return null;
    Object? rawLength;
    for (final entry in options.headers.entries) {
      if (entry.key.toLowerCase() == Headers.contentLengthHeader) {
        rawLength = entry.value;
        break;
      }
    }
    if (rawLength is int) return rawLength >= 0 ? rawLength : null;
    if (rawLength is String &&
        RegExp(r'^(0|[1-9][0-9]*)$').hasMatch(rawLength)) {
      final parsed = int.tryParse(rawLength);
      return parsed != null && parsed >= 0 ? parsed : null;
    }
    return null;
  }

  @override
  void close({bool force = false}) => _delegate.close(force: force);
}
