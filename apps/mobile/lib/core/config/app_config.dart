/// Runtime application configuration (INV-4: client communicates only with core-api).
abstract final class AppConfig {
  static const String coreApiBaseUrl = String.fromEnvironment(
    'CORE_API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8080/api',
  );

  static const bool demoMode = bool.fromEnvironment(
    'DEMO_MODE',
    defaultValue: false,
  );

  static const String appVersion = '0.1.0';
}
