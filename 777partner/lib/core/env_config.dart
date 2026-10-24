class EnvConfig {
  static String get defaultHost =>
      const String.fromEnvironment('API_HOST', defaultValue: '127.0.0.1:5001');
  static String get localhost => defaultHost;
  static String get lanHost =>
      const String.fromEnvironment('LAN_HOST', defaultValue: '10.116.176.136:5001');
  static String get sellerHost =>
      const String.fromEnvironment('SELLER_HOST', defaultValue: '10.116.176.136:8080');
  static String get sellerWebUrl =>
      const String.fromEnvironment('SELLER_WEB_URL', defaultValue: 'http://10.116.176.136:8080');
  static String get androidEmulatorHost =>
      const String.fromEnvironment('ANDROID_EMULATOR_HOST', defaultValue: '10.116.176.136:5001');

  static String get apiBaseUrl => const String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'http://127.0.0.1:5001/api',
      );
  static String get fallbackBaseUrl => const String.fromEnvironment(
        'FALLBACK_API_BASE_URL',
        defaultValue: '',
      );
  static String get lanBaseUrl => const String.fromEnvironment(
        'LAN_API_BASE_URL',
        defaultValue: 'http://127.0.0.1:5001/api',
      );

  static bool get isProduction =>
      const bool.fromEnvironment('PRODUCTION_MODE', defaultValue: false);
}
