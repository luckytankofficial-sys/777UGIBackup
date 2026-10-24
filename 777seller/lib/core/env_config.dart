class EnvConfig {
  static Future<void> initialize() async {
    // No-op fallback logic, dotenv is removed
  }

  static String get environment =>
      const String.fromEnvironment('APP_ENV', defaultValue: 'production');

  static bool get isTestnet => false;

  static String get apiBaseUrl => const String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'http://127.0.0.1:5001',
      );

  static String get lanBaseUrl => const String.fromEnvironment(
        'LAN_BASE_URL',
        defaultValue: 'http://10.236.5.173:5001',
      );
}
