import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remini/core/network/api_exception.dart';
import 'package:remini/features/home/bloc/home_bloc.dart';
import 'package:remini/features/home/models/trend_range.dart';

import '../../../helpers/pump_app.dart';

void main() {
  group('HomeBloc', () {
    blocTest<HomeBloc, HomeState>(
      'loads the patient, caregiver, memory bank and sessions',
      build: () => HomeBloc(testPatientRepository()),
      act: (bloc) => bloc.add(const HomeStarted()),
      expect: () => [
        isA<HomeState>().having((s) => s.status, 'status', HomeStatus.loading),
        isA<HomeState>()
            .having((s) => s.status, 'status', HomeStatus.success)
            .having((s) => s.patient?.name, 'name', 'Fatimah Ahmed')
            .having((s) => s.caregiver?.initials, 'initials', 'NA')
            .having((s) => s.memoryBankSize, 'memoryBankSize', 12)
            .having((s) => s.recentSessions.length, 'recent', 3),
      ],
    );

    blocTest<HomeBloc, HomeState>(
      'fails with the backend error code for an unknown patient',
      build: () => HomeBloc(testPatientRepository(), patientId: 'nobody'),
      act: (bloc) => bloc.add(const HomeStarted()),
      expect: () => [
        isA<HomeState>().having((s) => s.status, 'status', HomeStatus.loading),
        isA<HomeState>()
            .having((s) => s.status, 'status', HomeStatus.failure)
            .having(
              (s) => s.errorCode,
              'errorCode',
              ApiException.patientNotFoundCode,
            ),
      ],
    );

    blocTest<HomeBloc, HomeState>(
      'shows fewer sessions on the chart for a shorter period',
      build: () => HomeBloc(testPatientRepository()),
      act: (bloc) async {
        bloc.add(const HomeStarted());
        await bloc.stream.firstWhere((s) => s.status == HomeStatus.success);
        bloc.add(const HomeRangeChanged(TrendRange.week));
      },
      skip: 2,
      verify: (bloc) {
        expect(bloc.state.range, TrendRange.week);
        expect(bloc.state.trendSessions(DateTime.now()), hasLength(1));
      },
    );
  });
}
