/// Compile-time and default configuration.
///
/// The API address can be baked into a build with
/// `flutter build apk --dart-define=API_BASE_URL=https://my-api.example.com`
/// and can also be changed at runtime from the login or settings screen.
class AppConfig {
  AppConfig._();

  static const String defaultApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:4000', // Android emulator -> host machine
  );

  static const String tvmazeBaseUrl = 'https://api.tvmaze.com';

  static const Duration requestTimeout = Duration(seconds: 12);
  static const Duration healthTimeout = Duration(seconds: 5);
  static const Duration periodicSync = Duration(minutes: 2);

  /// How long TVmaze search results stay "fresh" in the offline cache.
  static const Duration discoverCacheTtl = Duration(hours: 12);
}
