/// Build-time settings, passed with `--dart-define`.
///
/// ```bash
/// flutter run --dart-define=API_URL=http://192.168.1.20:8000
/// ```
///
/// Without `API_URL` the app reads made-up data ([useRealBackend] is false),
/// so it runs without the backend.
abstract final class AppConfig {
  /// Brand name shown in the header. Never translated.
  static const String brandName = 'Remi';

  /// True when the build was given `--dart-define=API_URL=...`: the app then
  /// talks to the backend at [apiUrl]. Otherwise it uses `MockPatientApi`
  /// (made-up data), so teammates without the backend still get a working
  /// app.
  static const bool useRealBackend = bool.hasEnvironment('API_URL');

  /// Backend base URL, used only when [useRealBackend] is true (the mock
  /// also uses it to build its made-up photo links). The default is the
  /// Android emulator's address for the host machine; it has no effect
  /// unless `API_URL` is passed. On an iOS simulator use
  /// `http://127.0.0.1:8000`, on a real tablet your laptop's Wi-Fi IP.
  static const String apiUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );

  /// How long one backend request may take before the app shows a
  /// connection error.
  static const Duration requestTimeout = Duration(seconds: 10);

  /// Sprint 1 has no login: the app works with the one seeded test patient,
  /// `PATIENT_ID` in the backend's `scripts/seed.py`.
  static const String testPatientId = String.fromEnvironment(
    'TEST_PATIENT_ID',
    defaultValue: 'a1b2c3d4-0000-0000-0000-000000000001',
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

  /// DEMO ONLY: when set, every photo is shown for this long and the
  /// session lasts photos x this, instead of sharing [sessionDuration].
  /// Set to `null` to go back to the normal [sessionDuration] split.
  // ignore: unnecessary_nullable_for_final_variable_declarations
  static const Duration? photoDuration = Duration(seconds: 10);
}
