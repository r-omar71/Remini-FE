import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remini/features/patient_dashboard/repository/mock_patient_api.dart';
import 'package:remini/features/patient_dashboard/repository/patient_repository.dart';
import 'package:remini/features/session/repository/camera_service.dart';
import 'package:remini/features/session/repository/fake_camera_service.dart';
import 'package:remini/features/session/repository/session_repository.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

/// Mock API with no pretend delay, for fast tests.
MockPatientApi testApi() => MockPatientApi(latency: Duration.zero);

/// Repository over the mock API with no pretend delay, for fast tests.
PatientRepository testPatientRepository([MockPatientApi? api]) =>
    PatientRepository(api ?? testApi());

/// Fake camera whose checks pass quickly.
FakeCameraService testCamera() => FakeCameraService(
  checkStep: const Duration(milliseconds: 100),
  reactionEvery: const Duration(seconds: 2),
);

extension PumpApp on WidgetTester {
  /// Pumps [widget] inside a MaterialApp with translations set up, so screens
  /// can be tested in English or Arabic. Screens that load data get
  /// [repository] (the mock one by default).
  Future<void> pumpApp(
    Widget widget, {
    Locale locale = const Locale('en'),
    PatientRepository? repository,
    SessionRepository? sessionRepository,
    CameraService? camera,
  }) {
    return pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider.value(
            value: repository ?? testPatientRepository(),
          ),
          RepositoryProvider.value(
            value: sessionRepository ?? SessionRepository(testApi()),
          ),
          RepositoryProvider<CameraService>.value(
            value: camera ?? testCamera(),
          ),
        ],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: widget,
        ),
      ),
    );
  }
}
