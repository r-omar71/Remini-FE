/// Build-time settings, passed with `--dart-define`.
///
/// ```bash
/// flutter run --dart-define=API_URL=http://192.168.1.20:8000
/// ```
abstract final class AppConfig {
  /// Brand name shown in the header. Never translated.
  static const String brandName = 'Remi';

  /// Backend base URL. Defaults to the Android emulator's address for the
  /// host machine; on a real device use your laptop's IP address.
  static const String apiUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );

  /// Sprint 1 has no login: the app works with the one seeded test patient.
  static const String testPatientId = String.fromEnvironment(
    'TEST_PATIENT_ID',
    defaultValue: '6f1c2a4e-8b7d-4c3a-9e21-5d0f7a3b9c10',
  );

  /// Use the pretend camera instead of the real one, e.g. on an emulator
  /// with no usable front camera:
  /// `flutter run --dart-define=FAKE_CAMERA=true`.
  static const bool fakeCamera = bool.fromEnvironment('FAKE_CAMERA');

  /// How many recent sessions the dashboard asks for (backend default: 20).
  static const int recentSessionsLimit = 20;

  /// How many sessions the All sessions screen asks for.
  static const int allSessionsLimit = 100;

  /// How long a session runs. The photos share this time equally and the
  /// session ends by itself when it is up. Comes from the patient's settings
  /// once they exist (FR-18, Sprint 2).
  static const Duration sessionDuration = Duration(minutes: 15);
}
