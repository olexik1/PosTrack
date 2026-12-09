class AppConfig {
  static const String appEnv = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'dev',
  );

  static const String appName = String.fromEnvironment(
    'APP_NAME',
    defaultValue: 'Mail Tracking (DEV)',
  );

  static const bool showDebugBanner = bool.fromEnvironment(
    'SHOW_DEBUG_BANNER',
    defaultValue: true,
  );

  static const String _sentryTracesSampleRateRaw = String.fromEnvironment(
    'SENTRY_TRACES_SAMPLE_RATE',
    defaultValue: '1.0',
  );

  static const bool enableAnalyticsDebug = bool.fromEnvironment(
    'ENABLE_ANALYTICS_DEBUG',
    defaultValue: true,
  );

  static double get sentryTracesSampleRate =>
      double.tryParse(_sentryTracesSampleRateRaw) ?? 1.0;

  static bool get isProd => appEnv == 'prod';
}