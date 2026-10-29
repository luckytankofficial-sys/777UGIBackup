class EnvConfig {
  static Future<void> initialize() async {
    // No-op fallback logic, dotenv is removed
  }

  static String get environment =>
      const String.fromEnvironment('APP_ENV', defaultValue: 'production');

  static bool get isTestnet => false;

  static String get apiBaseUrl => const String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'https://backend777.vercel.app',
      );

  static String get lanBaseUrl => const String.fromEnvironment(
        'LAN_BASE_URL',
        defaultValue: 'https://backend777.vercel.app',
      );
}
