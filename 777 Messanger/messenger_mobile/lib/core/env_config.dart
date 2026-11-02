class EnvConfig {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://backend777.vercel.app/api',
  );

  static const String socketUrl = String.fromEnvironment(
    'SOCKET_URL',
    defaultValue: 'https://backend777.vercel.app',
  );

  static const String guestCallBaseUrl = String.fromEnvironment(
    'CALL_BASE_URL',
    defaultValue: 'https://call777.vercel.app',
  );
}

