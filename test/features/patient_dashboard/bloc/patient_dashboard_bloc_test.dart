import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remini/core/network/api_exception.dart';
import 'package:remini/features/patient_dashboard/bloc/patient_dashboard_bloc.dart';
import 'package:remini/features/patient_dashboard/models/trend_range.dart';

import '../../../helpers/pump_app.dart';

void main() {
  group('PatientDashboardBloc', () {
    blocTest<PatientDashboardBloc, PatientDashboardState>(
      'loads the patient, caregiver, memory bank and sessions',
      build: () => PatientDashboardBloc(testPatientRepository()),
      act: (bloc) => bloc.add(const PatientDashboardStarted()),
      expect: () => [
        isA<PatientDashboardState>().having(
          (s) => s.status,
          'status',
          PatientDashboardStatus.loading,
        ),
        isA<PatientDashboardState>()
            .having((s) => s.status, 'status', PatientDashboardStatus.success)
            .having((s) => s.patient?.name, 'name', 'Fatimah Ahmed')
            .having((s) => s.caregiver?.initials, 'initials', 'NA')
            .having((s) => s.memoryBankSize, 'memoryBankSize', 12)
            .having((s) => s.recentSessions.length, 'recent', 3),
      ],
    );

    blocTest<PatientDashboardBloc, PatientDashboardState>(
      'fails with the backend error code for an unknown patient',
      build: () =>
          PatientDashboardBloc(testPatientRepository(), patientId: 'nobody'),
      act: (bloc) => bloc.add(const PatientDashboardStarted()),
      expect: () => [
        isA<PatientDashboardState>().having(
          (s) => s.status,
          'status',
          PatientDashboardStatus.loading,
        ),
        isA<PatientDashboardState>()
            .having((s) => s.status, 'status', PatientDashboardStatus.failure)
            .having(
              (s) => s.errorCode,
              'errorCode',
              ApiException.patientNotFoundCode,
            ),
      ],
    );

    blocTest<PatientDashboardBloc, PatientDashboardState>(
      'shows fewer sessions on the chart for a shorter period',
      build: () => PatientDashboardBloc(testPatientRepository()),
      act: (bloc) async {
        bloc.add(const PatientDashboardStarted());
        await bloc.stream.firstWhere(
          (s) => s.status == PatientDashboardStatus.success,
        );
        bloc.add(const PatientDashboardRangeChanged(TrendRange.week));
      },
      skip: 2,
      verify: (bloc) {
        expect(bloc.state.range, TrendRange.week);
        expect(bloc.state.trendSessions(DateTime.now()), hasLength(1));
      },
    );
  });
}
