class EnvConfig {
  static String get defaultHost =>
      const String.fromEnvironment('API_HOST', defaultValue: 'backend777.vercel.app');
  static String get localhost => defaultHost;
  static String get lanHost =>
      const String.fromEnvironment('LAN_HOST', defaultValue: 'backend777.vercel.app');
  static String get sellerHost =>
      const String.fromEnvironment('SELLER_HOST', defaultValue: 'sellerregistration777.vercel.app');
  static String get sellerWebUrl =>
      const String.fromEnvironment('SELLER_WEB_URL', defaultValue: 'https://sellerregistration777.vercel.app');
  static String get androidEmulatorHost =>
      const String.fromEnvironment('ANDROID_EMULATOR_HOST', defaultValue: 'backend777.vercel.app');

  static String get apiBaseUrl => const String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'https://backend777.vercel.app/api',
      );
  static String get fallbackBaseUrl => const String.fromEnvironment(
        'FALLBACK_API_BASE_URL',
        defaultValue: 'https://backend777.vercel.app/api',
      );
  static String get lanBaseUrl => const String.fromEnvironment(
        'LAN_API_BASE_URL',
        defaultValue: 'https://backend777.vercel.app/api',
      );

  static bool get isProduction =>
      const bool.fromEnvironment('PRODUCTION_MODE', defaultValue: true);
}
