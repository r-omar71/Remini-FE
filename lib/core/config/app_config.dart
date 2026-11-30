/// Build-time settings, passed with `--dart-define`.
///
/// ```bash
/// flutter run --dart-define=API_URL=http://192.168.1.20:8000
/// ```
abstract final class AppConfig {
  /// Backend base URL. Defaults to the Android emulator's address for the
  /// host machine; on a real device use your laptop's IP address.
  static const String apiUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );
}
