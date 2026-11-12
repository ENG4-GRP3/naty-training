import 'package:flutter/foundation.dart';

/// Environment the app was compiled for.
enum AppEnvironment { dev, prod }

/// Compile-time configuration, supplied via `--dart-define`.
///
/// ```sh
/// flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080
/// ```
///
/// When `API_BASE_URL` is omitted the app falls back to the local
/// docker-compose backend (`docker-compose.yml` exposes it on :8080), picking
/// the right loopback alias for the current platform.
abstract final class AppConfig {
  static const String _baseUrlOverride = String.fromEnvironment('API_BASE_URL');

  static const String _environment = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'dev',
  );

  static AppEnvironment get environment =>
      _environment == 'prod' ? AppEnvironment.prod : AppEnvironment.dev;

  static bool get isProduction => environment == AppEnvironment.prod;

  /// Serves canned data instead of calling the API, for UI work without a
  /// backend: `flutter run --dart-define=USE_MOCKS=true`.
  static const bool useMocks = bool.fromEnvironment('USE_MOCKS');

  /// Base URL of the Spring Boot API.
  static String get apiBaseUrl {
    if (_baseUrlOverride.isNotEmpty) return _baseUrlOverride;
    // The Android emulator reaches the host machine through 10.0.2.2; the iOS
    // simulator shares the host network stack and can use localhost directly.
    return defaultTargetPlatform == TargetPlatform.android
        ? 'http://10.0.2.2:8080'
        : 'http://localhost:8080';
  }

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 30);
  static const Duration sendTimeout = Duration(seconds: 30);

  /// Log HTTP traffic only outside of release builds.
  static bool get enableNetworkLogging => !kReleaseMode;
}
