import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remini/features/patient_dashboard/repository/mock_patient_api.dart';
import 'package:remini/features/patient_dashboard/repository/patient_repository.dart';
import 'package:remini/l10n/generated/app_localizations.dart';

/// Repository over the mock API with no pretend delay, for fast tests.
PatientRepository testPatientRepository() =>
    PatientRepository(MockPatientApi(latency: Duration.zero));

extension PumpApp on WidgetTester {
  /// Pumps [widget] inside a MaterialApp with translations set up, so screens
  /// can be tested in English or Arabic. Screens that load data get
  /// [repository] (the mock one by default).
  Future<void> pumpApp(
    Widget widget, {
    Locale locale = const Locale('en'),
    PatientRepository? repository,
  }) {
    return pumpWidget(
      RepositoryProvider.value(
        value: repository ?? testPatientRepository(),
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
