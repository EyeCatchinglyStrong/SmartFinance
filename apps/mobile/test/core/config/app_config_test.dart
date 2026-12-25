import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartfinance/core/config/app_config.dart';
import 'package:smartfinance/core/network/api_client.dart';
import 'package:smartfinance/features/auth/data/token_store.dart';

const String _defaultCoreApiBaseUrl = 'http://10.0.2.2:8080/api';
const bool _hasCoreApiOverride = bool.hasEnvironment('CORE_API_BASE_URL');
const String _definedCoreApiBaseUrl = String.fromEnvironment(
  'CORE_API_BASE_URL',
);

const Set<String> _allowedEnvironmentKeys = <String>{
  'CORE_API_BASE_URL',
  'DEMO_MODE',
  'SF_GALLERY',
  'CATALOG_UPDATE_PUBLIC_KEY',
  'CATALOG_UPDATE_KEY_ID',
};

const Set<String> _allowedNetworkOrigins = <String>{_defaultCoreApiBaseUrl};

final RegExp _envPattern = RegExp(
  r'''(?:(?:String|bool|int)\.fromEnvironment|bool\.hasEnvironment)\(\s*['"]([^'"]+)['"]''',
);
final RegExp _urlLiteralPattern = RegExp(
  r'''(?:https?|grpcs?|wss?)://[^\s'"`)]+''',
  caseSensitive: false,
);
final RegExp _port50051Pattern = RegExp(r'(?<![0-9])50051(?![0-9])');
final RegExp _declPattern = RegExp(
  r'(?:const|final|var|String|Uri)\s+([A-Za-z_][A-Za-z0-9_]*)\s*=',
);

List<String> _tokenizeIdentifier(String identifier) {
  final camelSplit = identifier.replaceAllMapped(
    RegExp(r'([a-z0-9])([A-Z])'),
    (m) => '${m[1]}_${m[2]}',
  );
  return camelSplit
      .split('_')
      .map((part) => part.trim().toLowerCase())
      .where((part) => part.isNotEmpty)
      .toList(growable: false);
}

List<String> scanIngressViolations(
  String source, {
  String path = 'fixture.dart',
}) {
  final violations = <String>[];

  for (final match in _envPattern.allMatches(source)) {
    final key = match[1]!;
    if (!_allowedEnvironmentKeys.contains(key)) {
      violations.add('$path: unapproved environment define "$key"');
    }
  }

  for (final match in _urlLiteralPattern.allMatches(source)) {
    final url = match[0]!;
    if (!_allowedNetworkOrigins.contains(url)) {
      violations.add('$path: unapproved network origin "$url"');
    }
  }

  if (_port50051Pattern.hasMatch(source)) {
    violations.add('$path: forbidden gRPC port 50051 reference');
  }

  for (final match in _declPattern.allMatches(source)) {
    final name = match[1]!;
    final tokens = _tokenizeIdentifier(name).toSet();
    final hasEndpointNoun = tokens.any(
      const <String>{
        'url',
        'uri',
        'host',
        'endpoint',
        'origin',
        'server',
        'port',
        'addr',
        'address',
        'dsn',
      }.contains,
    );
    if (tokens.contains('grpc')) {
      violations.add('$path: forbidden gRPC identifier "$name"');
    } else if (tokens.contains('ai') && hasEndpointNoun) {
      violations.add('$path: forbidden AI endpoint identifier "$name"');
    } else if (tokens.contains('sentry') && hasEndpointNoun) {
      violations.add('$path: forbidden Sentry endpoint identifier "$name"');
    } else if (hasEndpointNoun &&
        tokens.any(
          const <String>{'extra', 'secondary', 'alt', 'alternate'}.contains,
        )) {
      violations.add('$path: forbidden additional API host "$name"');
    }
  }

  return violations;
}

class _CapturingAdapter implements HttpClientAdapter {
  _CapturingAdapter({this.onFetch});

  final Future<ResponseBody> Function(RequestOptions options)? onFetch;
  final List<RequestOptions> requests = <RequestOptions>[];
  RequestOptions? get lastOptions => requests.isEmpty ? null : requests.last;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (onFetch != null) {
      return onFetch!(options);
    }
    return ResponseBody.fromString(
      jsonEncode(<String, Object>{'ok': true}),
      200,
      headers: const <String, List<String>>{
        Headers.contentTypeHeader: <String>['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('AppConfig.coreApiBaseUrl matches default or build-time override', () {
    if (_hasCoreApiOverride) {
      expect(_definedCoreApiBaseUrl, isNotEmpty);
      expect(AppConfig.coreApiBaseUrl, _definedCoreApiBaseUrl);
    } else {
      expect(AppConfig.coreApiBaseUrl, _defaultCoreApiBaseUrl);
    }
  });

  test('buildCoreDio uses AppConfig.coreApiBaseUrl by default', () async {
    final adapter = _CapturingAdapter();
    final dio = buildCoreDio(
      tokenStore: InMemoryTokenStore(),
      httpClientAdapter: adapter,
    );

    expect(dio.options.baseUrl, AppConfig.coreApiBaseUrl);

    final response = await dio.get<dynamic>('/v1/catalog/taxonomy');
    expect(response.statusCode, 200);
    expect(adapter.lastOptions?.baseUrl, AppConfig.coreApiBaseUrl);
    expect(
      adapter.lastOptions?.uri.toString(),
      '${AppConfig.coreApiBaseUrl}/v1/catalog/taxonomy',
    );
  });

  test(
    'buildCoreDio routes both initial 401 request and /v1/auth/token/refresh through AppConfig.coreApiBaseUrl',
    () async {
      final tokenStore = InMemoryTokenStore();
      await tokenStore.saveSession(
        const DeviceSession(
          deviceId: 'dev-1',
          accessToken: 'expired-access',
          refreshToken: 'valid-refresh',
        ),
      );

      var taxonomyCalls = 0;
      final adapter = _CapturingAdapter(
        onFetch: (options) async {
          if (options.path == '/v1/auth/token/refresh') {
            return ResponseBody.fromString(
              jsonEncode(<String, Object>{
                'access_token': 'fresh-access',
                'refresh_token': 'fresh-refresh',
              }),
              200,
              headers: const <String, List<String>>{
                Headers.contentTypeHeader: <String>['application/json'],
              },
            );
          }
          taxonomyCalls++;
          if (taxonomyCalls == 1) {
            return ResponseBody.fromString(
              jsonEncode(<String, Object>{'error': 'unauthorized'}),
              401,
              headers: const <String, List<String>>{
                Headers.contentTypeHeader: <String>['application/json'],
              },
            );
          }
          return ResponseBody.fromString(
            jsonEncode(<String, Object>{'ok': true}),
            200,
            headers: const <String, List<String>>{
              Headers.contentTypeHeader: <String>['application/json'],
            },
          );
        },
      );

      final dio = buildCoreDio(
        tokenStore: tokenStore,
        httpClientAdapter: adapter,
      );

      final response = await dio.get<dynamic>('/v1/catalog/taxonomy');
      expect(response.statusCode, 200);
      expect(adapter.requests, hasLength(3));

      expect(adapter.requests[0].path, '/v1/catalog/taxonomy');
      expect(adapter.requests[0].baseUrl, AppConfig.coreApiBaseUrl);
      expect(
        adapter.requests[0].uri.toString(),
        '${AppConfig.coreApiBaseUrl}/v1/catalog/taxonomy',
      );

      expect(adapter.requests[1].path, '/v1/auth/token/refresh');
      expect(adapter.requests[1].baseUrl, AppConfig.coreApiBaseUrl);
      expect(
        adapter.requests[1].uri.toString(),
        '${AppConfig.coreApiBaseUrl}/v1/auth/token/refresh',
      );

      expect(adapter.requests[2].path, '/v1/catalog/taxonomy');
      expect(adapter.requests[2].baseUrl, AppConfig.coreApiBaseUrl);
      expect(
        adapter.requests[2].headers['Authorization'],
        'Bearer fresh-access',
      );
      expect((await tokenStore.readSession())?.accessToken, 'fresh-access');
    },
  );

  group('ingress architecture scanner unit fixtures', () {
    test('flags AI_GRPC_URL, http://ai:50051, and extra API hosts', () {
      const badEnvFixture = '''
const aiGrpcUrl = String.fromEnvironment('AI_GRPC_URL');
''';
      expect(
        scanIngressViolations(badEnvFixture, path: 'bad_env.dart'),
        containsAll(<Matcher>[
          contains('AI_GRPC_URL'),
          contains('aiGrpcUrl'),
        ]),
      );

      const badUrlFixture = '''
const endpoint = 'http://ai:50051';
''';
      expect(
        scanIngressViolations(badUrlFixture, path: 'bad_url.dart'),
        containsAll(<Matcher>[
          contains('http://ai:50051'),
          contains('50051'),
        ]),
      );

      const badSecondaryFixture = '''
const String secondaryApiUrl = 'https://other.example.test/api';
''';
      expect(
        scanIngressViolations(badSecondaryFixture, path: 'bad_secondary.dart'),
        containsAll(<Matcher>[
          contains('https://other.example.test/api'),
          contains('secondaryApiUrl'),
        ]),
      );
    });

    test('allows DEMO_MODE, SF_GALLERY, catalog keys, and ordinary words like email', () {
      const validFixture = '''
const String coreApiBaseUrl = String.fromEnvironment(
  'CORE_API_BASE_URL',
  defaultValue: 'http://10.0.2.2:8080/api',
);
const bool demoMode = bool.fromEnvironment('DEMO_MODE', defaultValue: false);
const bool kGalleryEnabled = bool.fromEnvironment('SF_GALLERY');
const String catalogPubKey = String.fromEnvironment('CATALOG_UPDATE_PUBLIC_KEY');
const String catalogKeyId = String.fromEnvironment('CATALOG_UPDATE_KEY_ID');
const String userEmailUrl = '/profile/email';
const String detailEndpoint = '/v1/transactions/detail';
const String domainHost = 'local';
''';
      expect(scanIngressViolations(validFixture, path: 'valid.dart'), isEmpty);
    });
  });

  test('lib/ contains only core-api ingress configuration (INV-4)', () {
    final libDir = Directory('lib');
    expect(libDir.existsSync(), isTrue);

    final dartFiles = libDir
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));

    expect(dartFiles, isNotEmpty);

    final allViolations = <String>[];
    for (final file in dartFiles) {
      final content = file.readAsStringSync();
      allViolations.addAll(
        scanIngressViolations(content, path: file.path),
      );
    }

    expect(allViolations, isEmpty);
  });
}
